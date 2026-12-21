$ErrorActionPreference = "Stop"

$destinationRoot = Join-Path $env:APPDATA "moonring"
$manifestPath = Join-Path $PSScriptRoot "restore_manifest.txt"

Write-Host "=========================================="
Write-Host "Moonring override removal"
Write-Host "Destination: $destinationRoot"
Write-Host "Manifest: $manifestPath"
Write-Host "WARNING: this will delete the listed files and directories."
Write-Host "It may remove original Moonring files."
Write-Host "=========================================="

if (-not (Test-Path -LiteralPath $destinationRoot -PathType Container)) {
    throw "Game directory not found: $destinationRoot"
}
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
    throw "Manifest not found: $manifestPath"
}

$confirmation = Read-Host "Type DELETE to continue"
if ($confirmation -ne "DELETE") {
    Write-Host "Cancelled."
    exit 0
}

$entries = Get-Content -LiteralPath $manifestPath |
    Where-Object { $_.Trim() -ne "" -and -not $_.TrimStart().StartsWith("#") }

foreach ($entry in $entries) {
    if ($entry.StartsWith("FILE:", [StringComparison]::OrdinalIgnoreCase)) {
        $relativePath = $entry.Substring(5).Trim()
        $kind = "file"
    }
    elseif ($entry.StartsWith("DIR:", [StringComparison]::OrdinalIgnoreCase)) {
        $relativePath = $entry.Substring(4).Trim()
        $kind = "directory"
    }
    else {
        throw "Invalid manifest entry: $entry"
    }

    if ([string]::IsNullOrWhiteSpace($relativePath) -or
        [IO.Path]::IsPathRooted($relativePath) -or
        $relativePath -match "(^|[\\/])\.\.([\\/]|$)") {
        throw "Unsafe manifest path: $relativePath"
    }

    $target = [IO.Path]::GetFullPath((Join-Path $destinationRoot $relativePath))
    $rootPrefix = [IO.Path]::GetFullPath($destinationRoot).TrimEnd('\', '/') + '\'
    if (-not $target.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Manifest target escapes destination: $target"
    }

    if ($kind -eq "file") {
        if (Test-Path -LiteralPath $target -PathType Leaf) {
            Remove-Item -LiteralPath $target -Force
            Write-Host "[Deleted file] $relativePath"
        }
        else {
            Write-Host "[Skipped missing file] $relativePath"
        }
    }
    else {
        if (Test-Path -LiteralPath $target -PathType Container) {
            Remove-Item -LiteralPath $target -Recurse -Force
            Write-Host "[Deleted directory] $relativePath"
        }
        else {
            Write-Host "[Skipped missing directory] $relativePath"
        }
    }
}

Write-Host "[Done] Manifest entries processed."
