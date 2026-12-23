function New-TerraformPlanHtmlReport {
	<#
		.SYNOPSIS
		Create a html report for Terraform plan file or json plan file.
		.DESCRIPTION
		The function creates a user-frienly html report of planned infrastructure changes by either converting
		a Terraform plan file or a json file. This function uses external module 'TfPlanVisualizer' to create
		the output file. If the required module is missing the function installs the module silently in current
		user's context.
		.PARAMETER WorkingDir [System.IO.FileInfo]
		The parameter -WorkingDir represents the project directory (project's root module) to execute the
		command in. Either a full path must be provided or a subfolder as relative path to $PSScriptRoot.
		Defaults to: (Get-Location).Path
		.PARAMETER PlanFile [String]
		The parameter -PlanFile specifies the plan filename to use for conversion.
		.PARAMETER JsonFile [String]
		The parameter -JsonFile specifies the json filename to use for conversion.
		.PARAMETER NoOpen [Switch]
		The parameter -NoOpen prevents to open the HTML report to open automatically after creation.
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output. This only 
		affects the output of this function, not the output of TfPlanVisualizer's functions.
		.EXAMPLE
		New-TerraformPlanHtmlReport -PlanFile 'tfplan.plan'
		New-TfPlanHtmlReport -NoOpen -JsonFile 'tfplan.json'
		
	#>
	[CmdletBinding(SupportsShouldProcess=$true,DefaultParameterSetName='PlanToHtml',HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('New-TflanHtmlReport')]
	param(
		[Parameter(Mandatory=$false)]
		[System.IO.FileInfo] $WorkingDir = (Get-Location).Path,
		[Parameter(Mandatory=$false,ParameterSetName='PlanToHtml')]
		[String] $PlanFile,
		[Parameter(Mandatory=$false,ParameterSetName='JsonToHtml')]
		[String] $JsonFile,
		[Parameter(Mandatory=$false)]
		[Switch] $NoOpen,
		[Parameter(Mandatory=$false)]
		[Switch] $Silent
	)
	begin {
		[Array]$Preferences = $ErrorActionPreference,$WarningPreference,$InformationPreference
		$ErrorActionPreference = 'SilentlyContinue'
		# process some validation checks before processing any command...
		if (-not(Test-Path -Path $WorkingDir)) {Write-Host -Object "The given working directory `'$WorkingDir`' does not exist... Exit..."; exit}
		elseif (($PSCmdlet.ParameterSetName -eq 'PlanToHtml') -and (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $PlanFile)))) {Write-Host -Object "The given plan file `'$PlanFile`' does not exist... Exit..."; exit}
		elseif (($PSCmdlet.ParameterSetName -eq 'JsonToHtml') -and (-not(Test-Path -Path (Join-Path -Path $WorkingDir -ChildPath $JsonFile)))) {Write-Host -Object "The given json plan file `'$JsonFile`' does not exist... Exit..."; exit}
		else {}
		# download required external TfPlanVisualizer module if needed and import...
		if (-not(Get-Module -Name "TfPlanVisualizer" -ListAvailable)) {Install-Module -Name "TfPlanVisualizer" -Scope CurrentUser -AllowClobber -AcceptLicense -Force}
		Import-Module -Name "TfPlanVisualizer" -Scope Global
		# switch location to $WorkingDir if needed...
		$MarkedLocation = (Get-Location).Path
		Set-Location -Path $WorkingDir
	}
	process {
		# prepare and call New-TerraformPlanReport command from external module 'TfPlanVisualizer'...
		switch ($PSCmdlet.ParameterSetName) {
			'PlanToHtml' {$ReportArguments = @{PlanFile = $PlanFile; NoOpen = $NoOpen.IsPresent}}
			'JsonToHtml' {$ReportArguments = @{JsonFile = $JsonFile; NoOpen = $NoOpen.IsPresent}}
		}
		if (-not($Silent.IsPresent)) {
			Write-Host -Object "`n$(Split-Path -Path $WorkingDir -Leaf) " -ForegroundColor White -NoNewLine
			Write-Host -Object "-> Creating HTML report from Terraform plan-/json-file `'$(if ($PlanFile) {$PlanFile} else {$JsonFile})`'...`n" -ForegroundColor DarkGray
		}
		Start-Sleep -Seconds 2
		New-TerraformPlanReport @ReportArguments
		Start-Sleep -Seconds 2
	}
	end {
		Set-Location -Path $MarkedLocation
		$ErrorActionPreference = $Preferences[0]
	}
}