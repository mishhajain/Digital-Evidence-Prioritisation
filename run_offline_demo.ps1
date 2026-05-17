[CmdletBinding()]
param(
    [ValidateSet("quick", "score", "retrain", "full")]
    [string]$Mode = "quick",

    [ValidateSet("full", "focused")]
    [string]$Scope = "full",

    [string]$CrimeType = "hacking",

    [switch]$SelectCrimeType,

    [switch]$Interactive,

    [ValidateSet("4dell", "schardt", "both")]
    [string]$Case = "4dell"
)

$workspace = Split-Path -Parent $MyInvocation.MyCommand.Path
$deps = Join-Path $workspace ".deps"

if ($env:PYTHONPATH) {
    if (Test-Path $deps) {
        $env:PYTHONPATH = "$deps;$workspace;$env:PYTHONPATH"
    }
    else {
        $env:PYTHONPATH = "$workspace;$env:PYTHONPATH"
    }
}
elseif (Test-Path $deps) {
    $env:PYTHONPATH = "$deps;$workspace"
}
else {
    $env:PYTHONPATH = $workspace
}

$env:HF_HUB_OFFLINE = "1"
$env:TRANSFORMERS_OFFLINE = "1"
$env:PYTHONIOENCODING = "utf-8"

function Select-CrimeTypeValue {
    $raw = & python -m forensic_triage.demo --list-crime-types
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to load the crime-type profiles."
    }

    $profiles = $raw | ConvertFrom-Json
    if (-not $profiles -or $profiles.Count -eq 0) {
        throw "No crime-type profiles were returned."
    }

    Write-Host ""
    Write-Host "Select a crime type for evidence extraction:" -ForegroundColor Cyan
    for ($index = 0; $index -lt $profiles.Count; $index++) {
        $profile = $profiles[$index]
        Write-Host ("[{0}] {1} - {2}" -f ($index + 1), $profile.name, $profile.description)
    }

    while ($true) {
        $choice = Read-Host "Enter the number of the crime type"
        $number = 0
        if ([int]::TryParse($choice, [ref]$number) -and $number -ge 1 -and $number -le $profiles.Count) {
            return $profiles[$number - 1].name
        }
        Write-Host "Please enter a valid number from the list." -ForegroundColor Yellow
    }
}

function Select-MenuValue {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title,

        [Parameter(Mandatory = $true)]
        [array]$Options,

        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [string]$DefaultValue
    )

    Write-Host ""
    Write-Host $Title -ForegroundColor Cyan
    for ($index = 0; $index -lt $Options.Count; $index++) {
        $option = $Options[$index]
        $recommended = if ($option.value -eq $DefaultValue) { " (Recommended)" } else { "" }
        Write-Host ("[{0}] {1}{2} - {3}" -f ($index + 1), $option.label, $recommended, $option.description)
    }

    while ($true) {
        $choice = Read-Host $Prompt
        if ([string]::IsNullOrWhiteSpace($choice) -and $DefaultValue) {
            return $DefaultValue
        }

        $number = 0
        if ([int]::TryParse($choice, [ref]$number) -and $number -ge 1 -and $number -le $Options.Count) {
            return $Options[$number - 1].value
        }

        Write-Host "Please enter a valid number from the list, or press Enter for the recommended option." -ForegroundColor Yellow
    }
}

function Invoke-InteractiveSetup {
    $mode = Select-MenuValue `
        -Title "Choose the offline demo mode:" `
        -Options @(
            @{ value = "quick"; label = "quick"; description = "Reuse the saved outputs and regenerate the reports fastest." },
            @{ value = "score"; label = "score"; description = "Rerun the fine-tuned model on the extracted evidence." },
            @{ value = "retrain"; label = "retrain"; description = "Refresh the checkpoint from the training manifest." },
            @{ value = "full"; label = "full"; description = "Retrain the checkpoint and rerun scoring." }
        ) `
        -Prompt "Enter the number for the mode" `
        -DefaultValue "quick"

    $case = Select-MenuValue `
        -Title "Choose which evidence set to run:" `
        -Options @(
            @{ value = "both"; label = "both"; description = "Run both dissertation cases for the polished report bundle." },
            @{ value = "4dell"; label = "4dell"; description = "Run only the 4Dell Latitude CPi case." },
            @{ value = "schardt"; label = "schardt"; description = "Run only the SCHARDT case." }
        ) `
        -Prompt "Enter the number for the case" `
        -DefaultValue "both"

    $scope = "full"
    if ($mode -in @("score", "full")) {
        $scope = Select-MenuValue `
            -Title "Choose the scoring scope:" `
            -Options @(
                @{ value = "focused"; label = "focused"; description = "Re-score only the strongest suspicious folders for a faster live demo." },
                @{ value = "full"; label = "full"; description = "Process the full extracted evidence tree." }
            ) `
            -Prompt "Enter the number for the scope" `
            -DefaultValue "focused"
    }

    $crimeType = Select-CrimeTypeValue

    return @{
        Mode = $mode
        Case = $case
        Scope = $scope
        CrimeType = $crimeType
    }
}

Push-Location $workspace
try {
    if ($Interactive -or $PSBoundParameters.Count -eq 0) {
        $selection = Invoke-InteractiveSetup
        $Mode = $selection.Mode
        $Case = $selection.Case
        $Scope = $selection.Scope
        $CrimeType = $selection.CrimeType
    }
    elseif ($SelectCrimeType -or [string]::IsNullOrWhiteSpace($CrimeType) -or $CrimeType -eq "menu") {
        $CrimeType = Select-CrimeTypeValue
    }

    Write-Host ""
    Write-Host "Offline demo selection:" -ForegroundColor Green
    Write-Host ("  Mode: {0}" -f $Mode)
    Write-Host ("  Case: {0}" -f $Case)
    if ($Mode -in @("score", "full")) {
        Write-Host ("  Scope: {0}" -f $Scope)
    }
    Write-Host ("  Crime type: {0}" -f $CrimeType)
    Write-Host ""

    & python -m forensic_triage.demo --case $Case --mode $Mode --scope $Scope --crime-type $CrimeType
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
