function Invoke-TerraformPlan {
	<#
		.SYNOPSIS
		Invoke "terraform.exe plan" command
		.DESCRIPTION
		The function plans changes of a Terraform project folder using "terraform plan" command and options. In 
		addition, using -Out and -CreateGraph parameter, the function creates a tfgraph file for VS Code Terraform
		Graph extention.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the command
		in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER ArgumentList [String[]]
		The parameter -ArgumentList specifies to execute terraform plan with a custom list of arguments instead 
		of using the guided method. Only the arguments are needed (without "plan"). The arguments can be provided
		as a single string ("Arg1 Arg2 Arg3") or as list of strings ("Arg1","Arg2","Arg3").
		.PARAMETER CompactWarnings [Switch]
		The parameter -CompactWarnings specifies to show warnings in a more compact form that includes only
		the summary messages.
		.PARAMETER DetailedExitCode[Switch]
		The optional parameter $DetailedExitCode specifies to return detailed exit codes when the command exits.
		This will change the meaning of exit codes to:
		0 - Succeeded, diff is empty (no changes)
		1 - Errored
		2 - Succeeded, there is a diff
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
		The parameter -CreatePlan specifies whether or not to create a plan file.
		.PARAMETER PlanFile [String]
        The parameter -PlanFile specifies the name of the file to write the output to. The parameter only applies
		if -CreatePlan is present.
        Defaults to: $ModuleTerraformPlanFile
        .PARAMETER CreateGraph [Switch]
        The parameter -CreateGraph specifies to create the plan as additional .tfgraph file for the Visual Studio
		Code Terraform Graph extension (https://marketplace.visualstudio.com/items?itemName=saramorillon.terraform-graph).
		.PARAMETER GraphFile [String]
        The parameter -GraphFile specifies the name of the file to write the output to. The parameter only applies
		if -CreateGraph and -CreatePlan are present.
        Defaults to: $ModuleTerraformGraphFile
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
		.OUTPUTS
		System.IO.FileInfo
	#>
	[CmdletBinding(SupportsShouldProcess=$true,DefaultParameterSetName='Plan',HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Invoke-TfPlan')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false,ParameterSetName='Custom')]
		[String[]] $ArgumentList,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Switch] $CompactWarnings,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Switch] $DetailedExitCode,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Switch] $Json,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Bool] $Lock = $true,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Int32] $LockTimeout = 0,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Switch] $NoColor,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Switch] $NoRefresh,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Int32] $Parallelism = 10,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Switch] $RefreshOnly,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[String] $VarFile,
		[Parameter(Mandatory=$false,ParameterSetName='Plan')]
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[String[]] $Targets,
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Switch] $CreatePlan,
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[String] $PlanFile = $ModuleTerraformPlanFile,
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[Switch] $CreateGraph,
		[Parameter(Mandatory=$false,ParameterSetName='PlanOut')]
		[String] $GraphFile = $ModuleTerraformGraphFile,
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
		$PlanArguments = @("plan")
		switch ($PSCmdLet.ParameterSetName) {
			'Custom' {$PlanArguments = $PlanArguments + $ArgumentList}
			default {
				switch ($PSCmdLet.ParameterSetName) {
					'PlanOut' {
						$PlanArguments = $PlanArguments + ("-out=$PlanFile")
						if ($CreateGraph.IsPresent) {$ConvertArguments = @("show","-json",$PlanFile)}
					}
				}
				if ($Lock -eq $false) {$PlanArguments = $PlanArguments + ("-lock=false")}
				if (($LockTimeout -gt 0) -and ($Lock -eq $true)) {$PlanArguments = $PlanArguments + ("-lock-timeout=$LockTimeout" + "s")}
				if (($Parallelism -gt 0) -and ($Parallelism -ne 10)) {$PlanArguments = $PlanArguments + ("-parallelism=$Parallelism")}
				if ($CompactWarnings.IsPresent) {$PlanArguments = $PlanArguments + ("-compact-warnings")}
				if ($DetailedExitCode.IsPresent) {$PlanArguments = $PlanArguments + ("-detailed-exitcode")}
				if ($Json.IsPresent) {$PlanArguments = $PlanArguments + ("-json")}
				if ($NoColor.IsPresent) {$PlanArguments = $PlanArguments + ("-no-color")}
				if ($NoRefresh.IsPresent) {$PlanArguments = $PlanArguments + ("-refresh=false")}
				if ($RefreshOnly.IsPresent) {$PlanArguments = $PlanArguments + ("-refresh-only")}
				if ($VarFile) {$PlanArguments = $PlanArguments + ("-var-file=$VarFile")}
				if ($Targets.Count -gt 0) {foreach ($Target in $Targets) {$PlanArguments = $PlanArguments + ("-target=$target")}}
				$PlanArguments = $PlanArguments + ("-input=false")
			}
		}
		# running/executing terraform command...
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			Write-Host -Object "-> Planning infrastructure by running command `'terraform $([String]$PlanArguments)`'...`n" -ForegroundColor DarkGray
		}
		Start-Sleep -Seconds 2
		Start-Process -FilePath "terraform.exe" -ArgumentList $([String]$PlanArguments) -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait | Out-Null
		Start-Sleep -Seconds 2
		# creating plan file visualization file if selected...
		if ($CreateGraph.IsPresent -and $CreatePlan.IsPresent) {
			if (-not($Silent.IsPresent)) {
				Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
				Write-Host -Object "-> Converting plan file to Terraform-Graph file by running command `'terraform $ConvertArguments`'...`n" -ForegroundColor DarkGray
			}
			Start-Sleep -Seconds 2
			Start-Process -FilePath "terraform.exe" -ArgumentList $([String]$ConvertArguments) -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait -RedirectStandardOutput $(Join-Path -Path $WorkingDir -ChildPath $GraphFile) | Out-Null
			Start-Sleep -Seconds 2
		}
	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}