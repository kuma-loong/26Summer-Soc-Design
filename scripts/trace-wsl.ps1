[CmdletBinding()]
param(
    [switch]$IncludeStart
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$includeStartValue = if ($IncludeStart) { '1' } else { '0' }

$bash = @'
set -euo pipefail

repo=$(pwd)
rtl="$repo/projects/lab1-miniRV-ego1/src/rtl"
trace="$HOME/cdp-tests"

if [ -d "$HOME/.local/opt/verilator/usr" ]; then
    export PATH="$HOME/.local/opt/verilator/usr/bin:$HOME/bin:$PATH"
    export VERILATOR_ROOT="$HOME/.local/opt/verilator/usr/share/verilator"
fi

if ! command -v verilator >/dev/null 2>&1; then
    echo "ERROR: WSL2 中未找到 Verilator。" >&2
    exit 2
fi
if [ ! -f "$trace/Makefile" ]; then
    echo "ERROR: 未找到 $trace；请先克隆 miniRV 分支的 cdp-tests。" >&2
    exit 2
fi

cp "$rtl"/*.v "$rtl"/*.vh "$trace/mySoC/"

cd "$trace"
make clean
make build

passed=()
failed=()
skipped=()

for binary in bin/*.bin; do
    test_name=$(basename "$binary" .bin)
    if [ "$test_name" = "start" ] && [ "$INCLUDE_START" != "1" ]; then
        skipped+=("$test_name")
        continue
    fi

    echo "===== TRACE TEST: $test_name ====="
    if make run_for_python TEST="$test_name"; then
        passed+=("$test_name")
    else
        failed+=("$test_name")
    fi
done

echo "TRACE_PASSED_COUNT=${#passed[@]}"
echo "TRACE_PASSED=${passed[*]}"
echo "TRACE_FAILED_COUNT=${#failed[@]}"
echo "TRACE_FAILED=${failed[*]}"
echo "TRACE_SKIPPED=${skipped[*]}"

if [ "${#failed[@]}" -ne 0 ]; then
    echo "TRACE_RESULT=FAIL"
    exit 1
fi

echo "TRACE_RESULT=PASS"
'@

Push-Location $repoRoot
try {
    & wsl.exe -e env "INCLUDE_START=$includeStartValue" bash -lc $bash
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
