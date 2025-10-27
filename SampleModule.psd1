@{
    RootModule = 'SampleModule.psm1'
    ModuleVersion = '1.0.0'
    GUID = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'
    Author = 'Your Name'
    CompanyName = 'Your Company'
    Copyright = '(c) 2025. All rights reserved.'
    Description = 'Sample PowerShell module with utility functions for demonstration purposes'
    PowerShellVersion = '5.1'

    FunctionsToExport = @(
        'Get-SystemInformation',
        'Test-NetworkConnection',
        'ConvertTo-Base64String',
        'New-RandomPassword'
    )

    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()

    PrivateData = @{
        PSData = @{
            Tags = @('Utilities', 'Sample', 'Demo')
            LicenseUri = 'https://github.com/yourorg/sample-module/blob/main/LICENSE'
            ProjectUri = 'https://github.com/yourorg/sample-module'
            ReleaseNotes = 'Initial release with basic utility functions'
        }
    }
}
