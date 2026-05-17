[CmdletBinding()]
param(
    [string]$SourceFolder,
    [switch]$Recursive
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

Push-Location $workspace
try {
    $command = @("-m", "forensic_triage.select_and_run")
    if ($SourceFolder) {
        $command += @("--source-folder", $SourceFolder)
    }
    if ($Recursive) {
        $command += "--recursive"
    }
    & python @command
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
