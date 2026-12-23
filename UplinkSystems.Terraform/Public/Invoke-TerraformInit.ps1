function Invoke-TerraformInit {
	<#
		.SYNOPSIS
		Invoke "terraform.exe init" command
		.DESCRIPTION
		The function initializes a Terraform project folder using "terraform init" command and options
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER ArgumentList [String[]]
		The parameter -ArgumentList specifies to execute terraform get with a custom list of arguments
		instead of using the guided method. Only the arguments are needed (without "get"). The arguments
		can be provided as a single string ("Arg1 Arg2 Arg3") or as list of strings ("Arg1","Arg2","Arg3").
		.PARAMETER Upgrade [Switch]
		The parameter -Upgrade specifies to install the latest module and provider versions allowed
		within configured constraints, overriding the default behavior of selecting exactly the version
		recorded in the dependency lockfile.
		.PARAMETER Reconfigure [Switch]
		The parameter -Reconfigure specifies to reconfigure a backend, ignoring any saved configuration.
		.PARAMETER MigrateState [Switch]
		The parameter -MigrateState specifies to reconfigure a backend, and attempt to migrate any
		existing state.
		.PARAMETER FromModule [Switch]
		The parameter -FromModule specifies to copy the contents of the given module into the target
		directory before initialization.
		.PARAMETER Json [Switch]
		The parameter -Json produce output in a machine-readable JSON format, suitable for use in text
		editor integrations and other automated systems. Always disables color.
		.PARAMETER Lock [Bool]
		The parameter -Lock specifies whether or not the state file shall be locked during operation.
        Defaults to: $true
		.PARAMETER LockTimeout [Int32]
		The parameter -LockTimeout specifies the duration in seconds to retry a state lock. Only applies
		if -Lock is $true.
		Defaults to: 0
		.PARAMETER NoColor [Switch]
		The parameter -NoColor specifies that output won't contain any color.
		.PARAMETER PluginDir [String]
		The parameter -PluginDir specifies a directory containing plugin binaries. This overrides all
		default search paths for plugins, and prevents the automatic installation of plugins.
		Defaults to: $null
		.PARAMETER SkipModules [Switch]
		The parameter -SkipModules specifies to skip upgrading child module source files (only terraform
		and provider will be upgraded).
		.PARAMETER TestDirectory [String]
		The parameter -TestDirectory set the test directory for Terraform.
		Alias: TestDir
        .PARAMETER VarFile [String]
        The parameter -VarFile specifies to load variable values from the given file, in addition
        to the default files terraform.tfvars and *.auto.tfvars.
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
		.EXAMPLE
		Invoke-TerraformInit -WorkingDir "C:\Terraform\Project"
		Invoke-TerraformInit -WorkingDir "Project" -Upgrade
		Invoke-TerraformInit -MigrateState -NoColor
		Invoke-TerraformInit -WorkingDir "C:\Terraform\Project" -Reconfigure -Upgrade -Json
		Invoke-TerraformInit -WorkingDir "Project" -ArgumentList "-upgrade -lock-duration 10s"
		Invoke-TerraformInit -ArgumentList "-lock-duration 10s","-no-color" -Silent
	#>
	[CmdletBinding(SupportsShouldProcess=$true,DefaultParameterSetName='Init',HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Invoke-TfInit')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false,ParameterSetName='Custom')]
		[String[]] $ArgumentList,
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
		[Switch] $Upgrade,
		[Parameter(Mandatory=$false,ParameterSetName='InitReconfigure')]
		[Switch] $Reconfigure,
		[Parameter(Mandatory=$false,ParameterSetName='InitMigrateState')]
		[Switch] $MigrateState,
		[Parameter(Mandatory=$false,ParameterSetName='InitFromModule')]
		[String] $FromModule,
		[Parameter(Mandatory=$false,ParameterSetName='Init')]
		[Parameter(Mandatory=$false,ParameterSetName='InitFromModule')]
		[Parameter(Mandatory=$false,ParameterSetName='InitMigrateState')]
		[Parameter(Mandatory=$false,ParameterSetName='InitReconfigure')]
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
		[Switch] $Json,
		[Parameter(Mandatory=$false,ParameterSetName='Init')]
		[Parameter(Mandatory=$false,ParameterSetName='InitFromModule')]
		[Parameter(Mandatory=$false,ParameterSetName='InitMigrateState')]
		[Parameter(Mandatory=$false,ParameterSetName='InitReconfigure')]
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
		[Bool] $Lock = $true,
		[Parameter(Mandatory=$false,ParameterSetName='Init')]
		[Parameter(Mandatory=$false,ParameterSetName='InitFromModule')]
		[Parameter(Mandatory=$false,ParameterSetName='InitMigrateState')]
		[Parameter(Mandatory=$false,ParameterSetName='InitReconfigure')]
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
		[Int32] $LockTimeout = 0,
		[Parameter(Mandatory=$false,ParameterSetName='Init')]
		[Parameter(Mandatory=$false,ParameterSetName='InitFromModule')]
		[Parameter(Mandatory=$false,ParameterSetName='InitMigrateState')]
		[Parameter(Mandatory=$false,ParameterSetName='InitReconfigure')]
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
		[Switch] $NoColor,
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
		[String] $PluginDir,
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
		[String] $SkipModules,
		[Parameter(Mandatory=$false,ParameterSetName='Init')]
		[Parameter(Mandatory=$false,ParameterSetName='InitFromModule')]
		[Parameter(Mandatory=$false,ParameterSetName='InitMigrateState')]
		[Parameter(Mandatory=$false,ParameterSetName='InitReconfigure')]
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
		[Alias("TestDir")]
		[String] $TestDirectory,
		[Parameter(Mandatory=$false,ParameterSetName='Init')]
		[Parameter(Mandatory=$false,ParameterSetName='InitFromModule')]
		[Parameter(Mandatory=$false,ParameterSetName='InitMigrateState')]
		[Parameter(Mandatory=$false,ParameterSetName='InitReconfigure')]
		[Parameter(Mandatory=$false,ParameterSetName='InitUpgrade')]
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
		$InitArguments = @("init")
		switch ($PSCmdLet.ParameterSetName) {
			'Custom' {$InitArguments = $InitArguments + $ArgumentList}
			default {
				switch ($PSCmdLet.ParameterSetName) {
					'InitUpgrade' {
						$InitArguments = $InitArguments + ("-upgrade")
						if ($SkipModules.IsPresent) {$InitArguments = $InitArguments + ("-get=false")}
						if ($PluginDir) {$InitArguments = $InitArguments + ("-plugin-dir=$PluginDir")}
					}
					'InitReconfigure' {$InitArguments = $InitArguments + ("-reconfigure") }
					'InitMigrateState' {$InitArguments = $InitArguments + ("-migrate-state -force-copy")}
					'InitFromModule' {$InitArguments = $InitArguments + ("-from-Module=$FromModule")}
				}
				if ($Lock -eq $false) {$InitArguments = $InitArguments + ("-lock=false")}
				if (($LockTimeout -gt 0) -and ($Lock -eq $true)) {$InitArguments = $InitArguments + ("-lock-timeout=$LockTimeout" + "s")}
				if ($Json.IsPresent) {$InitArguments = $InitArguments + ("-json")}
				if ($NoColor.IsPresent) {$InitArguments = $InitArguments + ("-no-color")}
				if ($TestDirectory) {$InitArguments = $InitArguments + ("-test-directory=$TestDirectory")}
				if ($VarFile) {$InitArguments = $InitArguments + ("-var-file=$VarFile")}
				$InitArguments = $InitArguments + ("-input=false")
			}
		}
		# running/executing terraform command...
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			Write-Host -Object "-> Initializing project by running command `'terraform $([String]$InitArguments)`'...`n" -ForegroundColor DarkGray
		}
		Start-Sleep -Seconds 2
		Start-Process -FilePath "terraform.exe" -ArgumentList "$([String]$InitArguments)" -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait | Out-Null
		Start-Sleep -Seconds 2
	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}
