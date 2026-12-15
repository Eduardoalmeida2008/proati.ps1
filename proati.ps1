# ==============================================================================
# SCRIPT DE PADRONIZACAO E LIMPEZA AUTOMATICA - PROATI (N1110 / N1210 - WIN 11)
# ==============================================================================
$ErrorActionPreference = "SilentlyContinue"
Write-Host "Iniciando configuracao global PROATI..." -ForegroundColor Cyan

# 1. CRIAR DIRETORIO E SCRIPT DE LIMPEZA RECORRENTE (RODA EM TODAS AS SESSOES/BOOTS)
$dir = "C:\PROATI"
if (!(Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }

$limpezaScript = @'
$ErrorActionPreference = "SilentlyContinue"
# Limpa Temp do Sistema e Prefetch
Remove-Item -Path "C:\Windows\Temp\*" -Recurse -Force
Remove-Item -Path "C:\Windows\Prefetch\*" -Recurse -Force

# Limpa Temp e Caches pesados de TODOS os perfis de alunos (C:\Users\*)
Get-ChildItem "C:\Users" -Directory | Where-Object { $_.Name -notin @("Public","Default","Default User","All Users") } | ForEach-Object {
    $u = $_.FullName
    Remove-Item -Path "$u\AppData\Local\Temp\*" -Recurse -Force
    Remove-Item -Path "$u\AppData\Local\Google\Chrome\User Data\Default\Cache\*" -Recurse -Force
    Remove-Item -Path "$u\AppData\Local\Google\Chrome\User Data\Default\Code Cache\*" -Recurse -Force
    Remove-Item -Path "$u\AppData\Local\Microsoft\Edge\User Data\Default\Cache\*" -Recurse -Force
    Remove-Item -Path "$u\AppData\Local\Microsoft\Edge\User Data\Default\Code Cache\*" -Recurse -Force
}

# Renova DNS para evitar falhas de rede/conectividade
ipconfig /flushdns | Out-Null
'@

Set-Content -Path "$dir\LimpezaAutomatica.ps1" -Value $limpezaScript -Encoding UTF8

# 2. AGENDAR TAREFA COMO 'SYSTEM' NA INICIALIZACAO DO WINDOWS
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File C:\PROATI\LimpezaAutomatica.ps1"
$trigger = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId "NT AUTHORITY\SYSTEM" -LogonType ServiceAccount -RunLevel Highest
Register-ScheduledTask -TaskName "PROATI_Limpeza_Automatica" -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null

# 3. POLITICAS GLOBAIS DE NAVEGADOR (LIMPAR DADOS AO FECHAR - EDGE E CHROME)
# Microsoft Edge (HKLM)
New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Name "ClearBrowsingDataOnExit" -Value 1 -Type DWord
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Name "SyncDisabled" -Value 1 -Type DWord

# Google Chrome (HKLM)
New-Item -Path "HKLM:\SOFTWARE\Policies\Google\Chrome" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Google\Chrome" -Name "ClearBrowsingDataOnExitList" -Value '["browsing_history","download_history","cookies_and_other_site_data","cached_images_and_files","password_signin","autofill"]' -Type String
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Google\Chrome" -Name "SyncDisabled" -Value 1 -Type DWord

# 4. EXCLUIR PERFIS DE ALUNOS INATIVOS HA MAIS DE 15 DIAS (LIBERA DISCO AUTOMATICO)
New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "CleanupProfiles" -Value 15 -Type DWord

# 5. BLOQUEAR APPS EM SEGUNDO PLANO (ECONOMIA DE RAM NO N1110 4GB)
New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy" -Name "LetAppsRunInBackground" -Value 2 -Type DWord

# 6. ATIVAR SENSOR DE ARMAZENAMENTO GLOBAL (LIMPEZA DIARIA)
New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\StorageSense" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\StorageSense" -Name "AllowStorageSenseGlobal" -Value 1 -Type DWord
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\StorageSense" -Name "ConfigStorageSenseGlobalCadence" -Value 1 -Type DWord

# 7. EVITAR QUEDA DE WI-FI NA SUSPENSAO / ECONOMIA DE ENERGIA
powercfg -setacvalueindex SCHEME_CURRENT 19cbb8fa-5279-450e-9fac-8a3d5fedd0c1 12bbebe6-58d6-4636-95bb-3217ef867c1a 0
powercfg -setdcvalueindex SCHEME_CURRENT 19cbb8fa-5279-450e-9fac-8a3d5fedd0c1 12bbebe6-58d6-4636-95bb-3217ef867c1a 0
powercfg -setactive SCHEME_CURRENT

# 8. EXECUTAR A PRIMEIRA LIMPEZA AGORA MESMO
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\PROATI\LimpezaAutomatica.ps1"

Write-Host "CONCLUIDO! Notebook padronizado para todas as sessoes." -ForegroundColor Green
