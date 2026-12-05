# Apaga la demo local: cierra las ventanas de los microservicios y baja los contenedores.
# Se usa con doble clic en demo-apagar.cmd.

$raiz = Split-Path $PSScriptRoot -Parent

Write-Host "`n== Cerrando los microservicios y el front" -ForegroundColor Cyan
# Las ventanas que abrio demo-iniciar se llaman "Demo - ..."; /T cierra tambien lo que corre dentro.
taskkill /FI "WINDOWTITLE eq Demo - *" /T /F 2>$null | Out-Null
# Por si alguno quedo vivo fuera de su ventana.
Get-CimInstance Win32_Process -Filter "name='java.exe'" |
    Where-Object { $_.CommandLine -match 'pedidos360-0\.0\.1|notificaciones-0\.0\.1|kafka-admin-0\.0\.1' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
$vite = Get-NetTCPConnection -LocalPort 5173 -State Listen -ErrorAction SilentlyContinue
if ($vite) { Stop-Process -Id $vite.OwningProcess -Force -ErrorAction SilentlyContinue }

Write-Host "`n== Bajando los contenedores (Docker)" -ForegroundColor Cyan
foreach ($carpeta in 'local', 'kafka-cluster', 'rabbitmq-cluster') {
    Push-Location (Join-Path $raiz $carpeta)
    docker compose down
    Pop-Location
}

Write-Host "`nLISTO. Todo apagado." -ForegroundColor Green
