function Invoke-TerraformDestroy {
	<#
		.SYNOPSIS
		Invoke "terraform.exe plan -destroy" or "terraform apply -destroy" commands
		.DESCRIPTION
		The function destroys resources of a Terraform project folder using "terraform plan -destroy" command
		or "terraform apply -destroy" command. The command depends on ParameterSetName value.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER Plan [Switch]
		The parameter -Plan specifies to execute the function in plan mode (dry run) instead of the default
		apply mode.
		.PARAMETER AutoApprove [Switch]
		The parameter -AutoApprove specifies to skip interactive approval of plan before applying.
		.PARAMETER CompactWarnings [Switch]
		The parameter -CompactWarnings specifies to show warnings in a more compact form that includes only
		the summary messages.
		.PARAMETER DetailedExitCode[Switch]
		The parameter -DetailedExitCode specifies to execute terraform plan -destroy with detailed exit
		code for debugging purposes, for example.
		.PARAMETER Json [Switch]
		The parameter -Json produce output in a machine-readable JSON format, suitable for use in text editor
		integrations and other automated systems. Always disables color.
		.PARAMETER Lock [Bool]
		The parameter -Lock specifies whether or not the state file shall be locked during operation.
        Defaults to: $true
		.PARAMETER LockTimeout [Int32]
		The parameter -LockTimeout specifies the duration in seconds to retry a state lock. Only applies if
		$Lock is $true.
		Defaults to: 0
		.PARAMETER NoColor [Switch]
		The parameter -NoColor specifies that output won't contain any color.
		.PARAMETER NoRefresh [Switch]
		The parameter -NoRefresh specifies to skip checking for external changes to remote objects
        while creating the plan. This can potentially make planning faster, but at the expense of
		possibly planning against a stale record of the remote system state.
		.PARAMETER Parallelism [Int32]
		The parameter -Parallelism limits the number of parallel resource operations.
		Defaults to: 10
		.PARAMETER RefreshOnly [Switch]
		The parameter -RefreshOnly selects the "refresh only" planning mode, which checks whether remote objects
		till match the outcome of the most recent Terraform apply but does not propose any actions to undo any
		changes made outside of Terraform.
		.PARAMETER Targets [String[]]
		The parameter -Targets specifies to target given resources only instead of the whole infrastructure.
		The targets must be a list of strings ("azuread.resource.1","azuread.resource.2","azuread.resource.3").
        .PARAMETER VarFile [String]
        The parameter -VarFile specifies to load variable values from the given file, in addition
        to the default files terraform.tfvars and *.auto.tfvars.
		.PARAMETER CreatePlan [Switch]
		The parameter -CreatePlan specifies whether or not to create a plan file during plan.
		.PARAMETER UsePlan [Switch]
		The parameter -CreatePlan specifies whether or not to use a plan file during apply.
		.PARAMETER PlanFile [String]
        The parameter -PlanFile specifies the name of the plan.
		It only applies if $CreatePlan is present (during plan) or if $UsePlan is present (during apply).
        Defaults to: $ModuleTerraformPlanFile
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
		.EXAMPLE
		Invoke-TerraformDestroy -WorkingDir "C:\Terraform\Project"
		Invoke-TerraformDestroy -WorkingDir "Project" -Plan -Out -Lock $false -RefreshOnly -Json
		Invoke-TerraformDestroy -AutoApprove -Silent
	#>
	[CmdletBinding(SupportsShouldProcess=$true,DefaultParameterSetName='Apply',HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Invoke-TfDestroy')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Switch] $Plan,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[bool] $Lock = $true,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Int32] $LockTimeout = 0,
		[Parameter(Mandatory=$false, ParameterSetName='Apply')]
		[Switch] $AutoApprove,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Switch] $CompactWarnings,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Switch] $DetailedExitCode,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Switch] $Json,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Switch] $NoColor,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Switch] $NoRefresh,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Int32] $Parallelism = 10,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Switch] $RefreshOnly,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[String] $VarFile,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[String[]] $Targets,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Switch] $UsePlan,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Switch] $CreatePlan,
		[Parameter(Mandatory=$false,ParameterSetName='Apply')]
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[String] $PlanFile =  $ModuleTerraformPlanFile,
		[Parameter(Mandatory=$false)]
		[Switch] $Silent	
	)
	begin {
		[Array]$Preferences = $ErrorActionPreference,$WarningPreference,$InformationPreference
		$ErrorActionPreference = 'SilentlyContinue'
		# process some validation checks before processing any command...
		if (-not(Test-Path -Path $WorkingDir)) {Write-Host -Object "The given working directory `'$WorkingDir`' does not exist... Exit..."; exit}
		elseif (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath "*.tf"))) {Write-Host -Object "The given working directory `'$WorkingDir`' does not contain Terraform files... Exit..."; exit}
		elseif (($PSCmdlet.ParameterSetName -eq 'Apply') -and ($UsePlan.IsPresent) -and (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $PlanFile)))) {Write-Host -Object "The given out-file `'$PlanFile`' does not exist... Exit..."; exit}
		elseif (($VarFile) -and (-not($VarFile.EndsWith(".tfvars")))) {Write-Host -Object "The given var-file `'$VarFile`' has an invalid name... Exit..."; exit}
		elseif (($VarFile) -and (-not (Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $VarFile)))) {Write-Host -Object "The given var-file `'$VarFile`'does not exist... Exit..."; exit}
		else {}
	}
	process {
		# built list of arguments depending on selected task...
		if ($PSCmdlet.ParameterSetName -eq 'Apply') {$DestroyArguments = @("apply","-destroy")} else {$DestroyArguments = @("plan","-destroy")}
		if (($PSCmdlet.ParameterSetName -eq 'Apply') -and ($AutoApprove.IsPresent)) {$DestroyArguments = $DestroyArguments + ("-auto-approve")}
		if ($Lock -eq $false) {$DestroyArguments = $DestroyArguments + ("-lock=false")}
		if (($LockTimeout -gt 0) -and ($Lock -eq $true)) {$DestroyArguments = $DestroyArguments + ("-lock-timeout=$LockTimeout" + "s")}
		if ($RefreshOnly.IsPresent) {$DestroyArguments = $DestroyArguments + ("-refresh-only")}
		if ($VarFile) {$DestroyArguments = $DestroyArguments + ("-var-file=$VarFile")}
		if ($Targets.Count -gt 0) {foreach ($Target in $Targets) {$DestroyArguments = $DestroyArguments + ("-target=$target")}}
		if (($PSCmdlet.ParameterSetName -eq 'Plan') -and ($NoRefresh.IsPresent)) {$DestroyArguments = $DestroyArguments + ("-refresh=false")}
		if ($Json.IsPresent) {$DestroyArguments = $DestroyArguments + ("-json")}
		if ($NoColor.IsPresent) {$DestroyArguments = $DestroyArguments + ("-no-color")}
		if ($CompactWarnings.IsPresent) {$DestroyArguments = $DestroyArguments + ("-compact-warnings")}
		if (($PSCmdlet.ParameterSetName -eq 'Plan') -and ($DetailedExitCode.IsPresent)) {$DestroyArguments = $DestroyArguments + ("-detailed-exitcode")}
		if (($Parallelism -gt 0) -and ($Parallelism -ne 10)) {$DestroyArguments = $DestroyArguments + ("-parallelism=$Parallelism")}
		if (($PSCmdlet.ParameterSetName -eq 'Plan') -and ($CreatePlan.IsPresent)) {$DestroyArguments = $DestroyArguments + "-out=$PlanFile"}
		$DestroyArguments = $DestroyArguments + ("-input=false")
		if (($PSCmdlet.ParameterSetName -eq 'Apply') -and ($UsePlan.IsPresent)) {$DestroyArguments = $DestroyArguments + "$PlanFile"}
		# running/executing terraform command...
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			switch ($PSCmdlet.ParameterSetName) {
				'Plan'  {Write-Host -Object "-> Planning infrastructure destruction by running command `'terraform $([String]$DestroyArguments)`'...`n" -ForegroundColor DarkGray}
				'Apply' {Write-Host -Object "-> Applying infrastructure destruction by running command `'terraform $([String]$DestroyArguments)`'...`n" -ForegroundColor DarkGray}
			}
		}
		Start-Process -FilePath "terraform.exe" -ArgumentList $([String]$DestroyArguments) -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait | Out-Null
	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}