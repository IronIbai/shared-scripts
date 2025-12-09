# Script para exportar reglas de firewall de Windows
# Requiere ejecutarse como Administrador

# Verificar si se ejecuta como administrador
$esAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $esAdmin) {
    Write-Host "ERROR: Este script debe ejecutarse como Administrador" -ForegroundColor Red
    Write-Host "Haz clic derecho en PowerShell y selecciona 'Ejecutar como administrador'" -ForegroundColor Yellow
    pause
    exit
}

# Crear carpeta de salida si no existe
$carpetaSalida = "$env:USERPROFILE\Desktop\ReglaFirewall"
if (-not (Test-Path $carpetaSalida)) {
    New-Item -ItemType Directory -Path $carpetaSalida | Out-Null
}

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"

Write-Host "`n=== EXPORTADOR DE REGLAS DE FIREWALL ===" -ForegroundColor Cyan
Write-Host "Exportando reglas del firewall de Windows...`n" -ForegroundColor Green

# 1. Exportar todas las reglas a CSV
Write-Host "[1/4] Exportando a CSV..." -ForegroundColor Yellow
$archivoCSV = "$carpetaSalida\ReglaFirewall_$timestamp.csv"
Get-NetFirewallRule | Select-Object Name, DisplayName, Description, Enabled, Direction, Action, Profile | 
    Export-Csv -Path $archivoCSV -NoTypeInformation -Encoding UTF8

# 2. Exportar reglas detalladas a TXT
Write-Host "[2/4] Exportando detalles a TXT..." -ForegroundColor Yellow
$archivoTXT = "$carpetaSalida\ReglaFirewall_Detalladas_$timestamp.txt"
$reglas = Get-NetFirewallRule

$contenido = @()
$contenido += "=" * 80
$contenido += "REGLAS DE FIREWALL DE WINDOWS"
$contenido += "Exportado: $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')"
$contenido += "Total de reglas: $($reglas.Count)"
$contenido += "=" * 80
$contenido += ""

foreach ($regla in $reglas) {
    $contenido += "-" * 80
    $contenido += "Nombre: $($regla.Name)"
    $contenido += "Nombre para mostrar: $($regla.DisplayName)"
    $contenido += "Descripción: $($regla.Description)"
    $contenido += "Habilitada: $($regla.Enabled)"
    $contenido += "Dirección: $($regla.Direction)"
    $contenido += "Acción: $($regla.Action)"
    $contenido += "Perfil: $($regla.Profile)"
    
    # Obtener detalles adicionales
    $filtro = $regla | Get-NetFirewallAddressFilter
    $puerto = $regla | Get-NetFirewallPortFilter
    $app = $regla | Get-NetFirewallApplicationFilter
    
    $contenido += "Dirección remota: $($filtro.RemoteAddress)"
    $contenido += "Dirección local: $($filtro.LocalAddress)"
    $contenido += "Puerto remoto: $($puerto.RemotePort)"
    $contenido += "Puerto local: $($puerto.LocalPort)"
    $contenido += "Protocolo: $($puerto.Protocol)"
    $contenido += "Aplicación: $($app.Program)"
    $contenido += ""
}

$contenido | Out-File -FilePath $archivoTXT -Encoding UTF8

# 3. Exportar solo reglas habilitadas
Write-Host "[3/4] Exportando reglas habilitadas..." -ForegroundColor Yellow
$archivoHabilitadas = "$carpetaSalida\ReglaFirewall_Habilitadas_$timestamp.csv"
Get-NetFirewallRule | Where-Object {$_.Enabled -eq 'True'} | 
    Select-Object Name, DisplayName, Direction, Action, Profile | 
    Export-Csv -Path $archivoHabilitadas -NoTypeInformation -Encoding UTF8

# 4. Exportar configuración del firewall (formato nativo de Windows)
Write-Host "[4/4] Exportando configuración nativa de Windows..." -ForegroundColor Yellow
$archivoWFW = "$carpetaSalida\FirewallConfig_$timestamp.wfw"
netsh advfirewall export "$archivoWFW" | Out-Null

# Resumen
Write-Host "`n=== EXPORTACIÓN COMPLETADA ===" -ForegroundColor Green
Write-Host "Los archivos se han guardado en: $carpetaSalida`n" -ForegroundColor Cyan

Write-Host "Archivos generados:" -ForegroundColor White
Write-Host "  - CSV general: ReglaFirewall_$timestamp.csv" -ForegroundColor Gray
Write-Host "  - TXT detallado: ReglaFirewall_Detalladas_$timestamp.txt" -ForegroundColor Gray
Write-Host "  - CSV habilitadas: ReglaFirewall_Habilitadas_$timestamp.csv" -ForegroundColor Gray
Write-Host "  - Config Windows: FirewallConfig_$timestamp.wfw" -ForegroundColor Gray

# Estadísticas
$totalReglas = (Get-NetFirewallRule).Count
$reglasHabilitadas = (Get-NetFirewallRule | Where-Object {$_.Enabled -eq 'True'}).Count
$reglasDeshabilitadas = $totalReglas - $reglasHabilitadas

Write-Host "`nEstadísticas:" -ForegroundColor White
Write-Host "  Total de reglas: $totalReglas" -ForegroundColor Gray
Write-Host "  Reglas habilitadas: $reglasHabilitadas" -ForegroundColor Green
Write-Host "  Reglas deshabilitadas: $reglasDeshabilitadas" -ForegroundColor Yellow

Write-Host "`n¿Deseas abrir la carpeta con los archivos? (S/N): " -ForegroundColor Cyan -NoNewline
$respuesta = Read-Host
if ($respuesta -eq 'S' -or $respuesta -eq 's') {
    Start-Process explorer.exe $carpetaSalida
}

Write-Host "`nPresiona cualquier tecla para salir..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")