## set strict mode for module (https://docs.microsoft.com/en-us/powershell/module/microsoft.powershell.core/set-strictmode)
Set-StrictMode -Version 3.0

# start importing module: create logo and output to console...
$ModuleImportLogo=@"
    ___   ___ ______ ___    ___ _  __ ___ __      ________ __   ___ _______ ________ ______ __  ___   ________
   /  /  /  /  __   /  /   /  /  |/  /  /  /     /  _____/  /  /  /  _____/__   ___/  ____/   |/   | /  _____/
  /  /  /  /  /_/  /  /   /  /   |  /     /     /____   /  /__/  /____      /  /  /  __/ /    |    |/____
 /  /__/  /  _____/  /___/  /  |   /  |  |     _____/  /__    __/____/  /  /  /  /  /___/  |    |  |____/  /
/________/__/    /______/__/__/|__/__/|__|    /_______/  /___/ /_______/  /__/  /______/__/|___/|__|______/

"@
# write composed logo to host...
Write-Host -Object $ModuleImportLogo -ForegroundColor Blue

# get platform details...
$OSDescription  = [System.Runtime.InteropServices.RuntimeInformation]::OSDescription
$OSArchitecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture

# set variables for public and private function import...
$DirectorySeparator = [System.IO.Path]::DirectorySeparatorChar
$ModuleName = (Get-Item -Path $PSCommandPath).Basename
$ModuleManifest = $PSScriptRoot + $DirectorySeparator + $ModuleName + '.psd1'

# get public functions from .ps1 files in module's private subfolder...
$PrivateFunctionsPath = $PSScriptRoot + $DirectorySeparator + 'Private'
$PrivateFunctions = Get-ChildItem -Path $PrivateFunctionsPath | Where-Object {$_.Extension -eq '.ps1'}
$PrivateFunctions | ForEach-Object { . $_.FullName }

# get public functions from .ps1 files in module's public subfolder...
$PublicFunctionsPath = $PSScriptRoot + $DirectorySeparator + 'Public'
$PublicFunctions = Get-ChildItem -Path $PublicFunctionsPath | Where-Object {$_.Extension -eq '.ps1'}
$PublicFunctions | ForEach-Object { . $_.FullName }
$PublicAliases = @()

# export all public functions and their aliases if available; the command has already been sourced in above...
$PublicFunctions | ForEach-Object {
    $PublicAlias = Get-Alias -Definition $_.BaseName -ErrorAction SilentlyContinue
    if ($PublicAlias) {
        $PublicAliases += $PublicAlias
        Export-ModuleMember -Function $_.BaseName -Alias $PublicAlias
    }
    else {
        Export-ModuleMember -Function $_.BaseName
    }
}

# set module default parameter values...
$Script:PSDefaultParameterValues.Add('Select-Object:Property','*')
$Script:PSDefaultParameterValues.Add('Out-File:Encoding','utf8')

# configure variables/parameter and default values for the module: common...
$Script:ModuleErrorActionPreference     = 'SilentlyContinue'
$Script:ModuleLcid                      = (Get-Culture).LCID     # culture code (1031=de-DE, 1033=en-US)...
$Script:ModuleOsType                    = switch -Wildcard ($OSDescription) {"*Windows*" {"windows"};"*Linux*" {"linux"};"*Darwin*" {"darwin"};default {throw "Unsupported OS detected..."}}
$Script:ModuleOsArchitecture            = switch ($OSArchitecture) {"X64" {"amd64"};"X86" {"386"};"Arm" {"arm"};"Arm64" {"arm64"};default {throw "Unsupported Architecture detected..."}}
$Script:ModuleOsPlatform                = "{0}_{1}" -f $ModuleOsType,$ModuleOsArchitecture
# $Script:ModuleAppDataPath               = switch -Wildcard ($OSDescription) {"*Windows*" {(Join-Path -Path $ENV:LOCALAPPDATA -ChildPath $ModuleName)};"*Linux*" {(Join-Path -Path "$HOME/.config" -ChildPath $ModuleName)};"*Darwin*" {(Join-Path -Path "$HOME/.config" -ChildPath $ModuleName)}}
# $Script:ModuleLogPath                   = (Join-Path -Path $ModuleAppDataPath -ChildPath "log")
# $Script:ModuleLogFilePath               = (Join-Path -Path $ModuleLogPath -ChildPath ('{0}_{1}.log' -f $ModuleName,(Get-Date -Format 'yyyyMMddHHmmss')))
# $Script:ModuleOutPath                   = (Join-Path -Path $ModuleAppDataPath -ChildPath "out")
$Script:ModuleTempPath                  = [System.IO.Path]::GetTempPath()

# configure variables/parameter and default values for the module: specific...
$Script:ModuleTerraformAppName          = switch -Wildcard ($OSDescription) {"*Windows*" {"terraform.exe"};"*Linux*" {"terraform"};"*Darwin*" {"terraform"}}
$Script:ModuleTerraformAppRootPath      = switch -Wildcard ($OSDescription) {"*Windows*" {Join-Path -Path $ENV:USERPROFILE -ChildPath ".terraform"};"*Linux*" {Join-Path -Path $HOME -ChildPath ".terraform"};"*Darwin*" {Join-Path -Path $HOME -ChildPath ".terraform"}}
$Script:ModuleTerraformToolsRootPath    = switch -Wildcard ($OSDescription) {"*Windows*" {Join-Path -Path $ENV:USERPROFILE -ChildPath ".terraform_Tools"};"*Linux*" {Join-Path -Path $HOME -ChildPath ".terraform_Tools"};"*Darwin*" {Join-Path -Path $HOME -ChildPath ".terraform_Tools"}}
$Script:ModuleTerraformReleasesUri      = 'https://releases.hashicorp.com/terraform'
$Script:ModuleTerraformPlanFile         = "tfplan.plan"
$Script:ModuleTerraformGraphFile        = "tfplan.tfgraph"
# $Script:ModuleHashiCorpPgpKeyId         = '0x34365D9472D7468F'f
# $Script:ModuleHashiCorpPgpKeyServer     = 'keyserver.ubuntu.com'

# create module directories
# if (-not(Test-Path -Path $ModuleAppDataPath)) {New-Item -Path $ModuleAppDataPath -Type Directory -Force}
# if (-not(Test-Path -Path $ModuleLogPath)) {New-Item -Path $ModuleLogPath -Type Directory -Force}
# if (-not(Test-Path -Path $ModuleOutPath)) {New-Item -Path $ModuleOutPath -Type Directory -Force}

# complete importing module: set window title and output info message to console...
$ModuleManifestHashTable = Import-PowerShellDataFile -Path $ModuleManifest
try {$Host.UI.RawUI.WindowTitle="$ModuleName $($ModuleManifestHashTable.ModuleVersion)"}
catch {}
$ModuleImportMessage=@"
PowerShell module '$ModuleName' version $($ModuleManifestHashTable.ModuleVersion). Developed and maintained by $($ModuleManifestHashTable.Author).
This module is licensed under the following conditions: $($($($ModuleManifestHashTable.PrivateData).PSData).LicenseUri).`n
"@
# write composed message to host...
Write-Host -Object $ModuleImportMessage -ForegroundColor DarkGray
