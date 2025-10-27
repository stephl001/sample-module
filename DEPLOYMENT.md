# PowerShell Module Deployment Guide

## Overview

This guide covers the Azure DevOps pipeline setup for building, testing, and publishing the PowerShell module to PowerShell Gallery.

## Architecture

The pipeline consists of two stages:

1. **Build Stage**: Linting, testing, and artifact creation
2. **Publish Stage**: Publication to PowerShell Gallery (tag-triggered)

## Prerequisites

### Azure DevOps Setup

1. Create Azure DevOps project
2. Connect repository to Azure Pipelines
3. Create pipeline from `azure-pipelines.yml`

### PowerShell Gallery API Key

1. Register at [PowerShell Gallery](https://www.powershellgallery.com/)
2. Navigate to Account Settings → API Keys
3. Generate new API key with push permissions

### Pipeline Variables

Configure in Azure DevOps → Pipelines → Library or Pipeline Variables:

| Variable | Type | Description |
|----------|------|-------------|
| `PSGalleryApiKey` | Secret | PowerShell Gallery API key |
| `moduleName` | Variable | Module name (default: SampleModule) |
| `moduleVersion` | Variable | Module version (default: 1.0.0) |

## Pipeline Stages

### Build Stage

**Triggers**:
- Push to `main` or `develop` branches
- All pull requests

**Steps**:

1. **Install Dependencies**
   - Pester (testing framework)
   - PSScriptAnalyzer (static analysis)

2. **Run PSScriptAnalyzer**
   - Validates code against PSGallery rules
   - Fails on any violations

3. **Test Module Import**
   - Verifies manifest syntax
   - Confirms functions export correctly

4. **Run Pester Tests**
   - Executes unit tests
   - Generates code coverage
   - Outputs NUnit XML format

5. **Publish Test Results**
   - Integrates with Azure DevOps test reporting
   - Displays coverage metrics

6. **Create Artifact**
   - Packages module files
   - Includes README and LICENSE
   - Publishes to pipeline artifacts

### Publish Stage

**Triggers**:
- Git tags matching `v*` pattern (e.g., `v1.0.0`)

**Steps**:

1. **Download Artifacts**
   - Retrieves module from Build stage

2. **Publish to PowerShell Gallery**
   - Validates API key presence
   - Executes `Publish-Module`
   - Reports success/failure

## Workflow

### Development Workflow

```bash
# Make changes to module
git add .
git commit -m "Add new feature"
git push origin develop

# Pipeline runs Build stage automatically
# Review test results and artifacts in Azure DevOps
```

### Release Workflow

```bash
# Update version in SampleModule.psd1
# Commit version change
git add SampleModule.psd1
git commit -m "Bump version to 1.1.0"
git push

# Create and push tag
git tag v1.1.0
git push origin v1.1.0

# Pipeline runs both Build and Publish stages
# Module published to PowerShell Gallery
```

### Post-Publication

Users can install via:

```powershell
Install-Module -Name SampleModule -Scope CurrentUser
```

## Module Structure

```
sample-module/
├── SampleModule.psd1          # Module manifest
├── SampleModule.psm1          # Module script
├── azure-pipelines.yml        # CI/CD pipeline
├── README.md                  # User documentation
├── DEPLOYMENT.md              # This file
└── Tests/                     # Pester tests (optional)
    └── SampleModule.Tests.ps1
```

## Testing Locally

### Manual Module Import

```powershell
# Import module from local path
Import-Module .\SampleModule.psd1 -Force

# Verify exported functions
Get-Command -Module SampleModule

# Test functions
Get-SystemInformation
```

### Run Tests

```powershell
# Install dependencies
Install-Module Pester -Force -SkipPublisherCheck
Install-Module PSScriptAnalyzer -Force -SkipPublisherCheck

# Run linter
Invoke-ScriptAnalyzer -Path . -Recurse -Settings PSGallery

# Run tests
Invoke-Pester
```

### Simulate Pipeline

```powershell
# Simulate build stage
.\Build.ps1  # Create if needed

# Verify artifact structure
Get-ChildItem .\output -Recurse
```

## Version Management

### Semantic Versioning

Follow [SemVer](https://semver.org/):
- **Major**: Breaking changes
- **Minor**: New features (backward compatible)
- **Patch**: Bug fixes

### Update Version

1. Edit `SampleModule.psd1`:
```powershell
ModuleVersion = '1.1.0'
```

2. Update `ReleaseNotes` in manifest:
```powershell
ReleaseNotes = 'Added new feature X, fixed bug Y'
```

3. Create corresponding git tag:
```bash
git tag v1.1.0
git push origin v1.1.0
```

## Troubleshooting

### Pipeline Failures

**PSScriptAnalyzer Issues**
- Review violations in pipeline output
- Fix locally with `Invoke-ScriptAnalyzer`
- Common issues: missing help, parameter attributes

**Test Failures**
- Check test results tab in Azure DevOps
- Run `Invoke-Pester` locally for debugging
- Review coverage reports

**Publish Failures**
- Verify `PSGalleryApiKey` is set correctly
- Ensure version number is incremented
- Check module name uniqueness on PSGallery

### Local Testing Issues

**Module Not Importing**
```powershell
# Force reimport
Remove-Module SampleModule -Force -ErrorAction SilentlyContinue
Import-Module .\SampleModule.psd1 -Force -Verbose
```

**Missing Dependencies**
```powershell
# Install required modules
Install-Module Pester, PSScriptAnalyzer -Force
```

## Security

### API Key Management

- **Never** commit API keys to repository
- Store in Azure DevOps Library as secret variable
- Rotate keys periodically
- Use separate keys for dev/prod

### Code Signing (Optional)

For production modules:

```powershell
# Sign module files
$cert = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert
Set-AuthenticodeSignature -FilePath .\SampleModule.psm1 -Certificate $cert
```

## Advanced Configuration

### Multi-Environment Publishing

Modify pipeline to support test feeds:

```yaml
- task: PowerShell@2
  displayName: 'Publish to Internal Feed'
  inputs:
    targetType: 'inline'
    script: |
      $repoParams = @{
          Name = 'InternalFeed'
          SourceLocation = 'https://pkgs.dev.azure.com/...'
          PublishLocation = 'https://pkgs.dev.azure.com/...'
          InstallationPolicy = 'Trusted'
      }
      Register-PSRepository @repoParams
      Publish-Module -Path $modulePath -Repository InternalFeed -NuGetApiKey $(InternalFeedApiKey)
```

### Automated Versioning

Use GitVersion or similar:

```yaml
- task: UseGitVersion@5
  inputs:
    versionSpec: '5.x'

- task: PowerShell@2
  displayName: 'Update Module Version'
  inputs:
    script: |
      Update-ModuleManifest -Path .\SampleModule.psd1 -ModuleVersion $(GitVersion.SemVer)
```

## Best Practices

1. **Version Control**: Tag every release
2. **Testing**: Maintain >80% code coverage
3. **Documentation**: Update help with every change
4. **Changelog**: Document breaking changes
5. **Dependencies**: Pin dependency versions in manifest
6. **Validation**: Run PSScriptAnalyzer before commits

## Resources

- [PowerShell Gallery Publishing](https://docs.microsoft.com/powershell/scripting/gallery/how-to/publishing-packages/publishing-a-package)
- [Azure Pipelines YAML Schema](https://docs.microsoft.com/azure/devops/pipelines/yaml-schema)
- [Pester Documentation](https://pester.dev/docs/quick-start)
- [PSScriptAnalyzer Rules](https://github.com/PowerShell/PSScriptAnalyzer/tree/master/RuleDocumentation)
