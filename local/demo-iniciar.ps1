# Levanta la demo local completa, en orden, y avisa cuando esta lista.
# Se usa con doble clic en demo-iniciar.cmd (Docker Desktop tiene que estar abierto).

$raiz = Split-Path $PSScriptRoot -Parent

function Paso($texto) { Write-Host "`n== $texto" -ForegroundColor Cyan }

function Http($url) {
    try { return (Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 5).StatusCode }
    catch { if ($_.Exception.Response) { return [int]$_.Exception.Response.StatusCode } else { return 0 } }
}

function Esperar($nombre, [scriptblock]$listo, $segundos = 240) {
    $fin = (Get-Date).AddSeconds($segundos)
    while ((Get-Date) -lt $fin) {
        try { if (& $listo) { Write-Host "   $nombre listo" -ForegroundColor Green; return } } catch {}
        Start-Sleep -Seconds 3
    }
    Write-Host "   $nombre no respondio en $segundos segundos. Revisa su ventana." -ForegroundColor Red
    exit 1
}

# Abre un comando en su propia pestana (o ventana) de la terminal, con titulo, para mostrar sus logs en vivo.
function Ventana($titulo, $carpeta, $comando) {
    Start-Process cmd.exe -WorkingDirectory (Join-Path $raiz $carpeta) -ArgumentList '/k', "title Demo - $titulo&& $comando"
}

Paso 'Revisando Docker'
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host 'Docker Desktop no esta abierto. Abrelo desde el menu Inicio, espera a que diga "Engine running" y vuelve a hacer doble clic en demo-iniciar.' -ForegroundColor Yellow
    exit 1
}

Paso 'Levantando Keycloak, Postgres, Kafka y RabbitMQ (Docker)'
foreach ($carpeta in 'local', 'kafka-cluster', 'rabbitmq-cluster') {
    Push-Location (Join-Path $raiz $carpeta)
    docker compose up -d
    Pop-Location
}
Esperar 'Keycloak' { (Http 'http://localhost:8180/realms/pedidos360/.well-known/openid-configuration') -eq 200 }
Esperar 'Kafka (3 brokers)' { @(docker exec kafka-1 kafka-broker-api-versions --bootstrap-server kafka-1:29092 2>$null | Select-String 'id: [0-9]').Count -eq 3 }
Esperar 'RabbitMQ' { (Http 'http://localhost:15672') -eq 200 }

Paso 'Compilando los microservicios (solo si falta)'
$jars = [ordered]@{
    'backend'        = 'backend\target\pedidos360-0.0.1-SNAPSHOT.jar'
    'notificaciones' = 'notificaciones\target\notificaciones-0.0.1-SNAPSHOT.jar'
    'auditoria'      = 'auditoria\target\auditoria-0.0.1-SNAPSHOT.jar'
    'kafka-admin'    = 'kafka-admin\target\kafka-admin-0.0.1-SNAPSHOT.jar'
}
foreach ($modulo in $jars.Keys) {
    if (-not (Test-Path (Join-Path $raiz $jars[$modulo]))) {
        Write-Host "   compilando $modulo..."
        & (Join-Path $raiz 'notificaciones\mvnw.cmd') -q -B -DskipTests -f (Join-Path $raiz "$modulo\pom.xml") package
    }
}

Paso 'Abriendo los microservicios, cada uno en su pestana de la terminal'
# En local el IDaaS es Keycloak: el backend y el kafka-admin validan sus JWT.
$idaas = 'set COGNITO_ISSUER_URI=http://localhost:8180/realms/pedidos360&& set COGNITO_CLIENT_ID=pedidos360-front&& '
Ventana 'Backend' 'backend' ($idaas + 'java -jar target\pedidos360-0.0.1-SNAPSHOT.jar')
Ventana 'Notificaciones' 'notificaciones' 'java -jar target\notificaciones-0.0.1-SNAPSHOT.jar'
Ventana 'Auditoria' 'auditoria' 'java -jar target\auditoria-0.0.1-SNAPSHOT.jar'
Ventana 'Kafka-admin' 'kafka-admin' ($idaas + 'java -jar target\kafka-admin-0.0.1-SNAPSHOT.jar')
Ventana 'Front' 'frontend' '(if not exist node_modules npm install) && npm run dev:local'

Esperar 'Backend' { (Http 'http://localhost:8080/actuator/health') -eq 200 }
Esperar 'Kafka-admin' { (Http 'http://localhost:8098/api/kafka/topics') -eq 401 }
Esperar 'Front' { (Http 'http://localhost:5173') -eq 200 }
Esperar 'Notificaciones (consumidores de Kafka)' {
    @(docker exec kafka-1 kafka-consumer-groups --bootstrap-server kafka-1:29092 --describe --group notificaciones-aprobador 2>$null | Select-String 'consumer-').Count -ge 3
}
Esperar 'Auditoria (consumidores de Kafka)' {
    @(docker exec kafka-1 kafka-consumer-groups --bootstrap-server kafka-1:29092 --describe --group auditoria-solicitudes 2>$null | Select-String 'consumer-').Count -ge 3
}

Paso 'Abriendo las paginas en el navegador'
Start-Process 'http://localhost:5173'
Start-Process 'http://localhost:8090'
Start-Process 'http://localhost:15672'
Start-Process 'http://localhost:8180/admin/master/console/#/pedidos360/users'

Write-Host ''
Write-Host '=========================================================' -ForegroundColor Green
Write-Host ' LISTO. La demo esta corriendo.' -ForegroundColor Green
Write-Host '=========================================================' -ForegroundColor Green
Write-Host ' Aplicacion:  http://localhost:5173'
Write-Host ' Kafka UI:    http://localhost:8090'
Write-Host ' RabbitMQ:    http://localhost:15672'
Write-Host ' Keycloak:    http://localhost:8180/admin'
Write-Host ''
Write-Host ' Usuarios de la aplicacion: solicitante@example.com y aprobador@example.com'
Write-Host ' (sus claves de prueba estan en local\realm-pedidos360.json).'
Write-Host ' Usuario y clave de RabbitMQ y de Keycloak: en los docker-compose.yml de rabbitmq-cluster y local.'
Write-Host ''
Write-Host ' Para apagar todo: doble clic en local\demo-apagar.cmd'
