function Install-TerraformApplicationVersion {
    <#
        .SYNOPSIS
        Install a specific version or the latest one of the Terraform CLI application.
        .DESCRIPTION
        The function downloads and installs either a specific version of Terraform or the latest
        stable one available into the specified Terraform application root directory. The function
        supports multi-version setups. Alpha versions, beta versions, release candidate versions or
        similar version can only be installed/maintained using the -Version parameter and are
        ignored as latest version. The function only support 64 bit platforms (amd64/arm64).
        .PARAMETER Version [String]
        The parameter -Version specifies a specific Terraform version to install.
        .PARAMETER Latest [Switch]
        The parameter -Latest forces the function to install the latest stable Terraform version instead
        of a specific version.
        .PARAMETER TerraformAppPlatform [String]
        The parameter -TerraformAppPlatform specifies the Terraform application platform version to install.
        Keep it unchanged if the function is used to download/install Terraform for the current system, 
        because the module automatically detects the correct platform value at import.
        Defaults to: $ModuleOsPlatform
        .PARAMETER TerraformAppRootPath [String]
        The parameter -TerraformAppRootPath specifies the Terraform application versions' root directory. 
        Keep it unchanged if the platforms' default paths should be used.
        Defaults to: $ModuleTerraformAppRootPath
        .PARAMETER TempPath [String]
        The parameter -TempPath specifies the directory to temporarily download the archive- and checksum-
        files to needed for installation.
        Defaults to: $ModuleTempPath
        .PARAMETER ValidateArchive [Switch]
        The parameter -ValidateArchive instructs the function to validate the archive's file hash with the
        values provided by HashiCorp.
        .PARAMETER SetAsActive [Switch]
        The parameter -SetAsActive instructs the function to set the new Terraform version as active version.
		.PARAMETER Silent [Switch]
		The parameter -Silent specifies to execute the function without Write-Host information output.
        .INPUTS
        None. You cannot pipe objects to Install-TerraformApplicationVersion.
        .OUTPUTS
        System.IO.File
        .EXAMPLE
        Install-TerraformApplicationVersion -Version 0.13.1
        .EXAMPLE
        Install-TfApplicationVersion -Latest
        .EXAMPLE
        Install-TerraformApplicationVersion -L -SetAsActive
    #>
    [CmdletBinding(HelpUri='https://github.com/uplink-systems/powershell-modules/UplinkSystems.Terraform')]
	[Alias('Install-TfApplicationVersion')]
    param (
        [Parameter(Mandatory=$true,Position=0,ParameterSetName='Version')]
        [Alias('V')]
        [ValidatePattern("([0-9]+\.[0-9]+\.[0-9]+)?(-[\S]+)?()")]
        [String] $Version,
        [Parameter(Mandatory=$true,Position=0,ParameterSetName='Latest')]
        [Alias('L')]
        [Switch] $Latest,
        [Parameter(Mandatory=$false)]
        [ValidateSet('darwin_amd64','darwin_arm64','linux_amd64','linux_arm64','windows_amd64','windows_arm64')]
        [Alias('TfAppPlatform','TfPlatform')]
        [String] $TerraformAppPlatform = $ModuleOsPlatform,
        [Parameter(Mandatory=$false)]
        [Alias('TfAppRoot','TfPath')]
        [String] $TerraformAppRootPath = $ModuleTerraformAppRootPath,
        [Parameter(Mandatory=$false)]
        [String] $TempPath = $ModuleTempPath,
        [Parameter(Mandatory=$false)]
        [Switch] $ValidateArchive,
        [Parameter(Mandatory=$false)]
        [Switch] $SetAsActive,
        [Parameter(Mandatory=$false)]
        [Switch] $Silent
    )
    begin {
		[Array]$Preferences = $ErrorActionPreference,$WarningPreference,$InformationPreference
		$ErrorActionPreference = 'SilentlyContinue'
        # validate Terraform app root path, create if not exists
        if (-not(Test-Path -Path $TerraformAppRootPath)) {New-Item -Path $TerraformAppRootPath -ItemType Directory -Force | Out-Null}
        # get content of HashiCorp Terraform release page and filter for available releases
        [System.Collections.ArrayList]$TerraformReleases = (Invoke-WebRequest -Uri $ModuleTerraformReleasesUri -UseBasicParsing | Select-Object -ExpandProperty Content) -split "`n" | Select-String -Pattern '(?<=\/)([\d]+.[\d]+.[\d]+-[\w]+[\d]+|[\d]+.[\d]+.[\d]+)' | ForEach-Object {$_.Matches | ForEach-Object {$_.Groups[1].Value}}
    }
    process {
        # select version number depending on parameter selected
        switch ($PSCmdlet.ParameterSetName) {
            'Version' {
                Write-Host -Object "Fetching info for Terraform version $Version..." -ForegroundColor White
                # stop if the requested version number format is invalid or if the requested version number doesn't exist in release list
                if (($Version -notlike "*.*.*") -or ($TerraformReleases -notcontains $Version)) {Write-Host -Object "Version $Version is invalid or not found in release list..." -ForegroundColor Red; break}
            }
            'Latest' {
                Write-Host -Object "Fetching info for the latest stable Terraform version..." -ForegroundColor White
                # find latest stable version number, if the version on top of the array is not a stable version
                switch ($TerraformReleases[0] -match '-') {
                    $true { 
                        $i = 0
                        do {$i += 1; $Version = $TerraformReleases[$i]} while ($Version -match '-')
                    }
                    default {$Version = $TerraformReleases[0]}
                }
            }
        }
        # check whether or not selected release already exists
        switch (Test-Path -Path (Join-Path -Path $TerraformAppRootPath -ChildPath $Version)) {
            $true {
                Write-Host -Object "Terraform version $Version is already downloaded/installed..." -ForegroundColor Yellow
                continue
            }
            default {
                [String] $Guid = [System.Guid]::NewGuid()
                try {
                    # download selected release to temporary file
                    Write-Host -Object "Downloading Terraform version $Version..." -ForegroundColor White
                    $ArchiveFileName = "terraform_{0}_{1}.zip" -f $Version, $TerraformAppPlattform
                    $ArchiveFileUri = "{0}/{1}/{2}" -f $ModuleTerraformReleasesUri, $Version, $ArchiveFileName
                    $ArchiveTempFile = (Join-Path -Path $TempPath -ChildPath "$($Guid).zip")
                    Invoke-WebRequest -Uri $ArchiveFileUri -OutFile $ArchiveTempFile -UseBasicParsing
                    # validate checksum if enabled
                    if ($ValidateArchive.IsPresent) {
                        # generate file names/paths and uris
                        $ChecksumFileName = "terraform_{0}_SHA256SUMS" -f $Version
                        $ChecksumFileUri = "{0}/{1}/{2}" -f $ModuleTerraformReleasesUri, $Version, $ChecksumFileName
                        $ChecksumTempFile = (Join-Path -Path $TempPath -ChildPath "$($Guid)_SHA256SUMS")
                        # download checksum file
                        try {Invoke-WebRequest -Uri $ChecksumFileUri -OutFile $ChecksumTempFile -UseBasicParsing -ErrorAction Stop}
                        catch {
                            Write-Host -Object "Failed to download $ChecksumFileName... Exit..." -ForegroundColor Red
                            return
                        }
                        # get archive file's hash, get provider's hash value from checksum file & delete checksum file
                        $ArchiveFileHash = (Get-FileHash -Path $ArchiveTempFile -Algorithm SHA256).Hash
                        $VendorFileHash = (Get-Content -Path $ChecksumTempFile | Select-String -Pattern $ArchiveFileName).ToString().Split()[0]
                        Remove-Item -Path $ChecksumTempFile -Force -ErrorAction SilentlyContinue
                        # remove archive temp file if checksum mismatch detected and exit
                        if ($ArchiveFileHash -ne $VendorFileHash) {
                            Remove-Item -Path $ArchiveTempFile -Force -ErrorAction SilentlyContinue
                            Write-Host -Object "No matching checksum found in $ChecksumFileName for $ArchiveFileName... Exit..." -ForegroundColor Red
                            return
                        }
                    }
                    # unzip archive temp file to version folder
                    Expand-Archive -Path $ArchiveTempFile -DestinationPath (Join-Path -Path $TerraformAppRootPath -ChildPath $Version) -Force
                    Write-Host -Object "Terraform version $Version downloaded/installed to $(Join-Path -Path $TerraformAppRootPath -ChildPath $Version)..." -ForegroundColor Green
                    # remove archive temp file
                    Remove-Item -Path $ArchiveTempFile -Force -ErrorAction SilentlyContinue
                    # if switch -SetAsActive is present, set new version as active version
                    if ($SetAsActive.IsPresent) {
                        Set-TerraformApplicationActiveVersion -Version $Version -TerraformAppPlatform $TerraformAppPlatform -TerraformAppRootPath $TerraformAppRootPath
                        Write-Host -Object "Terraform version $Version set as active version..." -ForegroundColor Green
                    }
                }
                catch {
                    Write-Host -Object "Terraform version $Version could not be downloaded/installed..." -ForegroundColor Red
                    return
                }
            }
        }
        # add application root to PATH variable if needed
        Start-Sleep -Seconds 1
        switch -Regex ($TerraformAppPlatform) {
            # Linux
            'linux_arm64|linux_arm64' {
                if ($ENV:PATH -notlike "*$TerraformAppRootPath*") {
                    Write-Host -Object "Adding Terraform application root path to user's PATH variable..."
                    $ENV:PATH += $TerraformAppRootPath
                }
            }
            # MacOS
            'darwin_arm64|darwin_arm64' {
                if ($ENV:PATH -notlike "*$TerraformAppRootPath*") {
                    Write-Host -Object "Adding Terraform application root path to user's PATH variable..."
                    $ENV:PATH += $TerraformAppRootPath
                }
            }
            # Windows
            'windows_amd64|windows_arm64' {
                $GetEnvPath = [System.Environment]::GetEnvironmentVariable("PATH", [System.EnvironmentVariableTarget]::User)
                if ($GetEnvPath -notlike "*$TerraformAppRootPath*") {
                    Write-Host -Object "Adding Terraform application root path to user's PATH variable..."
                    $SetEnvPath = "$GetEnvPath;$TerraformAppRootPath"
                    [System.Environment]::SetEnvironmentVariable("PATH", $SetEnvPath, [System.EnvironmentVariableTarget]::User)
                }
            }
        }
    }
    end {
        $ErrorActionPreference = $Preferences[0]
    }
}