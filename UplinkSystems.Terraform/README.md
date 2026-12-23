## Module 'UplinkSystems.Terraform'

### Description

The module **UplinkSystems.Terraform** provides PowerShell functions for the following tasks:
* manage installation of Terraform executable where software distribution or package manager like MECM or Chocolatey is not available  
* manage Terraform projects from PowerShell scripts where Azure DevOps pipelining or GitHub Actions is not available for automation  
* manage fancy supporting tasks for Terraform projects  
  
To achieve this goal the module contains the following public functions that can be used with its parameters to automate Terraform project commands:  
  
* <code>Convert-TerraformPlanToTerraformGraph</code>
* <code>Get-TerraformApplicationReleaseNumber</code>
* <code>Install-TerraformApplicationVersion</code>
* <code>Invoke-TerraformApply</code>
* <code>Invoke-TerraformCustom</code>
* <code>Invoke-TerraformDestroy</code>
* <code>Invoke-TerraformGet</code>
* <code>Invoke-TerraformInit</code>
* <code>Invoke-TerraformPlan</code>
* <code>Invoke-TerraformState</code>
* <code>Invoke-TerraformValidate</code>
* <code>Invoke-TerraformWorkingDirectoryCleanup</code>
* <code>New-TerraformCloudOrganization</code>
* <code>New-TerraformPlanHtmlReport</code>
* <code>New-TerraformProject</code>
* <code>Set-TerraformApplicationActiveVersion</code>
* <code>Set-TerraformEnvironmentVariable</code>
* <code>Stop-TerraformProcess</code>
* <code>Test-TerraformRequirement</code>
* <code>Unblock-TerraformStateFileAzureBackend</code>
* <code>Uninstall-TerraformApplicationVersion</code>
  
For detailed information about each functions options please refer to each function's comment based help.  
  
Please note:  
The module is currently intended to run on Windows operating systems only.  

### Requirements

| Name | Version |
|------|---------|
| <a name="requirement_powershell"></a> [PowerShell](#requirement\_powershell) | >= 7.4.0 |

### Release Notes
  
#### 2.0.0

BREAKING CHANGES:
* All functions that invoke a terraform command have been redesigned. Most commands should continue to work because changes affect the implementation of new parameters and options primarily. Nevertheless, especially <code>bool</code> parameters have been changed to <code>switch</code> parameters in some cases, e.g. old <code>Invoke-TerraformInit -Upgrade $true</code> is now <code>Invoke-TerraformInit -Upgrade</code> only. Please refer to the comment-based help of the functions!  
  
NEW FEATURES:
* Strict-Mode version 3.0 enabled for module
* Added default variables and values to module file and functions
* New module function: <code>Convert-TerraformPlanToTerraformGraph</code>
* New module function: <code>New-TerraformPlanHtmlReport</code>  
The function ruses the external PowerShell module 'TfPlanVisualizer' developed by Jordan Walker, which has been added to the module manifest as required module.  
https://www.powershellgallery.com/packages/TfPlanVisualizer
  
IMPROVEMENTS:
* Added installing of ARM64 Terraform versions to <code>Install-TerraformApplicationVersion</code>.
* Added handling of ARM64 Terraform versions to <code>Set-TerraformApplicationActiveVersion</code>.
  
#### 1.5.0

NEW FEATURES:  
* New module function: <code>New-TerraformCloudOrganization</code>
  
IMPROVEMENTS:
* Added status output to <code>Invoke-TerraformState</code> function.
  
#### 1.4.0
  
NEW FEATURES:  
* New module function: <code>Get-TerraformApplicationReleaseNumber</code>
* New module function: <code>Invoke-TerraformState</code>
* New module function: <code>New-TerraformProject</code>

IMPROVEMENTS:
* Changed processing of $WorkingDir parameter in all affected functions to improve how they switch between working- and PSScript-directories.  
* <code>Test-TerraformRequirements</code> now evaluates and uses latest Terraform version as minimum version if no version is specified instead of using a static default value.

REMOVED FEATURES:
* Removed legacy module function: <code>Install-Terraform</code>
* Removed legacy module function: <code>Invoke-TerraformStatePull</code>; now part of new function <code>Invoke-TerraformState</code> with parameter <code>-Backup</code>
* Removed legacy module function: <code>Invoke-TerraformStatePush</code>; now part of new function <code>Invoke-TerraformState</code> with parameter <code>-Restore</code>
* Removed legacy module function: <code>Uninstall-Terraform</code>
* Removed legacy private module function: <code>Compare-TerraformVersion</code>
* Removed legacy private module function: <code>Get-TerraformVersionAvailable</code>
* Removed legacy private module function: <code>Get-TerraformVersionInstalled</code>
  
#### 1.3.0
  
BREAKING CHANGES:  
* Module function <code>Install-Terraform</code> and its related private functions are now marked as legacy. The function only supports machine-based single-version setups which requires admin permissions. It is now replaced by new function <code>Install-TerraformApplicationVersion</code> which supports user-profile-based multi-version setups without admin permissions. The legacy function will be removed in the next release.
* Module function <code>Uninstall-Terraform</code> and its related private functions are now marked as legacy. The function only supports machine-based single-version setups which requires admin permissions. It is now replaced by new function <code>Uninstall-TerraformApplicationVersion</code> which supports user-profile-based multi-version setups without admin permissions. The legacy function will be removed in the next release.
  
NEW FEATURES:  
* New module function: <code>Install-TerraformApplicationVersion</code>
* New module function: <code>Set-TerraformApplicationActiveVersion</code>
* New module function: <code>Uninstall-TerraformApplicationVersion</code>
* New module private function: <code>Get-TerraformApplicationActiveVersion</code>
* New module private function: <code>Get-TerraformApplicationDefaultRootPath</code>
* New module private function: <code>Get-TerraformApplicationCurrentPlatform</code>

#### 1.2.0

BREAKING CHANGES:  
* Updated PowerShell minimum version requirement to 7.4.0.
  
NEW FEATURES:  
* New module function: <code>Invoke-TerraformStatePull</code>
* New module function: <code>Invoke-TerraformStatePush</code>
* New module function: <code>Stop-TerraformProcess</code>
* New module function: <code>Unblock-TerraformStateFileAzureBackend</code>
  
IMPROVEMENTS:
* Improved handling of preference values when entering/exiting the function.
* Optimized and cleaned up existing functions' code.

#### 1.1.1

BUG FIX:  
* <code>Install-Terraform</code>: fixed a bug where available Terraform version could not be detected cause by a faulty parameter.  

#### 1.1.0

BREAKING CHANGES:  
* Existing function <code>Install-TerraformApplication</code> changed to <code>Install-Terraform</code>.

NEW FEATURES:  
* New module function: <code>Uninstall-Terraform</code>
* New module private function: <code>Compare-TerraformVersion</code>
* New module private function: <code>Get-TerraformVersionAvailable</code>
* New module private function: <code>Get-TerraformVersionInstalled</code>

IMPROVEMENTS:
* <code>Install-Terraform</code>: improved pre-check order.
* <code>Install-Terraform</code>: added -Update switch to select to update existing Terraform installation.
* <code>Install-Terraform</code>: changed RunAsAdmin detection method from direct code to <code>Test-TerraformRunningAsAdmin</code> private function.
* <code>Install-Terraform</code>: changed online available Terraform version detection from direct code to new <code>Get-TerraformVersionAvailable</code> private function.
* <code>Test-TerraformRequirement</code>: added module's minimum Terraform version number validation; the minimum version has a default value matching the latest tested version (currently "1.12.0") but can be configured by passing a differnt value for the $MinTerraformVersion parameter.

#### 1.0.3

BUG FIX:  
* <code>UplinkSystems.Terraform.psm1</code>: resized module logo and removed window/buffer size configuration for better host compatibility and to fix terminating errors on import with Windows 11 in some cases.

#### 1.0.2

BUG FIX:  
* <code>Install-TerraformApplication</code>: changed method to add Terraform installation path to PATH environment variable as previous method was not persistent.

#### 1.0.1

BUG FIX:  
* <code>Invoke-TerraformApply</code>: fixed bug where <code>-lock=</code> string is redundant in <code>Start-Process</code>.

#### 1.0.0

NOTES:  
* Version 1.0.0 is the initial release of the UplinkSystems.Terraform PowerShell module.  

FEATURES:  
* New module function: <code>Install-TerraformApplication</code>
* New module function: <code>Invoke-TerraformApply</code>
* New module function: <code>Invoke-TerraformCustom</code>
* New module function: <code>Invoke-TerraformDestroy</code>
* New module function: <code>Invoke-TerraformGet</code>
* New module function: <code>Invoke-TerraformInit</code>
* New module function: <code>Invoke-TerraformPlan</code>
* New module function: <code>Invoke-TerraformValidate</code>
* New module function: <code>Invoke-TerraformWorkingDirectoryCleanup</code>
* New module function: <code>Set-TerraformEnvironmentVariable</code>
* New module function: <code>Test-TerraformRequirement</code>
* New module private function: <code>Test-TerraformRunningAsAdmin</code>
* New module private function: <code>Test-TerraformWorkingDirectory</code>