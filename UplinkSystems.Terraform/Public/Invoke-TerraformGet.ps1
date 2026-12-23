function Invoke-TerraformGet {
	<#
		.SYNOPSIS
		Invoke "terraform.exe get" command
		.DESCRIPTION
		The function downloads/updates modules before planning/applying changes using "terraform.exe get" command.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER ArgumentList [String[]]
		The parameter -ArgumentList specifies to execute terraform get with a custom list of arguments instead 
		of using the guided method. Only the arguments are needed (without "get"). The arguments can be provided
		as a single string ("Arg1 Arg2 Arg3") or as list of strings ("Arg1","Arg2","Arg3").
		.PARAMETER Update [Switch]
		The parameter -Update specifies to check already-downloaded modules for available updates and install
         the newest versions available.
		.PARAMETER NoColor [Switch]
		The parameter -NoColor specifies that output won't contain any color.
		.PARAMETER TestDirectory [String]
		The parameter -TestDirectory set the test directory for Terraform.
		Alias: TestDir
        .PARAMETER VarFile [String]
        The parameter -VarFile specifies to load variable values from the given file, in addition
        to the default files terraform.tfvars and *.auto.tfvars.
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
		.EXAMPLE
		Invoke-TerraformGet -WorkingDir "C:\Terraform\Project"
		Invoke-TerraformGet -Update -NoColor
		Invoke-TerraformInit -ArgumentList "-no-color"
		Invoke-TerraformInit -WorkingDir "Project" -ArgumentList "-updated","-var 'VAR1=Value1'"
	#>
	[CmdletBinding(SupportsShouldProcess=$true,DefaultParameterSetName='Get',HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Invoke-TfGet')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false,ParameterSetName='Custom')]
		[String[]] $ArgumentList,
		[Parameter(Mandatory=$false,ParameterSetName='GetUpdate')]
		[Switch] $Update,
		[Parameter(Mandatory=$false,ParameterSetName='Get')]
		[Parameter(Mandatory=$false,ParameterSetName='GetUpdate')]
		[Switch] $NoColor,
		[Parameter(Mandatory=$false,ParameterSetName='Get')]
		[Parameter(Mandatory=$false,ParameterSetName='GetUpdate')]
		[Alias("TestDir")]
		[String] $TestDirectory,
		[Parameter(Mandatory=$false,ParameterSetName='Get')]
		[Parameter(Mandatory=$false,ParameterSetName='GetUpdate')]
		[String] $VarFile,
		[Parameter(Mandatory=$false)]
		[Switch] $Silent
	)
	begin {
		[Array]$Preferences = $ErrorActionPreference,$WarningPreference,$InformationPreference
		$ErrorActionPreference = 'SilentlyContinue'
		# process some validation checks before processing any command...
		if (-not(Test-Path -Path $WorkingDir)) {Write-Host -Object "The given working directory `'$WorkingDir`' does not exist... Exit..."; exit}
		elseif (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath "*.tf"))) {Write-Host -Object "The given working directory `'$WorkingDir`' does not contain Terraform files... Exit..."; exit}
		else {}
	}
	process {
		# built list of arguments depending on selected task...
		$GetArguments = @("get")
		switch ($PSCmdLet.ParameterSetName) {
			'Custom' {$GetArguments = $GetArguments + $ArgumentList}
			default {
				switch ($PSCmdLet.ParameterSetName) {
					'GetUpdate' {$GetArguments = $GetArguments + ("-update")}
				}
				if ($NoColor.IsPresent) {$GetArguments = $GetArguments + ("-no-color")}
				if ($TestDirectory) {$GetArguments = $GetArguments + ("-test-directory=$TestDirectory")}
				if ($VarFile) {$GetArguments = $GetArguments + ("-var-file=$VarFile")}
			}
		}
		# running/executing terraform command...
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			Write-Host -Object "-> Running command: `'terraform $([string]$GetArguments)`'...`n" -ForegroundColor DarkGray
		}
		Start-Sleep -Seconds 2
		Start-Process -FilePath "terraform.exe" -ArgumentList "$([string]$GetArguments)" -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait | Out-Null
		Start-Sleep -Seconds 2
	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}