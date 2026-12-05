# Apaga la demo local: cierra los microservicios y el front, y baja los contenedores.
# Se usa con doble clic en demo-apagar.cmd.
# Solo cierra lo que abrio demo-iniciar: nunca otras ventanas o pestanas de la terminal.

$raiz = Split-Path $PSScriptRoot -Parent

Write-Host "`n== Cerrando los microservicios y el front" -ForegroundColor Cyan
# Los microservicios: cada uno es un java con su .jar.
Get-CimInstance Win32_Process -Filter "name='java.exe'" |
    Where-Object { $_.CommandLine -match 'pedidos360-0\.0\.1|notificaciones-0\.0\.1|auditoria-0\.0\.1|kafka-admin-0\.0\.1' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
# El front: el proceso que escucha en el 5173.
$vite = Get-NetTCPConnection -LocalPort 5173 -State Listen -ErrorAction SilentlyContinue
if ($vite) { Stop-Process -Id $vite.OwningProcess -Force -ErrorAction SilentlyContinue }
# Las pestanas o ventanas que abrio demo-iniciar (su comando empieza con "title Demo - ").
Get-CimInstance Win32_Process -Filter "name='cmd.exe'" |
    Where-Object { $_.CommandLine -like '*title Demo - *' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

Write-Host "`n== Bajando los contenedores (Docker)" -ForegroundColor Cyan
foreach ($carpeta in 'local', 'kafka-cluster', 'rabbitmq-cluster') {
    Push-Location (Join-Path $raiz $carpeta)
    docker compose down
    Pop-Location
}

Write-Host "`nLISTO. Todo apagado." -ForegroundColor Green
