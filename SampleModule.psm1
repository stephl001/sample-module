function Get-SystemInformation {
    <#
    .SYNOPSIS
        Retrieves basic system information.

    .DESCRIPTION
        Collects and returns system information including OS, hostname, uptime, and memory details.

    .PARAMETER IncludeProcesses
        Include top 5 processes by CPU usage.

    .EXAMPLE
        Get-SystemInformation
        Returns basic system information.

    .EXAMPLE
        Get-SystemInformation -IncludeProcesses
        Returns system information including top processes.
    #>
    [CmdletBinding()]
    param(
        [Parameter()]
        [switch]$IncludeProcesses
    )

    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $cs = Get-CimInstance -ClassName Win32_ComputerSystem

    $info = [PSCustomObject]@{
        Hostname = $cs.Name
        OS = $os.Caption
        OSVersion = $os.Version
        Architecture = $os.OSArchitecture
        InstallDate = $os.InstallDate
        LastBootTime = $os.LastBootUpTime
        Uptime = (Get-Date) - $os.LastBootUpTime
        TotalMemoryGB = [math]::Round($cs.TotalPhysicalMemory / 1GB, 2)
        FreeMemoryGB = [math]::Round($os.FreePhysicalMemory / 1MB / 1024, 2)
    }

    if ($IncludeProcesses) {
        $topProcesses = Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 Name, CPU, @{Name='MemoryMB';Expression={[math]::Round($_.WorkingSet / 1MB, 2)}}
        $info | Add-Member -MemberType NoteProperty -Name TopProcesses -Value $topProcesses
    }

    return $info
}

function Test-NetworkConnection {
    <#
    .SYNOPSIS
        Tests network connectivity to a specified host.

    .DESCRIPTION
        Performs a network connectivity test using Test-Connection and optionally tests specific ports.

    .PARAMETER ComputerName
        The hostname or IP address to test.

    .PARAMETER Port
        Optional port number to test TCP connectivity.

    .PARAMETER Count
        Number of ping attempts (default: 4).

    .EXAMPLE
        Test-NetworkConnection -ComputerName "google.com"
        Tests basic connectivity to google.com.

    .EXAMPLE
        Test-NetworkConnection -ComputerName "server01" -Port 443
        Tests connectivity and port 443 availability.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ComputerName,

        [Parameter()]
        [int]$Port,

        [Parameter()]
        [int]$Count = 4
    )

    Write-Verbose "Testing connection to $ComputerName"

    $pingResult = Test-Connection -ComputerName $ComputerName -Count $Count -Quiet

    $result = [PSCustomObject]@{
        ComputerName = $ComputerName
        PingSuccessful = $pingResult
        PortOpen = $null
        ResponseTime = $null
    }

    if ($pingResult) {
        $pingStats = Test-Connection -ComputerName $ComputerName -Count $Count
        $result.ResponseTime = ($pingStats | Measure-Object -Property ResponseTime -Average).Average
    }

    if ($Port) {
        try {
            $tcpClient = New-Object System.Net.Sockets.TcpClient
            $tcpClient.Connect($ComputerName, $Port)
            $result.PortOpen = $tcpClient.Connected
            $tcpClient.Close()
        }
        catch {
            $result.PortOpen = $false
        }
    }

    return $result
}

function ConvertTo-Base64String {
    <#
    .SYNOPSIS
        Converts a string to Base64 encoding.

    .DESCRIPTION
        Encodes the input string using Base64 encoding with UTF-8 character set.

    .PARAMETER InputString
        The string to encode.

    .PARAMETER Decode
        Switch to decode a Base64 string instead of encoding.

    .EXAMPLE
        ConvertTo-Base64String -InputString "Hello World"
        Returns Base64 encoded string.

    .EXAMPLE
        ConvertTo-Base64String -InputString "SGVsbG8gV29ybGQ=" -Decode
        Decodes the Base64 string.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [string]$InputString,

        [Parameter()]
        [switch]$Decode
    )

    process {
        if ($Decode) {
            try {
                $bytes = [System.Convert]::FromBase64String($InputString)
                $decoded = [System.Text.Encoding]::UTF8.GetString($bytes)
                return $decoded
            }
            catch {
                Write-Error "Invalid Base64 string: $_"
                return $null
            }
        }
        else {
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($InputString)
            $encoded = [System.Convert]::ToBase64String($bytes)
            return $encoded
        }
    }
}

function New-RandomPassword {
    <#
    .SYNOPSIS
        Generates a random password.

    .DESCRIPTION
        Creates a cryptographically random password with specified length and character requirements.

    .PARAMETER Length
        Length of the password (default: 16).

    .PARAMETER IncludeSpecialChars
        Include special characters in the password.

    .PARAMETER ExcludeAmbiguous
        Exclude ambiguous characters like 0, O, l, I.

    .EXAMPLE
        New-RandomPassword
        Generates a 16-character password.

    .EXAMPLE
        New-RandomPassword -Length 24 -IncludeSpecialChars -ExcludeAmbiguous
        Generates a 24-character password with special chars, excluding ambiguous ones.
    #>
    [CmdletBinding()]
    param(
        [Parameter()]
        [ValidateRange(8, 128)]
        [int]$Length = 16,

        [Parameter()]
        [switch]$IncludeSpecialChars,

        [Parameter()]
        [switch]$ExcludeAmbiguous
    )

    $uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    $lowercase = 'abcdefghijklmnopqrstuvwxyz'
    $numbers = '0123456789'
    $special = '!@#$%^&*()-_=+[]{}|;:,.<>?'

    if ($ExcludeAmbiguous) {
        $uppercase = $uppercase -replace '[O]', ''
        $lowercase = $lowercase -replace '[l]', ''
        $numbers = $numbers -replace '[0]', ''
        $special = $special -replace '[|]', ''
    }

    $charSet = $uppercase + $lowercase + $numbers
    if ($IncludeSpecialChars) {
        $charSet += $special
    }

    $rng = New-Object System.Security.Cryptography.RNGCryptoServiceProvider
    $bytes = New-Object byte[]($Length)
    $rng.GetBytes($bytes)

    $password = -join ($bytes | ForEach-Object { $charSet[$_ % $charSet.Length] })

    # Ensure at least one character from each required set
    $securePassword = New-Object char[]($Length)
    $securePassword[0] = $uppercase[(Get-Random -Maximum $uppercase.Length)]
    $securePassword[1] = $lowercase[(Get-Random -Maximum $lowercase.Length)]
    $securePassword[2] = $numbers[(Get-Random -Maximum $numbers.Length)]

    $startIndex = 3
    if ($IncludeSpecialChars) {
        $securePassword[3] = $special[(Get-Random -Maximum $special.Length)]
        $startIndex = 4
    }

    for ($i = $startIndex; $i -lt $Length; $i++) {
        $securePassword[$i] = $password[$i]
    }

    # Shuffle the password
    $shuffled = $securePassword | Sort-Object { Get-Random }

    return -join $shuffled
}

# Export module members
Export-ModuleMember -Function @(
    'Get-SystemInformation',
    'Test-NetworkConnection',
    'ConvertTo-Base64String',
    'New-RandomPassword'
)
