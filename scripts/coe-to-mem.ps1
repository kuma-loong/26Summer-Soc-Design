[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$InputCoe,
    [Parameter(Mandatory=$true)][string]$OutputMem
)

$ErrorActionPreference = 'Stop'
$source = (Resolve-Path -LiteralPath $InputCoe).Path
$lines = Get-Content -LiteralPath $source
$vectorLine = ($lines | Select-String -Pattern '^\s*MEMORY_INITIALIZATION_VECTOR\s*=').LineNumber
if (-not $vectorLine) { throw "No MEMORY_INITIALIZATION_VECTOR in $source" }
$words = $lines[$vectorLine..($lines.Count - 1)] |
    ForEach-Object { ($_ -replace '[,;]', '').Trim() } |
    Where-Object { $_ -match '^[0-9a-fA-F]+$' }
if (-not $words) { throw "No initialization words in $source" }
Set-Content -LiteralPath $OutputMem -Value $words -Encoding ascii
Write-Host "Wrote $($words.Count) words to $OutputMem"
