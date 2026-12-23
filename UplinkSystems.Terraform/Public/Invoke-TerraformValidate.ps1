function Invoke-TerraformValidate {
	<#
		.SYNOPSIS
		Invoke "terraform.exe validate" command
		.DESCRIPTION
		The function to validates Terraform code.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER ArgumentList [String[]]
		The parameter -ArgumentList specifies to execute terraform validate with a custom list of arguments
		instead of using the guided method. Only the arguments are needed (without "validate"). The arguments
		can be provided provided as a single string ("Arg1 Arg2 Arg3") or as list of strings ("Arg1","Arg2",
		"Arg3").
		.PARAMETER Json [Switch]
		The parameter -Json produce output in a machine-readable JSON format, suitable for use in text editor
		integrations and other automated systems. Always disables color.
		.PARAMETER NoColor [Switch]
		The parameter -NoColor specifies that output won't contain any color.
		.PARAMETER NoTests [Switch]
		The parameter $NoTest specifies that Terraform will not validate test files.
		.PARAMETER Query [Switch]
		The parameter -Query specifies that the Terraform will also validate .tfquery.hcl files.
		.PARAMETER TestDirectory [String]
		The parameter -TestDirectory set the test directory for Terraform.
		Alias: TestDir
        .PARAMETER VarFile [String]
        The parameter -VarFile specifies to load variable values from the given file, in addition
        to the default files terraform.tfvars and *.auto.tfvars.
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
		.EXAMPLE
		Invoke-TerraformValidate -WorkingDir "C:\Terraform\Project"
		Invoke-TerraformValidate -WorkingDir "Project" -Json
		Invoke-TerraformValidate -WorkingDir "Project" -ArgumentList "Json","NoColor" -Silent
	#>
	[CmdletBinding(SupportsShouldProcess=$true,DefaultParameterSetName='Validate',HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Invoke-TfValidate')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false,ParameterSetName='Custom')]
		[String[]] $ArgumentList,
		[Parameter(Mandatory=$false,ParameterSetName='Validate')]
		[Switch] $Json,
		[Parameter(Mandatory=$false,ParameterSetName='Validate')]
		[Switch] $NoColor,
		[Parameter(Mandatory=$false,ParameterSetName='Validate')]
		[Switch] $NoTests,
		[Parameter(Mandatory=$false,ParameterSetName='Validate')]
		[Switch] $Query,
		[Parameter(Mandatory=$false,ParameterSetName='Validate')] [Alias("TestDir")]
		[String] $TestDirectory,
		[Parameter(Mandatory=$false,ParameterSetName='Validate')]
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
		elseif (($PSCmdlet.ParameterSetName -ne 'Custom') -and ($VarFile) -and (-not($VarFile.EndsWith(".tfvars")))) {Write-Host -Object "The given var-file `'$VarFile`' has an invalid name... Exit..."; exit}
		elseif (($PSCmdlet.ParameterSetName -ne 'Custom') -and ($VarFile) -and (-not (Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $VarFile)))) {Write-Host -Object "The given var-file `'$VarFile`'does not exist... Exit..."; exit}
		else {}
	}
	process {
		# built list of arguments depending on selected task...
		$ValidateArguments = @("validate")
		switch ($PSCmdLet.ParameterSetName) {
			'Custom' {$ValidateArguments = $ValidateArguments + $ArgumentList}
			default {
				if ($Json.IsPresent) {$ValidateArguments = $ValidateArguments + ("-json")}
				if ($NoColor.IsPresent) {$ValidateArguments = $ValidateArguments + ("-no-color")}
				if ($NoTests.IsPresent) {$ValidateArguments = $ValidateArguments + ("-no-tests")}
				if ($TestDirectory) {$ValidateArguments = $ValidateArguments + ("-test-directory=$TestDirectory")}
				if ($Query.IsPresent) {$ValidateArguments = $ValidateArguments + ("-query")}
				if ($VarFile) {$ValidateArguments = $ValidateArguments + ("-var-file=$VarFile")}
			}
		}
		# running/executing terraform command...
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			Write-Host -Object "-> Validating code by running command `'terraform $([string]$ValidateArguments)`'...`n" -ForegroundColor DarkGray
		}
		Start-Sleep -Seconds 2
		Start-Process -FilePath "terraform.exe" -ArgumentList "$([string]$ValidateArguments)" -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait | Out-Null
		Start-Sleep -Seconds 2
	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}