function Invoke-TerraformCustom {
	<#
		.SYNOPSIS
		Invoke any "terraform.exe" command/options combination specified in an argument list
		.DESCRIPTION
		The function runs any "terraform.exe" command. To specify which command/options shall run the function
		either provide the parameter $ArgumentList or enter the command/options while executing the function.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER ArgumentList [String[]]
		The parameter -ArgumentList specifies to execute terraform apply with a custom list of arguments instead 
		of using the guided method. Only the arguments are needed (without "apply"). The arguments can be provided
		as a single string ("Arg1 Arg2 Arg3") or as list of strings ("Arg1","Arg2","Arg3").
	#>
	[CmdletBinding(SupportsShouldProcess=$true,HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Invoke-TfCustom')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false)]
		[String[]] $ArgumentList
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
		if ($ArgumentList.Count -eq 0) {
			Write-Host -Object "`nNo value for the script parameter 'ArgumentList' found." -ForegroundColor DarkGray
			Write-Host -Object "Please provide the arguments to execute with Terraform" -ForegroundColor DarkGray
			Write-Host -Object "(command/options only, without Terraform executable itself)." -ForegroundColor DarkGray
			Write-Host -Object "See examples:" -ForegroundColor DarkGray
			Write-Host -Object "force-unlock <Lock-ID>  -> remove lock from state file" -ForegroundColor DarkGray
			Write-Host -Object "import <Resource-ID>    -> import resource to state" -ForegroundColor DarkGray
			Write-Host -Object "init -upgrade           -> init project and upgrade plugins/provider/terraform.exe" -ForegroundColor DarkGray
			Write-Host -Object "state list              -> list all resources in state" -ForegroundColor DarkGray
			Write-Host -Object "validate                -> validate code" -ForegroundColor DarkGray
			Write-Host -Object "Enter command/options to execute with Terraform: " -NoNewline
			$ArgumentList = Read-Host
		}
		Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
		Write-Host -Object "-> Running custom command `'terrafrom "$([String]$InitArguments)"`'...`n" -ForegroundColor DarkGray
		Start-Process -FilePath "terraform.exe" -WorkingDirectory $WorkingDir -ArgumentList "$([String]$InitArguments)" -NoNewWindow -PassThru -Wait | Out-Null
	}
	end {
		$ErrorActionPreference = $Preferences[0]
	}
}