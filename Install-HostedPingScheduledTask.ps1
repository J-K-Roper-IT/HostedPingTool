[CmdletBinding()]
param(
    [string]$TaskName = "Hosted Ping Monitor",
    [string]$HostedTarget = "hostedserver.domain.com",
    [string]$ProjectRoot = "$PSScriptRoot",
    [string]$OutputRoot = "$env:ProgramData\HostedPingMonitor"
)

$ErrorActionPreference = "Stop"

$scriptPath = Join-Path $ProjectRoot "Start-HostedPingMonitor.ps1"
if (-not (Test-Path -LiteralPath $scriptPath)) {
    throw "Monitor script not found: $scriptPath"
}

$action = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`" -HostedTarget `"$HostedTarget`" -OutputRoot `"$OutputRoot`""

$trigger = New-ScheduledTaskTrigger -AtLogOn
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -StartWhenAvailable

Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $action `
    -Trigger $trigger `
    -Settings $settings `
    -Description "Runs timestamped gateway/internet/hosted endpoint monitoring for support troubleshooting." `
    -Force

Write-Host "Scheduled task '$TaskName' created."
