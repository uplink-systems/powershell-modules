function Invoke-TerraformState {
	<#
		.SYNOPSIS
		Invoke "terraform.exe state" commands
		.DESCRIPTION
		The function manages Terraform states using "terraform state" commands and options. The
		function does not yet support -var and -var-file parameter of terraform executable.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER ArgumentList [String[]]
		The parameter -ArgumentList specifies to execute terraform state with a custom list of arguments
		instead of using the guided method. Only the arguments are needed (without "state"). The arguments can
		be provided as a single string ("Arg1 Arg2 Arg3") or as list of strings ("Arg1","Arg2","Arg3").
		.PARAMETER Backup [Switch]
		The parameter -Backup specifies "terraform state pull" command shall be executed. This command creates
		a backup file of the current state.
		.PARAMETER Move [Switch]
		The parameter -Move specifies "terraform state mv" command shall be executed.
		.PARAMETER Remove [Switch]
		The parameter -Remove specifies "terraform state rm" command shall be executed.
		.PARAMETER ReplaceProvider [Switch]
		The parameter -ReplaceProvider specifies "terraform state replace-provider" command shall be executed.
		.PARAMETER Restore [Switch]
		The parameter -Restore specifies "terraform state push" command shall be executed. This command restores
		the state from a backup file.
		.PARAMETER Show [Switch]
		The parameter -Show specifies "terraform state show" command shall be executed.
		.PARAMETER AutoApprove [Switch]
		The parameter -AutoApprove specifies "terraform state replace-provider" to skip interactive approval of
		replacement before applying.
        .PARAMETER BackupFile [String]
        The parameter -BackupFile specifies the name of the backup file to pull the current state file to. Can be
		a file name only (saves to -WorkingDir) or a full path and file name.
        Defaults to: (Join-Path -Path $WorkingDir -ChildPath "Backup-$(Get-Date -Format "yyyyMMdd-HHmm").tfstate")
        .PARAMETER ReplaceProviderCurrentFqdn [String]
        The parameter -ReplaceProviderCurrentFqdn specifies the FQDN of the current provider's provider URL.
        .PARAMETER ReplaceProviderNewFqdn [String]
        The parameter -ReplaceProviderNewFqdn specifies the FQDN of the new provider's provider URL.
        .PARAMETER RestoreFile [String]
        The parameter -RestoreFile specifies the name of the restore file to push the current state file from. Can
		be a file name only (loads from -WorkingDir) or a full path and file name.
        Defaults to: (Get-ChildItem -Path (Join-Path -Path $WorkingDir -ChildPath Backup*.tfstate) | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
		.PARAMETER Lock [Bool]
		The parameter -Lock specifies whether or not the state file shall be locked during operation.
        Defaults to: $true
		.PARAMETER LockTimeout [Int32]
		The parameter -LockTimeout specifies the duration in seconds to retry a state lock. Only applies if
		$Lock is $true.
		Defaults to: 0
		.PARAMETER Resource [String]
		The parameter -Resource specifies the name of the resource to be processed.
		.PARAMETER ResourceTarget [String]
		The parameter -ResourceTarget specifies to which new resource shall be moved.
		.PARAMETER Id [String]
		The parameter -Id specifies to filter the results to include only instances whose resource types have
		an attribute named "id" whose value equals the given id string.
		Only applies if -Resource is $null.
        .PARAMETER VarFile [String]
        The parameter -VarFile specifies to load variable values from the given file, in addition
        to the default files terraform.tfvars and *.auto.tfvars.
		.PARAMETER DryRun [Switch]
		The parameter -DryRun specifies "terraform state mv" or "terraform state rm" commands to print out what 
		would've been moved/removed but doesn't actually change anything.
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies "terraform state push" commands shall be executed in silent mode (executing 
		without warning and confirmation to overwrite current state).
		.NOTES
		Resource labels must be specified according to HashiCorps guide for PowerShell. This especially affects
		resource labels create with "count" and "for_each" loops.
		Format "count" resource:     'packet_device.worker[0]'
		Format "for_each" resource:  'packet_device.worker[\"example\"]'
		.EXAMPLE
		Invoke-TerraformState -WorkingDir "C:\Terraform\Project"
		Invoke-TerraformState ".\Project" -Show -Resource 'packet_device.worker'
		Invoke-TerraformState -Show -Resource 'packet_device.worker[\"example\"]'
		Invoke-TerraformState -WorkingDir ".\Project" -Move -Resource 'packet_device.worker' -ResourceTarget 'packet_device.server'
		Invoke-TerraformState "C:\Terraform\Project" -Remove -Resource 'packet_device.worker' -DryRun
		Invoke-TerraformState ".\Project" -Backup -BackupFile "C:\Backup\TFState.tfstate"
		Invoke-TerraformState -WorkingDir ".\Project" -Restore -Silent
	#>
	[CmdletBinding(DefaultParameterSetName='List',HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Invoke-TfState')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false,ParameterSetName='Custom')]
		[String[]] $ArgumentList,
		[Parameter(Mandatory=$false,ParameterSetName='Backup')]
		[Switch] $Backup,
		[Parameter(Mandatory=$false,ParameterSetName='Move')]
		[Switch] $Move,
		[Parameter(Mandatory=$false,ParameterSetName='Remove')]
		[Switch] $Remove,
		[Parameter(Mandatory=$false,ParameterSetName='ReplaceProvider')]
		[Switch] $ReplaceProvider,
		[Parameter(Mandatory=$false,ParameterSetName='Restore')]
		[Switch] $Restore,
		[Parameter(Mandatory=$false,ParameterSetName='Show')]
		[Switch] $Show,
		[Parameter(Mandatory=$false,ParameterSetName='ReplaceProvider')]
		[Switch] $AutoApprove,
		[Parameter(Mandatory=$false,ParameterSetName='Backup')]
		[String] $BackupFile = (Join-Path -Path $WorkingDir -ChildPath "Backup-$(Get-Date -Format 'yyyyMMdd-HHmm').tfstate"),
		[Parameter(Mandatory=$false,ParameterSetName='Restore')]
		[String] $RestoreFile = (Get-ChildItem -Path (Join-Path -Path $WorkingDir -ChildPath Backup*.tfstate) | Sort-Object LastWriteTime -Descending | Select-Object -First 1),
		[Parameter(Mandatory=$false,ParameterSetName='Move')]
		[Parameter(Mandatory=$false,ParameterSetName='Restore')]
		[Parameter(Mandatory=$false,ParameterSetName='ReplaceProvider')]
		[Bool] $Lock = $true,
		[Parameter(Mandatory=$false,ParameterSetName='Move')]
		[Parameter(Mandatory=$false,ParameterSetName='Remove')]
		[Parameter(Mandatory=$false,ParameterSetName='ReplaceProvider')]
		[Int32] $LockTimeout = 0,
		[Parameter(Mandatory=$false,ParameterSetName='List')]
		[Parameter(Mandatory=$true,ParameterSetName='Move')]
		[Parameter(Mandatory=$true,ParameterSetName='Remove')]
		[Parameter(Mandatory=$true,ParameterSetName='Show')]
		[String] $Resource,
		[Parameter(Mandatory=$true,ParameterSetName='Move')]
		[String] $ResourceTarget,
		[Parameter(Mandatory=$false,ParameterSetName='ReplaceProvider')]
		[String] $ReplaceProviderCurrentFqdn,
		[Parameter(Mandatory=$false,ParameterSetName='ReplaceProvider')]
		[String] $ReplaceProviderNewFqdn,
		[Parameter(Mandatory=$false,ParameterSetName='Backup')]
		[Parameter(Mandatory=$false,ParameterSetName='Move')]
		[Parameter(Mandatory=$false,ParameterSetName='Remove')]
		[Parameter(Mandatory=$false,ParameterSetName='ReplaceProvider')]
		[Parameter(Mandatory=$false,ParameterSetName='Restore')]
		[String] $VarFile,
		[Parameter(Mandatory=$false,ParameterSetName='List')]
		[Switch] $Id,
		[Parameter(Mandatory=$false,ParameterSetName='Move')]
		[Parameter(Mandatory=$false,ParameterSetName='Remove')]
		[Switch] $DryRun,
		[Parameter(Mandatory=$true,ParameterSetName='Restore')]
		[String] $Force,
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
		elseif (($PSCmdlet.ParameterSetName -eq 'Restore') -and (-not (Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $RestoreFile)))) {Write-Host -Object "The given restore-file `'$RestoreFile`'does not exist... Exit..."; exit}
		else {}
	}
	process {
		# built list of arguments depending on selected task...
		$StateArguments = @("state")
		switch ($PSCmdLet.ParameterSetName) {
			'Custom'  {$StateArguments = $StateArguments + $ArgumentList}
			'Backup'  {
				$StateArguments = $StateArguments + "pull"
				if ($VarFile) {$StateArguments = $StateArguments + ("-var-file=$VarFile")}
			}
			'List'    {
				$StateArguments = $StateArguments + "list"
				if ($Resource) {$StateArguments = $StateArguments + $Resource}
				if ($Id -and (-not($Resource))) {$StateArguments = $StateArguments + $Id}
			}
			'Move'    {
				$StateArguments = $StateArguments + "mv" + $Resource + $ResourceTarget
				if ($Lock -eq $false) {$StateArguments = $StateArguments + ("-lock=false")}
				if (($LockTimeout -gt 0) -and ($Lock -eq $true)) {$StateArguments = $StateArguments + ("-lock-timeout=$LockTimeout" + "s")}
				if ($DryRun.IsPresent) {$StateArguments = $StateArguments + "-dry-run"}
				if ($VarFile) {$StateArguments = $StateArguments + ("-var-file=$VarFile")}
			}
			'Remove'  {
				$StateArguments = $StateArguments + "rm" + $RestoreFile
				if ($Lock -eq $false) {$StateArguments = $StateArguments + ("-lock=false")}
				if (($LockTimeout -gt 0) -and ($Lock -eq $true)) {$StateArguments = $StateArguments + ("-lock-timeout=$LockTimeout" + "s")}
				if ($DryRun.IsPresent) {$StateArguments = $StateArguments + "-dry-run"}
				if ($VarFile) {$StateArguments = $StateArguments + ("-var-file=$VarFile")}
			}
			'ReplaceProvider' {
				$StateArguments = $StateArguments + "replace-provider"
				if ($AutoApprove.IsPresent) {$StateArguments = $StateArguments + ("-auto-approve")}
				if ($Lock -eq $false) {$StateArguments = $StateArguments + ("-lock=false")}
				if (($LockTimeout -gt 0) -and ($Lock -eq $true)) {$StateArguments = $StateArguments + ("-lock-timeout=$LockTimeout" + "s")}
				if ($VarFile) {$StateArguments = $StateArguments + ("-var-file=$VarFile")}
				$StateArguments = $StateArguments + $ReplaceProviderCurrenFqdn + $ReplaceProviderNewFqdn
			}
			'Restore' {
				$StateArguments = $StateArguments + "push" + $RestoreFile
				if ($Force.IsPresent) {$StateArguments = $StateArguments + "-force"}
				if ($VarFile) {$StateArguments = $StateArguments + ("-var-file=$VarFile")}
			}
			'Show' 	  {
				$StateArguments = $StateArguments + "show" + $Resource
			}
		}
		# built $CommandMessage...
		switch ($PSCmdLet.ParameterSetName) {
			'Custom'  {$CommandMessage = "-> Running custom command `'terraform $([String]$StateArguments)`'...`n"}
			'Backup'  {$CommandMessage = "-> Backing up state to file $BackupFile running command `'terraform $([String]$StateArguments)`'...`n"}
			'List'    {$CommandMessage = "-> Listing resources running command `'terraform $([String]$StateArguments)`'...`n"}
			'Move'    {$CommandMessage = "-> Moving resource(s) running command `'terraform $([String]$StateArguments)`'...`n"}
			'Remove'  {$CommandMessage = "-> Removing resource(s) running command `'terraform $([String]$StateArguments)`'...`n"}
			'Restore' {$CommandMessage = "-> Restoring state from $RestoreFile running command `'terraform $([String]$StateArguments)`'...`n"}
			'Show' 	  {$CommandMessage = "-> Showing resource running command `'terraform $([String]$StateArguments)`'...`n"}
		}
		# running/executing terraform command...
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			Write-Host -Object $CommandMessage -ForegroundColor DarkGray
			if ($PSCmdlet.ParameterSetName -eq 'Restore') {
				Write-Host -Object "`nCAUTION!" -ForegroundColor Red
				Write-Host -Object "The Terraform state file will be overwritten with content from $RestoreFile." -ForegroundColor Red
				Write-Host -Object "This action is irreversible and cannot be undone. Do you want to proceed anyway?" -ForegroundColor Red
				do {Write-Host -Object "[Y] Yes, continue operation  [N] No, stop operation: " -ForegroundColor Red -NoNewline;$ConfirmStatePush = Read-Host} until ($ConfirmStatePush -eq "Y" -or $ConfirmStatePush -eq "N")
				if (-not($Confirm -eq "Y")) {return}
			}
		}
		Start-Sleep -Seconds 2
		if ($PSCmdlet.ParameterSetName -eq 'Backup') {Start-Process -FilePath "terraform.exe" -ArgumentList $([String]$StateArguments) -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait -RedirectStandardOutput $BackupFile | Out-Null}
		else {Start-Process -FilePath "terraform.exe" -ArgumentList $([String]$StateArguments) -WorkingDirectory $WorkingDir -NoNewWindow -PassThru -Wait | Out-Null}
		Start-Sleep -Seconds 2

	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}