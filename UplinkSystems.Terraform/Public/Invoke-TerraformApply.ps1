function Invoke-TerraformApply {
	<#
		.SYNOPSIS
		Invoke "terraform apply" command
		.DESCRIPTION
		The function applys changes in a Terraform project folder using "terraform apply" command and options.
		The '-invoke` argument is currently not supported as an optional parameter. Use a custom argument list
		if needed. The replace option, the refresh-only mode and the destroy mode are currently not supported.
		For refresh-only mode use Invoke-TerraformPlan instead. For destroy mode use Invoke-TerraformDestroy
		instead.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the command
		in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER ArgumentList [String[]]
		The parameter -ArgumentList specifies to execute terraform apply with a custom list of arguments instead 
		of using the guided method. Only the arguments are needed (without "apply"). The arguments can be provided
		as a single string ("Arg1 Arg2 Arg3") or as list of strings ("Arg1","Arg2","Arg3").
		.PARAMETER AutoApprove [Switch]
		The parameter -AutoApprove specifies to skip interactive approval of plan before applying.
		.PARAMETER BackupDirectory [System.IO.FileInfo]
		The optional parameter -BackupDirectory specifies the path to backup the existing state file before
        modifying. If not set, backup is disabled.
		Alias: BackupDir
		.PARAMETER CompactWarnings [Switch]
		The parameter -CompactWarnings specifies to show warnings in a more compact form that includes only
		the summary messages.
		.PARAMETER Json [Switch]
		The parameter -Json produce output in a machine-readable JSON format, suitable for use in text editor
		integrations and other automated systems. Always disables color.
		.PARAMETER Lock [Bool]
		The parameter -Lock specifies whether or not the state file shall be locked during operation.
        Defaults to: $true
		.PARAMETER LockTimeout [Int32]
		The parameter -LockTimeout specifies the duration in seconds to retry a state lock. Only applies if
		-Lock is $true.
		Defaults to: 0
		.PARAMETER NoColor [Switch]
		The parameter -NoColor specifies that output won't contain any color.
		.PARAMETER Parallelism [Int32]
		The parameter -Parallelism limits the number of parallel resource operations.
		Defaults to: 10
		.PARAMETER Targets [String[]]
		The parameter -Targets specifies to target given resources only instead of the whole infrastructure.
		The targets must be a list of strings ("azuread.resource.1","azuread.resource.2","azuread.resource.3").
        .PARAMETER VarFile [String]
        The parameter -VarFile specifies to load variable values from the given file, in addition
        to the default files terraform.tfvars and *.auto.tfvars.
		.PARAMETER UsePlan [Switch]
		The parameter -UsePlan specifies whether or not to apply with or without a plan file.
		.PARAMETER PlanFile [String]
        The parameter -PlanFile specifies the name of the file to read the plan from. The parameter only
		applies if -UsePlan is present.
        Defaults to: $ModuleTerraformPlanFile
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
		.OUTPUTS
		The function does not produce any output.
	#>
	[CmdletBinding(SupportsShouldProcess=$true,DefaultParameterSetName='Apply',HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Invoke-TfApply')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false,ParameterSetName='Custom')]
		[String[]] $ArgumentList,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Switch] $AutoApprove,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Alias("BackupDir")]
		[System.IO.FileInfo] $BackupDirectory,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Switch] $CompactWarnings,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Switch] $Json,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Bool] $Lock = $true,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Int32] $LockTimeout = 0,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Switch] $NoColor,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Int32] $Parallelism = 10,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[String[]] $Targets,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[String] $VarFile,
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[Switch] $UsePlan,
		[Parameter(Mandatory=$false,ParameterSetName='ApplyOut')]
		[String] $PlanFile = $ModuleTerraformPlanFile,
		[Parameter(Mandatory=$false)]
		[Switch] $Silent
	)
	begin {
		[Array]$Preferences = $ErrorActionPreference,$WarningPreference,$InformationPreference
		$ErrorActionPreference = 'SilentlyContinue'
		# process some validation checks before processing any command...
		if (-not(Test-Path -Path $WorkingDir)) {Write-Host -Object "The given working directory `'$WorkingDir`' does not exist... Exit..."; exit}
		elseif (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath "*.tf"))) {Write-Host -Object "The given working directory `'$WorkingDir`' does not contain Terraform files... Exit..."; exit}
		elseif (($PSCmdlet.ParameterSetName -eq 'ApplyOut') -and (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $PlanFile)))) {Write-Host -Object "The given out-file `'$PlanFile`' does not exist... Exit..."; exit}
		elseif (($PSCmdlet.ParameterSetName -ne 'Custom') -and ($BackupDirectory) -and (-not (Test-Path -Path $BackupDirectory))) {Write-Host -Object "The given backup directory `'$BackupDirectory`' does not exist... Exit..."; exit}
		elseif (($PSCmdlet.ParameterSetName -ne 'Custom') -and ($VarFile) -and (-not($VarFile.EndsWith(".tfvars")))) {Write-Host -Object "The given var-file `'$VarFile`' has an invalid name... Exit..."; exit}
		elseif (($PSCmdlet.ParameterSetName -ne 'Custom') -and ($VarFile) -and (-not (Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $VarFile)))) {Write-Host -Object "The given var-file `'$VarFile`'does not exist... Exit..."; exit}
		else {}
	}
	process {
		# built list of arguments depending on selected task...
		$ApplyArguments = @("apply")
		switch ($PSCmdLet.ParameterSetName) {
			'Custom' {$ApplyArguments = $ApplyArguments + $ArgumentList}
			default {
				if ($AutoApprove.IsPresent -and (-not($UsePlan.IsPresent))) {$ApplyArguments = $ApplyArguments + ("-auto-approve")}
				if ($BackupDirectory) {$ApplyArguments = $ApplyArguments + ("-backup=$BackupDirectory")} else {$ApplyArguments = $ApplyArguments + ("-backup=-")}
				if ($Lock -eq $false) {$ApplyArguments = $ApplyArguments + ("-lock=false")}
				if (($LockTimeout -gt 0) -and ($Lock -eq $true)) {$ApplyArguments = $ApplyArguments + ("-lock-timeout=$LockTimeout" + "s")}
				if ($CompactWarnings.IsPresent) {$ApplyArguments = $ApplyArguments + ("-compact-warnings")}
				if (($Parallelism -gt 0) -and ($Parallelism -ne 10)) {$ApplyArguments = $ApplyArguments + ("-parallelism=$Parallelism")}
				if ($Json.IsPresent) {$ApplyArguments = $ApplyArguments + ("-json")}
				if ($NoColor.IsPresent) {$ApplyArguments = $ApplyArguments + ("-no-color")}
				if ($Targets.Count -gt 0) {foreach ($Target in $Targets) {$ApplyArguments = $ApplyArguments + ("-target=$Target")}}
				if ($VarFile) {$ApplyArguments = $ApplyArguments + ("-var-file=$VarFile")}
				$ApplyArguments = $ApplyArguments + ("-input=false")
				switch ($PSCmdLet.ParameterSetName) {
					'ApplyOut' {$ApplyArguments = $ApplyArguments + ("$PlanFile")}
				}
			}
		}
		# running/executing terraform command...
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			Write-Host -Object "-> Applying infrastructure by running command `'terraform $([String]$ApplyArguments)`'...`n" -ForegroundColor DarkGray
		}
		Start-Sleep -Seconds 2
		Start-Process -FilePath "terraform.exe" -ArgumentList $([String]$ApplyArguments) -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait | Out-Null
		Start-Sleep -Seconds 2
	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}