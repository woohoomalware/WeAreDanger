$ErrorActionPreference = "SilentlyContinue"

$DestDir = "$env:APPDATA\USBArmyKnifeAgent"
$SecondaryDir = "$env:LOCALAPPDATA\USBArmyKnifeAgent"

Write-Host "Stopping Agent processes..."
Stop-Process -Name "PortableApp" -Force
Stop-Process -Name "svchost_net" -Force
Stop-Process -Name "rundll32" -Force
Get-Process -Name "LogonUI" | Where-Object {
    $_.Path -and ($_.Path.StartsWith($DestDir, [System.StringComparison]::OrdinalIgnoreCase) -or
                  $_.Path.StartsWith($SecondaryDir, [System.StringComparison]::OrdinalIgnoreCase))
} | Stop-Process -Force

Write-Host "Removing Startup Registry Keys..."
Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "USBArmyKnifeAgent" -Force
Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "WindowsNetworkService" -Force

Write-Host "Removing Scheduled Tasks..."
cmd /c "schtasks /delete /tn `"USBArmyKnife Agent`" /f 2>nul" | Out-Null
cmd /c "schtasks /delete /tn `"USBArmyKnifeAgentLaunch`" /f 2>nul" | Out-Null
cmd /c "schtasks /delete /tn `"\Security Script`" /f 2>nul" | Out-Null

Write-Host "Removing Startup folder launchers..."
$startupDir = [Environment]::GetFolderPath("Startup")
foreach ($sf in @("USBArmyKnifeAgent.bat", "USBArmyKnifeAgent.vbs")) {
    $sp = Join-Path $startupDir $sf
    if (Test-Path $sp) {
        (Get-Item $sp -Force).Attributes = 'Normal'
        Remove-Item $sp -Force
    }
}

Write-Host "Removing Registry Keys..."
Remove-Item -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\USBArmyKnifeAgent" -Force -Recurse

Write-Host "Removing Defender exclusions..."
try {
    Remove-MpPreference -ExclusionPath $DestDir -ErrorAction SilentlyContinue
    Remove-MpPreference -ExclusionPath $SecondaryDir -ErrorAction SilentlyContinue
    Remove-MpPreference -ExclusionProcess "PortableApp.exe" -ErrorAction SilentlyContinue
} catch { }

Write-Host "Agent successfully uninstalled. Cleaning up files..."
# Unhide directories before deletion
if (Test-Path $DestDir) { (Get-Item $DestDir -Force).Attributes = 'Directory' }
if (Test-Path $SecondaryDir) { (Get-Item $SecondaryDir -Force).Attributes = 'Directory' }

# Delayed deletion (wait for file locks to release)
Start-Process cmd.exe -ArgumentList "/c ping localhost -n 3 >nul & rmdir /s /q `"$DestDir`" & rmdir /s /q `"$SecondaryDir`"" -WindowStyle Hidden
