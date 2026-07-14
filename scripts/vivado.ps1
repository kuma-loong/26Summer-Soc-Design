[CmdletBinding()]
param(
    [ValidateSet('version', 'check', 'simulate', 'synthesis', 'bitstream', 'gui')]
    [string]$Action = 'check',

    [string]$Project,

    [string]$VivadoHome = $env:VIVADO_HOME,

    [ValidateRange(1, 64)]
    [int]$Jobs = [Math]::Min([Environment]::ProcessorCount, 16),

    [string]$RunTime = '10 us',

    [string]$SimulationTop
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot

if (-not $Project) {
    $Project = Join-Path $repoRoot 'projects\lab1-miniRV-ego1\miniRV.xpr'
}
$Project = [IO.Path]::GetFullPath($Project)

function Find-Vivado {
    param([string]$InstallRoot)

    $candidates = @()
    if ($InstallRoot) {
        $candidates += Join-Path $InstallRoot 'bin\vivado.bat'
        $candidates += Get-ChildItem -Path (Join-Path $InstallRoot 'Vivado\*\bin\vivado.bat') -ErrorAction SilentlyContinue |
            Select-Object -ExpandProperty FullName
    }

    $command = Get-Command vivado.bat -ErrorAction SilentlyContinue
    if ($command) {
        $candidates += $command.Source
    }

    $candidates += Get-ChildItem -Path 'D:\Tools\vivado\Xilinx\Vivado\*\bin\vivado.bat' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -ExpandProperty FullName

    $vivado = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
    if (-not $vivado) {
        throw '未找到 vivado.bat。请设置 VIVADO_HOME（例如 D:\Tools\vivado\Xilinx\Vivado\2023.2）或将 Vivado bin 加入 PATH。'
    }
    return $vivado
}

$vivado = Find-Vivado -InstallRoot $VivadoHome
Write-Host "Vivado: $vivado"

if ($Action -eq 'version') {
    & $vivado -version
    # Some Vivado Windows launchers return 1 even after printing a valid version.
    if ($LASTEXITCODE -notin 0, 1) { exit $LASTEXITCODE }
    exit 0
}

if (-not (Test-Path -LiteralPath $Project)) {
    throw "Vivado 工程不存在: $Project"
}

# Vivado rewrites location and run metadata in the XPR even for non-GUI flows.
# Preserve the tracked project recipe so checks and builds do not dirty Git.
$originalProjectBytes = [IO.File]::ReadAllBytes($Project)

$tclRoot = Join-Path $PSScriptRoot 'vivado'
$commonArgs = @('-mode', 'batch', '-nojournal', '-notrace')

switch ($Action) {
    'check' {
        $tcl = Join-Path $tclRoot 'check-project.tcl'
        $tclArgs = @($Project)
    }
    'simulate' {
        $tcl = Join-Path $tclRoot 'run-simulation.tcl'
        $normalizedRunTime = $RunTime -replace '\s+', ''
        if ($normalizedRunTime -notmatch '^\d+(\.\d+)?(fs|ps|ns|us|ms|s)$') {
            throw "无效的仿真时长: $RunTime（示例：10 us、100ns）"
        }
        $tclArgs = @($Project, $normalizedRunTime, $SimulationTop)
    }
    'synthesis' {
        $tcl = Join-Path $tclRoot 'run-build.tcl'
        $tclArgs = @($Project, 'synthesis', $Jobs)
    }
    'bitstream' {
        $tcl = Join-Path $tclRoot 'run-build.tcl'
        $tclArgs = @($Project, 'bitstream', $Jobs)
    }
    'gui' {
        & $vivado -mode gui -project $Project
        exit $LASTEXITCODE
    }
}

Push-Location $repoRoot
try {
    & $vivado @commonArgs -source $tcl -tclargs @tclArgs
    exit $LASTEXITCODE
}
finally {
    if (Test-Path -LiteralPath $Project) {
        $currentProjectBytes = [IO.File]::ReadAllBytes($Project)
        if (-not [Linq.Enumerable]::SequenceEqual[byte]($originalProjectBytes, $currentProjectBytes)) {
            [IO.File]::WriteAllBytes($Project, $originalProjectBytes)
            Write-Host 'Restored Vivado-generated XPR metadata changes.'
        }
    }
    Pop-Location
}
