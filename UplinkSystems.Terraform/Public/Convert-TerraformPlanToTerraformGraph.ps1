function Convert-TerraformPlanToTerraformGraph {

	<#
		.SYNOPSIS
		Invoke "terraform state" commands
		.DESCRIPTION
		The function manages Terraform states using "terraform state" commands and options. The
		function does not yet support -var and -var-file parameter of terraform executable.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter $WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER PlanFile [String]
        The parameter -PlanFile specifies the name of the plan file to convert.
		Defaults to: $ModuleTerraformPlanFile
		.PARAMETER GraphFile [String]
        The parameter -GraphFile specifies the name of the tfgraph file to output the results to.
		Defaults to: $ModuleTerraformGraphFile
		.PARAMETER OpenResult [Switch]
		The parameter -OpenResult specifies to open the output with VS Code after it's created.
		.PARAMETER NoColor [Switch]
		The parameter -NoColor specifies that output won't contain any color.
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
		.EXAMPLE
		Convert-TerraformPlanToTerraformGraph
		.EXAMPLE
		Convert-TerraformPlanToTerraformGraph -WorkingDir "C:\TF\Project" -PlanFile "project.plan" -GraphFile "project.tfgraph" -Silent
	#>
    [CmdletBinding(HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Convert-TfPlanToTfGraph')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false)]
		[String] $PlanFile = $ModuleTerraformPlanFile,
		[Parameter(Mandatory=$false)]
		[String] $GraphFile = $ModuleTerraformGraphFile,
		[Parameter(Mandatory=$false)]
		[Switch] $OpenResult,
		[Parameter(Mandatory=$false)]
		[Switch] $NoColor,
		[Parameter(Mandatory=$false)]
		[Switch] $Silent
	)
	begin {
		[Array]$Preferences = $ErrorActionPreference,$WarningPreference,$InformationPreference
		$ErrorActionPreference = 'SilentlyContinue'
		# process some validation checks before processing any command...
		if (-not(Test-Path -Path $WorkingDir)) {Write-Host -Object "The given working directory `'$WorkingDir`' does not exist... Exit..."; exit}
		elseif (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $PlanFile))) {Write-Host -Object "The plan file `'$PlanFile`' does not exist... Exit..."; exit}
		else {}
	}
	process {
		# running/executing terraform command...
		$ConvertArguments = @("show","-json",$PlanFile)
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			Write-Host -Object "-> Converting plan file to Graph by running command `'terraform $([string]$ConvertArguments)`'...`n" -ForegroundColor DarkGray
		}
		Start-Sleep -Seconds 2
		Start-Process -FilePath "terraform.exe" -ArgumentList $([string]$ConvertArguments) -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait -RedirectStandardOutput $(Join-Path -Path $WorkingDir -ChildPath $GraphFile) | Out-Null
		Start-Sleep -Seconds 2
		if (-not($(Join-Path -Path $WorkingDir -ChildPath $GraphFile))) { Write-Host "Failed to create $GraphFile... Exit..."; exit}
		# opening result if selected...
		if ($OpenResult.IsPresent) {
			if ($ENV:PATH -notlike "*Microsoft VS Code*") {Write-Host -Object "VS Code is not installed on this system... Exit..."; exit}
			elseif (-not(($Script:Extension = code --list-extensions --show-versions) -like "*terraform-graph*")) {Write-Host -Object "The VS Code Terraform Graph extension is not installed... Exit..."; exit}
			else {
				Start-Process -FilePath "code.exe" -ArgumentList $(Join-Path -Path $WorkingDir -ChildPath $GraphFile) -NoNewWindow | Out-Null
			}
		}
	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}