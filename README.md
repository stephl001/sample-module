# SampleModule

PowerShell module with utility functions for system information, networking, encoding, and password generation.

## Installation

```powershell
Install-Module -Name SampleModule
```

## Functions

### Get-SystemInformation
Retrieves system information including OS details, hostname, uptime, and memory usage.

```powershell
Get-SystemInformation
Get-SystemInformation -IncludeProcesses
```

### Test-NetworkConnection
Tests network connectivity with optional port checking.

```powershell
Test-NetworkConnection -ComputerName "google.com"
Test-NetworkConnection -ComputerName "server01" -Port 443 -Count 10
```

### ConvertTo-Base64String
Encodes/decodes strings using Base64.

```powershell
ConvertTo-Base64String -InputString "Hello World"
ConvertTo-Base64String -InputString "SGVsbG8gV29ybGQ=" -Decode
```

### New-RandomPassword
Generates cryptographically secure random passwords.

```powershell
New-RandomPassword
New-RandomPassword -Length 24 -IncludeSpecialChars -ExcludeAmbiguous
```

## Development

### Prerequisites
- PowerShell 5.1+
- Pester (testing)
- PSScriptAnalyzer (linting)

### Testing
```powershell
Invoke-Pester
```

### Code Analysis
```powershell
Invoke-ScriptAnalyzer -Path . -Recurse
```

## CI/CD

The module uses Azure DevOps pipelines for automated build, test, and publish workflows. See `DEPLOYMENT.md` for details.

## License

See LICENSE file for details.
