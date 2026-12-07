<#
Pester tests for build\project-version-manager.psm1 (for Pester 6)

Run with: Invoke-Pester -Path .\project-version-manager.Tests.ps1
#>

$global:pvmModulePath = Join-Path $PSScriptRoot 'project-version-manager.psm1'

$global:pvmDefaultPropsXml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix>1.17.0</VersionPrefix>
    <FileVersion>1.17.0.115</FileVersion>
    <AssemblyVersion>1.0.0.0</AssemblyVersion>
  </PropertyGroup>
</Project>
'@

function global:Write-PropsFixture {
  [CmdletBinding()]
  param (
    [Parameter(Mandatory = $true)]
    [string]$Xml,

    [Parameter(Mandatory = $true)]
    [string]$Path
  )
  Set-Content -Path $Path -Value $Xml -Encoding ASCII
}

function global:Read-PropsValues {
  [CmdletBinding()]
  param (
    [Parameter(Mandatory = $true)]
    [string]$Path
  )
  [xml]$doc = Get-Content -Path $Path -Raw
  return [PSCustomObject]@{
    VersionPrefix = $(if ($null -ne $doc.SelectSingleNode('//VersionPrefix')) { $doc.SelectSingleNode('//VersionPrefix').InnerText.Trim() } else { $null })
    FileVersion   = $(if ($null -ne $doc.SelectSingleNode('//FileVersion'))   { $doc.SelectSingleNode('//FileVersion').InnerText.Trim() }   else { $null })
    AssemblyVersion = $(if ($null -ne $doc.SelectSingleNode('//AssemblyVersion')) { $doc.SelectSingleNode('//AssemblyVersion').InnerText.Trim() } else { $null })
    VersionSuffix = $(if ($null -ne $doc.SelectSingleNode('//VersionSuffix')) { $doc.SelectSingleNode('//VersionSuffix').InnerText.Trim() } else { $null })
  }
}

function global:git {
  [CmdletBinding()]
  param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$GitArgs
  )
  Set-Variable -Name LASTEXITCODE -Value 0 -Scope Global

  if ($null -ne $global:gitStubExitCode) {
    Set-Variable -Name LASTEXITCODE -Value $global:gitStubExitCode -Scope Global
  }

  if ($null -ne $global:gitStubOutput) {
    Write-Output $global:gitStubOutput
  }
}

# ============================================================================
# Get-Version
# ============================================================================
Describe "Get-Version" {
  BeforeAll {
    Import-Module $global:pvmModulePath -Force

    $script:srcDir = Join-Path $TestDrive 'src'
    New-Item -ItemType Directory -Path $script:srcDir -Force | Out-Null
    $script:propsFile = Join-Path $script:srcDir 'Version.props'
  }

  AfterAll {
    Remove-Variable -Name gitStubOutput, gitStubExitCode -Scope Global -ErrorAction SilentlyContinue
  }

  BeforeEach {
    Set-Location $TestDrive
    $global:gitStubOutput = $null
    $global:gitStubExitCode = $null
  }

  It "returns FileVersion when no VersionSuffix element exists" {
    Write-PropsFixture -Xml $global:pvmDefaultPropsXml -Path $script:propsFile
    Get-Version | Should -Be "1.17.0.115"
  }

  It "appends suffix with dash separator when VersionSuffix is present" {
    $xml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix>1.17.0</VersionPrefix>
    <FileVersion>1.17.0.115</FileVersion>
    <AssemblyVersion>1.0.0.0</AssemblyVersion>
    <VersionSuffix>beta.1</VersionSuffix>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    Get-Version | Should -Be "1.17.0.115-beta.1"
  }

  It "strips leading dash from VersionSuffix before appending" {
    $xml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix>1.17.0</VersionPrefix>
    <FileVersion>1.17.0.115</FileVersion>
    <AssemblyVersion>1.0.0.0</AssemblyVersion>
    <VersionSuffix>-alpha</VersionSuffix>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    Get-Version | Should -Be "1.17.0.115-alpha"
  }

  It "throws when the Version.props file is missing" {
    Remove-Item $script:propsFile -Force -ErrorAction SilentlyContinue
    { Get-Version } | Should-Throw -ExceptionMessage "*doesn't exist*"
  }

  It "throws when FileVersion element is missing" {
    $xml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix>1.17.0</VersionPrefix>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    { Get-Version } | Should-Throw -ExceptionMessage "*'FileVersion' doesn't exist*"
  }

  It "throws when FileVersion element is empty" {
    $xml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix>1.17.0</VersionPrefix>
    <FileVersion></FileVersion>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    { Get-Version } | Should-Throw -ExceptionMessage "*'FileVersion' is empty*"
  }
}

# ============================================================================
# Set-Version
# ============================================================================
Describe "Set-Version" {
  BeforeAll {
    Import-Module $global:pvmModulePath -Force
    $script:srcDir = Join-Path $TestDrive 'src'
    New-Item -ItemType Directory -Path $script:srcDir -Force | Out-Null
    $script:propsFile = Join-Path $script:srcDir 'Version.props'
  }

  AfterAll {
    Remove-Variable -Name gitStubOutput, gitStubExitCode -Scope Global -ErrorAction SilentlyContinue
  }

  BeforeEach {
    Set-Location $TestDrive
    Write-PropsFixture -Xml $global:pvmDefaultPropsXml -Path $script:propsFile
    $global:gitStubOutput = $null
    $global:gitStubExitCode = $null
  }

  It "sets FileVersion, VersionPrefix and AssemblyVersion in master branch" {
    $global:gitStubOutput = "master"
    Set-Version -OldVersion "1.17.0.115" -OldSuffix "" -NewVersion "2.0.0.5" -NewSuffix ""
    $vals = Read-PropsValues -Path $script:propsFile
    $vals.FileVersion | Should -Be "2.0.0.5"
    $vals.VersionPrefix | Should -Be "2.0.0"
    $vals.AssemblyVersion | Should -Be "2.0.0.0"
  }

  It "strips suffix from NewVersion to compute FileVersion" {
    $global:gitStubOutput = "master"
    Set-Version -OldVersion "" -OldSuffix "" -NewVersion "2.0.0.5-beta" -NewSuffix "-beta"
    $vals = Read-PropsValues -Path $script:propsFile
    $vals.FileVersion | Should -Be "2.0.0.5"
  }

  It "adds VersionSuffix element when NewSuffix is provided" {
    $global:gitStubOutput = "master"
    Set-Version -OldVersion "" -OldSuffix "" -NewVersion "2.0.0.5" -NewSuffix "beta"
    $vals = Read-PropsValues -Path $script:propsFile
    $vals.VersionSuffix | Should -Be "beta"
  }

  It "removes VersionSuffix element when NewSuffix is empty" {
    $xml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix>1.17.0</VersionPrefix>
    <FileVersion>1.17.0.115</FileVersion>
    <AssemblyVersion>1.0.0.0</AssemblyVersion>
    <VersionSuffix>alpha</VersionSuffix>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    $global:gitStubOutput = "master"
    Set-Version -OldVersion "" -OldSuffix "alpha" -NewVersion "2.0.0.5" -NewSuffix ""
    $vals = Read-PropsValues -Path $script:propsFile
    $vals.VersionSuffix | Should -Be $null
  }

  It "truncates VersionPrefix to 2 parts on release branch" {
    $global:gitStubOutput = "release/v1.17"
    Set-Version -OldVersion "" -OldSuffix "" -NewVersion "1.17.0.5" -NewSuffix ""
    $vals = Read-PropsValues -Path $script:propsFile
    $vals.VersionPrefix | Should -Be "1.17"
  }

  It "keeps non-numeric version unchanged" {
    Set-Version -OldVersion "" -OldSuffix "" -NewVersion "abc" -NewSuffix ""
    $vals = Read-PropsValues -Path $script:propsFile
    $vals.FileVersion | Should -Be "abc"
    $vals.VersionPrefix | Should -Be "abc"
    $vals.AssemblyVersion | Should -Be "abc"
  }

  It "throws when the Version.props file is missing" {
    Remove-Item $script:propsFile -Force
    { Set-Version -OldVersion "" -OldSuffix "" -NewVersion "2.0.0.5" -NewSuffix "" } | Should-Throw -ExceptionMessage "*doesn't exist*"
  }

  It "throws when git returns null for branch name" {
    { Set-Version -OldVersion "" -OldSuffix "" -NewVersion "2.0.0.5" -NewSuffix "" } | Should-Throw -ExceptionMessage "*Cannot retrieve current branch name*"
  }
}

# ============================================================================
# Get-VersionPrefix (not exported — invoked via module scope)
# ============================================================================
Describe "Get-VersionPrefix" {
  BeforeAll {
    Import-Module $global:pvmModulePath -Force
    $script:srcDir    = Join-Path $TestDrive 'src'
    New-Item -ItemType Directory -Path $script:srcDir -Force | Out-Null
    $script:propsFile = Join-Path $script:srcDir 'Version.props'
  }

  AfterAll {
    Remove-Variable -Name gitStubOutput, gitStubExitCode -Scope Global -ErrorAction SilentlyContinue
  }

  BeforeEach {
    Set-Location $TestDrive
  }

  It "returns the VersionPrefix value" {
    Write-PropsFixture -Xml $global:pvmDefaultPropsXml -Path $script:propsFile
    $result = & (Get-Module project-version-manager) { Get-VersionPrefix }
    $result | Should -Be "1.17.0"
  }

  It "throws when the file is missing" {
    Remove-Item $script:propsFile -Force -ErrorAction SilentlyContinue
    { & (Get-Module project-version-manager) { Get-VersionPrefix } } | Should-Throw -ExceptionMessage "*doesn't exist*"
  }

  It "throws when VersionPrefix element is missing" {
    $xml = @'
<Project>
  <PropertyGroup>
    <FileVersion>1.17.0.115</FileVersion>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    { & (Get-Module project-version-manager) { Get-VersionPrefix } } | Should-Throw -ExceptionMessage "*'VersionPrefix' doesn't exist*"
  }

  It "throws when VersionPrefix is empty" {
    $xml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix></VersionPrefix>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    { & (Get-Module project-version-manager) { Get-VersionPrefix } } | Should-Throw -ExceptionMessage "*'VersionPrefix' is empty*"
  }
}

# ============================================================================
# Test-BuildRunAfterRelease
# ============================================================================
Describe "Test-BuildRunAfterRelease" {
  BeforeAll {
    Import-Module $global:pvmModulePath -Force
    $script:srcDir    = Join-Path $TestDrive 'src'
    New-Item -ItemType Directory -Path $script:srcDir -Force | Out-Null
    $script:propsFile = Join-Path $script:srcDir 'Version.props'
  }

  AfterAll {
    Remove-Variable -Name gitStubOutput, gitStubExitCode -Scope Global -ErrorAction SilentlyContinue
  }

  BeforeEach {
    Set-Location $TestDrive
    Write-PropsFixture -Xml $global:pvmDefaultPropsXml -Path $script:propsFile
    $global:gitStubOutput = $null
    $global:gitStubExitCode = $null
  }

  It "returns true when the expected release branch exists" {
    # FileVersion is 1.17.0.115 → major.minor = 1.17 → expects origin/release/v1.17
    $global:gitStubOutput = "origin/release/v1.17"
    $result = Test-BuildRunAfterRelease
    $result | Should -Be $true
  }

  It "returns false when git returns empty output (branch not found)" {
    $global:gitStubOutput = $null
    $result = Test-BuildRunAfterRelease
    $result | Should -Be $false
  }

  It "returns false when git returns a different branch name" {
    $global:gitStubOutput = "origin/release/v9.99"
    $result = Test-BuildRunAfterRelease
    $result | Should -Be $false
  }

  It "throws on non-zero git exit code" {
    $global:gitStubExitCode = 1
    { Test-BuildRunAfterRelease } | Should-Throw -ExceptionMessage "*Error occured*"
  }

  It "returns false when the version is unparseable" {
    $xml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix>abc</VersionPrefix>
    <FileVersion>not-a-version</FileVersion>
    <AssemblyVersion>1.0.0.0</AssemblyVersion>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    $result = Test-BuildRunAfterRelease
    $result | Should -Be $false
  }
}

# ============================================================================
# Test-HotfixBuild
# ============================================================================
Describe "Test-HotfixBuild" {
  BeforeAll {
    Import-Module $global:pvmModulePath -Force
    $script:srcDir    = Join-Path $TestDrive 'src'
    New-Item -ItemType Directory -Path $script:srcDir -Force | Out-Null
    $script:propsFile = Join-Path $script:srcDir 'Version.props'
  }

  AfterAll {
    Remove-Variable -Name gitStubOutput, gitStubExitCode -Scope Global -ErrorAction SilentlyContinue
  }

  BeforeEach {
    Set-Location $TestDrive
    Write-PropsFixture -Xml $global:pvmDefaultPropsXml -Path $script:propsFile
    $global:gitStubOutput = $null
    $global:gitStubExitCode = $null
  }

  It "returns true on a release branch with a 2-part version prefix" {
    # defaultPropsXml has VersionPrefix = 1.17.0 (3 parts) — override to 2-part
    $xml = @'
<Project>
  <PropertyGroup>
    <VersionPrefix>1.17</VersionPrefix>
    <FileVersion>1.17.0.5</FileVersion>
    <AssemblyVersion>1.0.0.0</AssemblyVersion>
  </PropertyGroup>
</Project>
'@
    Write-PropsFixture -Xml $xml -Path $script:propsFile
    $global:gitStubOutput = "release/v1.17"
    $result = Test-HotfixBuild
    $result | Should -Be $true
  }

  It "returns false on a non-release branch" {
    $global:gitStubOutput = "master"
    $result = Test-HotfixBuild
    $result | Should -Be $false
  }

  It "returns false on a release branch with a 3-part version prefix" {
    # defaultPropsXml already has VersionPrefix = 1.17.0 (3 parts)
    $global:gitStubOutput = "release/v1.17"
    $result = Test-HotfixBuild
    $result | Should -Be $false
  }

  It "throws when git returns null for branch name" {
    $global:gitStubOutput = $null
    { Test-HotfixBuild } | Should-Throw -ExceptionMessage "*Cannot retrieve current branch name*"
  }
}
