[CmdletBinding()]
param(
    [string]$HostedTarget = "hostedserver.domain.com",
    [string]$InternetTarget = "google.com",
    [string]$OutputRoot = "$env:ProgramData\HostedPingMonitor",
    [int]$IntervalSeconds = 1,
    [int]$KeepDays = 10
)

$ErrorActionPreference = "Stop"

function Get-DefaultGateway {
    $route = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction Stop |
        Sort-Object RouteMetric, InterfaceMetric |
        Select-Object -First 1

    if (-not $route -or -not $route.NextHop) {
        throw "Unable to determine default gateway."
    }

    return $route.NextHop
}

function Initialize-Output {
    param(
        [string]$Root,
        [int]$RetentionDays
    )

    if (-not (Test-Path -LiteralPath $Root)) {
        New-Item -ItemType Directory -Path $Root -Force | Out-Null
    }

    $cutoff = (Get-Date).AddDays(-1 * $RetentionDays)
    Get-ChildItem -LiteralPath $Root -File -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -lt $cutoff } |
        Remove-Item -Force -ErrorAction SilentlyContinue
}

function New-LogPath {
    param(
        [string]$Root,
        [string]$Name
    )

    $dateStamp = Get-Date -Format "yyyy-MM-dd"
    return Join-Path $Root "$Name`_$dateStamp.log"
}

function Start-MonitorLoop {
    param(
        [hashtable]$Targets,
        [int]$DelaySeconds
    )

    $jobs = foreach ($name in $Targets.Keys) {
        $target = $Targets[$name].Target
        $path = $Targets[$name].Path

        Start-Job -Name $name -ScriptBlock {
            param($jobTarget, $jobPath, $jobDelay)

            while ($true) {
                $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
                try {
                    $reply = Test-Connection -TargetName $jobTarget -Count 1 -IPv4 -ErrorAction Stop
                    $latency = [int]$reply.Latency
                    Add-Content -LiteralPath $jobPath -Value "$timestamp [OK] Reply from $jobTarget in ${latency}ms"
                }
                catch {
                    Add-Content -LiteralPath $jobPath -Value "$timestamp [FAIL] $($_.Exception.Message)"
                }
                Start-Sleep -Seconds $jobDelay
            }
        } -ArgumentList $target, $path, $DelaySeconds
    }

    Write-Host "Hosted Ping Monitor started. Press Ctrl+C to stop."
    Write-Host ""
    $Targets.GetEnumerator() | Sort-Object Name | ForEach-Object {
        Write-Host ("{0,-10} {1} -> {2}" -f $_.Key, $_.Value.Target, $_.Value.Path)
    }

    try {
        while ($true) {
            Start-Sleep -Seconds 5
        }
    }
    finally {
        $jobs | Stop-Job -ErrorAction SilentlyContinue
        $jobs | Remove-Job -Force -ErrorAction SilentlyContinue
    }
}

Initialize-Output -Root $OutputRoot -RetentionDays $KeepDays

$gateway = Get-DefaultGateway

$targets = @{
    gateway = @{
        Target = $gateway
        Path = New-LogPath -Root $OutputRoot -Name "ping_gateway"
    }
    internet = @{
        Target = $InternetTarget
        Path = New-LogPath -Root $OutputRoot -Name "ping_internet"
    }
    hosted = @{
        Target = $HostedTarget
        Path = New-LogPath -Root $OutputRoot -Name "ping_hosted"
    }
}

Start-MonitorLoop -Targets $targets -DelaySeconds $IntervalSeconds
