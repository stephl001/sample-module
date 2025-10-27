BeforeAll {
    $ModulePath = Split-Path -Parent $PSScriptRoot
    Import-Module "$ModulePath\SampleModule.psd1" -Force
}

Describe "SampleModule" {
    Context "Module Manifest" {
        It "Has a valid manifest" {
            $ModulePath = Split-Path -Parent $PSScriptRoot
            { Test-ModuleManifest -Path "$ModulePath\SampleModule.psd1" -ErrorAction Stop } | Should -Not -Throw
        }

        It "Exports expected functions" {
            $commands = Get-Command -Module SampleModule
            $commands.Name | Should -Contain 'Get-SystemInformation'
            $commands.Name | Should -Contain 'Test-NetworkConnection'
            $commands.Name | Should -Contain 'ConvertTo-Base64String'
            $commands.Name | Should -Contain 'New-RandomPassword'
        }
    }

    Context "Get-SystemInformation" {
        It "Returns system information object" {
            $result = Get-SystemInformation
            $result | Should -Not -BeNullOrEmpty
            $result.Hostname | Should -Not -BeNullOrEmpty
            $result.OS | Should -Not -BeNullOrEmpty
        }

        It "Includes memory information" {
            $result = Get-SystemInformation
            $result.TotalMemoryGB | Should -BeGreaterThan 0
            $result.FreeMemoryGB | Should -BeGreaterOrEqual 0
        }

        It "Includes processes when requested" {
            $result = Get-SystemInformation -IncludeProcesses
            $result.TopProcesses | Should -Not -BeNullOrEmpty
            $result.TopProcesses.Count | Should -BeGreaterThan 0
        }
    }

    Context "Test-NetworkConnection" {
        It "Tests connection to valid host" {
            $result = Test-NetworkConnection -ComputerName "localhost" -Count 2
            $result | Should -Not -BeNullOrEmpty
            $result.ComputerName | Should -Be "localhost"
            $result.PingSuccessful | Should -Be $true
        }

        It "Returns proper structure" {
            $result = Test-NetworkConnection -ComputerName "localhost" -Count 1
            $result.PSObject.Properties.Name | Should -Contain 'ComputerName'
            $result.PSObject.Properties.Name | Should -Contain 'PingSuccessful'
            $result.PSObject.Properties.Name | Should -Contain 'PortOpen'
            $result.PSObject.Properties.Name | Should -Contain 'ResponseTime'
        }

        It "Tests port connectivity" {
            $result = Test-NetworkConnection -ComputerName "localhost" -Port 445 -Count 1
            $result.PortOpen | Should -BeIn @($true, $false)
        }
    }

    Context "ConvertTo-Base64String" {
        It "Encodes string to Base64" {
            $result = ConvertTo-Base64String -InputString "Hello World"
            $result | Should -Be "SGVsbG8gV29ybGQ="
        }

        It "Decodes Base64 string" {
            $result = ConvertTo-Base64String -InputString "SGVsbG8gV29ybGQ=" -Decode
            $result | Should -Be "Hello World"
        }

        It "Handles empty string" {
            $result = ConvertTo-Base64String -InputString ""
            $result | Should -Be ""
        }

        It "Round-trip encoding works" {
            $original = "Test String 123!@#"
            $encoded = ConvertTo-Base64String -InputString $original
            $decoded = ConvertTo-Base64String -InputString $encoded -Decode
            $decoded | Should -Be $original
        }

        It "Accepts pipeline input" {
            $result = "Hello" | ConvertTo-Base64String
            $result | Should -Be "SGVsbG8="
        }
    }

    Context "New-RandomPassword" {
        It "Generates password of default length" {
            $result = New-RandomPassword
            $result.Length | Should -Be 16
        }

        It "Generates password of specified length" {
            $result = New-RandomPassword -Length 24
            $result.Length | Should -Be 24
        }

        It "Includes special characters when requested" {
            $result = New-RandomPassword -IncludeSpecialChars -Length 20
            $specialChars = '!@#$%^&*()-_=+[]{}|;:,.<>?'
            $hasSpecial = $false
            foreach ($char in $result.ToCharArray()) {
                if ($specialChars.Contains($char)) {
                    $hasSpecial = $true
                    break
                }
            }
            $hasSpecial | Should -Be $true
        }

        It "Contains uppercase letters" {
            $result = New-RandomPassword -Length 20
            $result -cmatch '[A-Z]' | Should -Be $true
        }

        It "Contains lowercase letters" {
            $result = New-RandomPassword -Length 20
            $result -cmatch '[a-z]' | Should -Be $true
        }

        It "Contains numbers" {
            $result = New-RandomPassword -Length 20
            $result -match '[0-9]' | Should -Be $true
        }

        It "Excludes ambiguous characters when requested" {
            $passwords = 1..10 | ForEach-Object { New-RandomPassword -Length 50 -ExcludeAmbiguous }
            $combinedPassword = -join $passwords
            $combinedPassword | Should -Not -Match '[0Ol]'
        }

        It "Generates unique passwords" {
            $pwd1 = New-RandomPassword
            $pwd2 = New-RandomPassword
            $pwd1 | Should -Not -Be $pwd2
        }

        It "Respects minimum length constraint" {
            { New-RandomPassword -Length 7 } | Should -Throw
        }

        It "Respects maximum length constraint" {
            { New-RandomPassword -Length 129 } | Should -Throw
        }
    }
}
