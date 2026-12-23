
function Invoke-TerraformWorkingDirectoryCleanup {
	<#
		.SYNOPSIS
		Cleanup the working directory
		.DESCRIPTION
		The function runs a cleanup of the working directory for the following files:
        - plan file
        - plan tfgraph file
        The function can be used before and after deployment to run a cleanup.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
        .PARAMETER PlanFile [string]
        The parameter -PlanFile specifies the name of the plan file to search for.
        Default: $ModuleTerraformPlanFile
        .PARAMETER GraphFile [string]
        The parameter -GraphFile specifies the name of the plan tfgraph file to search for.
        Default: $ModuleTerraformGraphFile
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
        .EXAMPLE
        Invoke-TerraformWorkingDirectoryCleanup
        .EXAMPLE
        Invoke-TerraformWorkingDirectoryCleanup -WorkingDir "C:\Terraform\ProjectName" -OutFile "terraformplan"
	#>

	[CmdletBinding(SupportsShouldProcess=$true,HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
    [Alias ('Invoke-TfWorkingDirCleanup')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
        [Parameter(Mandatory=$false)]
        [String] $PlanFile = $ModuleTerraformPlanFile,
        [Parameter(Mandatory=$false)]
        [String] $GraphFile = $ModuleTerraformGraphFile,
        [Parameter(Mandatory=$false)]
        [Switch] $Silent
    )
    begin {
        [Array]$Preferences = $ErrorActionPreference,$WarningPreference,$InformationPreference
        $ErrorActionPreference = 'SilentlyContinue'
        $PlanFilePath = Join-Path -Path $WorkingDir -ChildPath $PlanFile
        $GraphFilePath = Join-Path -Path $WorkingDir -ChildPath $GraphFile
		# process some validation checks before processing any command...
		if (-not(Test-Path -Path $WorkingDir)) {Write-Host -Object "The given working directory `'$WorkingDir`' does not exist... Exit..."; exit}
		elseif (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath "*.tf"))) {Write-Host -Object "The given working directory `'$WorkingDir`' does not contain Terraform files... Exit..."; exit}
		else {}
    }
    process {
        if (-not($Silent.IsPresent) -and ((Test-Path -Path $PlanFilePath) -or (Test-Path -Path $GraphFilePath))) {
            Write-Host -Object "`n$($WorkingDir) " -ForegroundColor White -NoNewLine
            Write-Host -Object "-> Files found in project folder, cleaning up...`n" -ForegroundColor DarkGray
            Start-Sleep -Seconds 2
        }
        if (Test-Path -Path $PlanFilePath) {
            Remove-Item -Path $PlanFilePath -Force
        }
        if (Test-Path -Path $GraphFilePath) {
            Remove-Item -Path $GraphFilePath -Force
        }
    }
    end {
        $ErrorActionPreference = $Preferences[0]
    }
}
