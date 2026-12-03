<#
The module contains logic to retrieve/set version for an SDK-style .NET project.
#>

$script:versionPropsPath = "src\Version.props"
$script:elPropertyGroup   = "PropertyGroup"
$script:elVersionPrefix   = "VersionPrefix"
$script:elFileVersion     = "FileVersion"
$script:elAssemblyVersion = "AssemblyVersion"
$script:elVersionSuffix   = "VersionSuffix"

function Get-Version {
  [CmdletBinding()]
  [OutputType([string])]
  param ()

  process {
    $propsFullPath = Join-Path (Get-Location) $script:versionPropsPath

    if (-not(Test-Path $propsFullPath)) {
      throw "Version file '$propsFullPath' doesn't exist"
    }

    [xml]$doc = Get-Content -Path $propsFullPath -Raw

    $fileVersionNode = $doc.SelectSingleNode("//" + $script:elFileVersion)
    if ($null -eq $fileVersionNode) {
      throw "Property '$($script:elFileVersion)' doesn't exist in '$propsFullPath'"
    }

    $version = $fileVersionNode.InnerText.Trim()
    if ([string]::IsNullOrWhiteSpace($version)) {
      throw "Property '$($script:elFileVersion)' is empty in '$propsFullPath'"
    }

    $suffix = [string]::Empty
    $suffixNode = $doc.SelectSingleNode("//" + $script:elVersionSuffix)
    if ($null -ne $suffixNode) {
      $suffix = $suffixNode.InnerText.Trim()
    }

    if ([string]::IsNullOrWhiteSpace($suffix)) {
      Write-Output $version
    } else {
      $sanitizedSuffix = $suffix -replace '^-+', ''
      Write-Output "$version-$sanitizedSuffix"
    }
  }
}

function Set-Version {
  [CmdletBinding()]
  param (
    [string]
    $OldVersion,

    [string]
    $OldSuffix,

    [string]
    $NewVersion,

    [string]
    $NewSuffix
  )

  process {
    $propsFullPath = Join-Path (Get-Location) $script:versionPropsPath

    if (-not(Test-Path $propsFullPath)) {
      throw "Version file '$propsFullPath' doesn't exist"
    }
    
    $newFileVersion = $NewVersion -replace "$([Regex]::Escape($NewSuffix))`$", ''

    # Store only first three parts in VersionPrefix for regular branch
    # and only first two parts for release branch
    $newVersionPrefix = $newFileVersion
    if ($newFileVersion -match "^\d+\.\d+\.\d+") {
      $newVersionPrefix = $Matches[0]

      $currentBranch = & git rev-parse --abbrev-ref HEAD

      if ($null -eq $currentBranch) {
        throw "Cannot retrieve current branch name"
      }

      Write-Host "Current branch: $currentBranch"

      if ($currentBranch -match "release/*") {
        if ($newFileVersion -match "^\d+\.\d+") {
          $newVersionPrefix = $Matches[0]
        }
      }
    }

    # Store only major part
    $newAssemblyVersion = $newFileVersion
    if ($newFileVersion -match "^\d+") {
      $newAssemblyVersion = "$($Matches[0]).0.0.0"
    }

    Write-Host "The following versions will be written to Version.props:"
    Write-Host "- FileVersion: $newFileVersion"
    Write-Host "- VersionPrefix: $newVersionPrefix"
    Write-Host "- AssemblyVersion: $newAssemblyVersion"
    if ([string]::IsNullOrEmpty($NewSuffix)) {
      Write-Host "- VersionSuffix: (removed)"
    } else {
      Write-Host "- VersionSuffix: $NewSuffix"
    }

    Write-Host "Updating Version file with new versions"

    [xml]$doc = Get-Content -Path $propsFullPath -Raw

    $pg = $doc.SelectSingleNode("//" + $script:elPropertyGroup)
    if ($null -eq $pg) {
      throw "$($script:elPropertyGroup) element not found in '$propsFullPath'"
    }

    $vpNode = $pg.SelectSingleNode($script:elVersionPrefix)
    if ($null -eq $vpNode) {
      $vpNode = $doc.CreateElement($script:elVersionPrefix)
      $pg.AppendChild($vpNode) | Out-Null
    }
    $fvNode = $pg.SelectSingleNode($script:elFileVersion)
    if ($null -eq $fvNode) {
      $fvNode = $doc.CreateElement($script:elFileVersion)
      $pg.AppendChild($fvNode) | Out-Null
    }
    $avNode = $pg.SelectSingleNode($script:elAssemblyVersion)
    if ($null -eq $avNode) {
      $avNode = $doc.CreateElement($script:elAssemblyVersion)
      $pg.AppendChild($avNode) | Out-Null
    }

    $vpNode.InnerText = $newVersionPrefix
    $fvNode.InnerText = $newFileVersion
    $avNode.InnerText = $newAssemblyVersion

    $vsNode = $pg.SelectSingleNode($script:elVersionSuffix)
    if ([string]::IsNullOrWhiteSpace($NewSuffix)) {
      if ($null -ne $vsNode) {
        $pg.RemoveChild($vsNode) | Out-Null
      }
    } else {
      if ($null -eq $vsNode) {
        $vsNode = $doc.CreateElement($script:elVersionSuffix)
        $pg.AppendChild($vsNode) | Out-Null
      }
      $vsNode.InnerText = $NewSuffix.Trim() -replace '^-+', ''
    }

    $doc.Save($propsFullPath)
    
    Write-Host "Finished updating the file"
  }
}

function Get-VersionPrefix {
  [CmdletBinding()]
  [OutputType([string])]
  param ()

  process {
    $propsFullPath = Join-Path (Get-Location) $script:versionPropsPath

    if (-not(Test-Path $propsFullPath)) {
      throw "Version file '$propsFullPath' doesn't exist"
    }

    [xml]$doc = Get-Content -Path $propsFullPath -Raw

    $fileVersionPrefixNode = $doc.SelectSingleNode("//" + $script:elVersionPrefix)
    if ($null -eq $fileVersionPrefixNode) {
      throw "Property '$($script:elVersionPrefix)' doesn't exist in '$propsFullPath'"
    }

    $version = $fileVersionPrefixNode.InnerText.Trim()
    if ([string]::IsNullOrWhiteSpace($version)) {
      throw "Property '$($script:elVersionPrefix)' is empty in '$propsFullPath'"
    }
    
    Write-Output $version
  }
}

function Test-BuildRunAfterRelease {
  [CmdletBinding()]
  param (
  )
  
  process {
    $currentVersion = Get-Version

    if ($currentVersion -match "^\d+\.\d+") {
      $expectedReleaseBranch = "origin/release/v$($Matches[0])"

      $existingReleaseBranch = & git branch -r --list $expectedReleaseBranch

      if ($LASTEXITCODE -ne 0) {
        throw "Error occured while looking for branch '$expectedReleaseBranch'"
      }

      if ([string]::IsNullOrWhiteSpace($existingReleaseBranch)) {
        Write-Host "There is no release branch '$expectedReleaseBranch'"
        Write-Output $false
      } elseif ($existingReleaseBranch.Trim() -ne $expectedReleaseBranch) {
        Write-Host "Found branch is not the same as expected one. Expected: '$expectedReleaseBranch'. Found: '$($existingReleaseBranch.Trim())'"
        Write-Output $false
      } else {
        Write-Host "Found release branch for current version: '$($existingReleaseBranch.Trim())'"
        Write-Output $true
      }
    } else {
      Write-Host "Couldn't parse current version: '$currentVersion'"
      Write-Output $false
    }
  }
}

<# 
Determines whether this is a 2nd+ build on the release branch.
#>
function Test-HotfixBuild {
  [CmdletBinding()]
  param (
  )

  process {
    $currentBranch = & git rev-parse --abbrev-ref HEAD

    if ($null -eq $currentBranch) {
      throw "Cannot retrieve current branch name"
    }

    Write-Host "Current branch: $currentBranch"

    if ($currentBranch -match "release/*") {
      $currentVersionPrefix = Get-VersionPrefix

      if ($currentVersionPrefix -match '^\d+\.\d+$') {
        Write-Output $true
      } else {
        Write-Output $false
      }
    } else {
      Write-Output $false
    }
  }
}

Export-ModuleMember -Function @('Get-Version', 'Set-Version', 'Test-BuildRunAfterRelease', 'Test-HotfixBuild')
