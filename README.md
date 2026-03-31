# Hosted Ping Monitor

PowerShell tooling for capturing timestamped connectivity checks against:

- a hosted application endpoint
- the default gateway
- an external internet target

This project is a cleaned-up version of an internal support utility originally used to help separate local network issues, internet issues, and hosted application reachability problems during production troubleshooting.

## Why it exists

When users reported intermittent hosted application outages, a quick three-way comparison was useful:

- If the default gateway failed, the issue was likely local network connectivity.
- If the internet target failed but the gateway worked, the issue was likely upstream internet access.
- If only the hosted endpoint failed, the issue was likely provider-side or application-path specific.

The script writes timestamped results to separate daily log files for each target so support staff can compare behavior after the fact.

## Files

- `Start-HostedPingMonitor.ps1`
  Runs the monitor and writes timestamped logs.
- `Install-HostedPingScheduledTask.ps1`
  Creates a scheduled task to run the monitor at logon.
- `.gitignore`
  Keeps generated logs out of source control.

## Example

```powershell
.\Start-HostedPingMonitor.ps1 `
  -HostedTarget "hostedserver.domain.com" `
  -OutputRoot "$env:ProgramData\HostedPingMonitor"
```

## Notes

- Uses `Test-Connection`, not legacy PowerShell Workflow.
- Avoids hard-coded customer-specific folders like `C:\cmds\ping`.
- Keeps shared logic in one script instead of duplicating cleanup/setup in three files.
- Safe for publishing because it does not include credentials, customer data, or internal task XML exports.
