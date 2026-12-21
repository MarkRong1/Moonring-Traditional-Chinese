$ErrorActionPreference = "Stop"

$zhRoot = $PSScriptRoot
$englishRoot = "F:\Porject\Mooning_0.0.958"
$destinationRoot = Join-Path $env:APPDATA "moonring"

Write-Host "=========================================="
Write-Host "Restoring the English Moonring files..."
Write-Host "Chinese override source: $zhRoot"
Write-Host "Clean English source: $englishRoot"
Write-Host "Game directory: $destinationRoot"
Write-Host "=========================================="

if (-not (Test-Path -LiteralPath $englishRoot -PathType Container)) {
    throw "Clean English source directory not found: $englishRoot"
}
if (-not (Test-Path -LiteralPath $destinationRoot -PathType Container)) {
    throw "Game directory not found: $destinationRoot"
}

function Copy-CorrespondingEnglishFile {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ChineseFile,

        [Parameter(Mandatory = $true)]
        [string]$EnglishRoot,

        [Parameter(Mandatory = $true)]
        [string]$DestinationRoot
    )

    $normalizedRoot = $zhRoot.TrimEnd('\', '/')
    $normalizedRootPrefix = $normalizedRoot + '\'
    $normalizedFile = $ChineseFile.Replace('/', '\')
    if (-not $normalizedFile.StartsWith($normalizedRootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        return
    }
    $relative = $normalizedFile.Substring($normalizedRootPrefix.Length)
    $englishFile = Join-Path $EnglishRoot $relative

    if (-not (Test-Path -LiteralPath $englishFile -PathType Leaf)) {
        return
    }

    $destinationFile = Join-Path $DestinationRoot $relative
    $destinationDirectory = Split-Path -Parent $destinationFile
    if (-not (Test-Path -LiteralPath $destinationDirectory -PathType Container)) {
        New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null
    }

    Copy-Item -LiteralPath $englishFile -Destination $destinationFile -Force
}

# Restore every Lua/CSV that exists in both the Chinese project and clean English source.
$managedExtensions = @(".lua", ".csv")
Get-ChildItem -LiteralPath $zhRoot -Recurse -File |
    Where-Object { $managedExtensions -contains $_.Extension.ToLowerInvariant() } |
    ForEach-Object {
        Copy-CorrespondingEnglishFile -ChineseFile $_.FullName -EnglishRoot $englishRoot -DestinationRoot $destinationRoot
    }

function Remove-SafeExtraFile {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ChineseFile,

        [Parameter(Mandatory = $true)]
        [string]$RelativePath,

        [Parameter(Mandatory = $true)]
        [string]$DestinationRoot,

        [Parameter(Mandatory = $true)]
        [string]$Description
    )

    $destinationFile = Join-Path $DestinationRoot $RelativePath
    if (-not (Test-Path -LiteralPath $destinationFile -PathType Leaf)) {
        return
    }

    $sourceHash = (Get-FileHash -LiteralPath $ChineseFile -Algorithm SHA256).Hash
    $destinationHash = (Get-FileHash -LiteralPath $destinationFile -Algorithm SHA256).Hash

    if ($sourceHash -eq $destinationHash) {
        Remove-Item -LiteralPath $destinationFile -Force
        Write-Host "[Removed extra file] $RelativePath ($Description)"
    }
    else {
        Write-Host "[Preserved] $RelativePath (destination differs from Chinese source)"
    }
}

# These are extra files created/copied by the Chinese project and do not exist in the clean English source.
$extraFiles = @(
    @{ Relative = "assets\Cubic_11.ttf"; Description = "Chinese font" },
    @{ Relative = "data\ActorData - Sheet1_Original.csv"; Description = "Chinese project source backup" },
    @{ Relative = "data\DialogueData - Sheet1_Original.csv"; Description = "Chinese project source backup" },
    @{ Relative = "data\ObjectData - Sheet1_Original.csv"; Description = "Chinese project source backup" },
    @{ Relative = "data\DialogueData - Sheet1_part.csv"; Description = "Chinese project test file" }
)

foreach ($extra in $extraFiles) {
    $sourceFile = Join-Path $zhRoot $extra.Relative
    if (Test-Path -LiteralPath $sourceFile -PathType Leaf) {
        Remove-SafeExtraFile `
            -ChineseFile $sourceFile `
            -RelativePath $extra.Relative `
            -DestinationRoot $destinationRoot `
            -Description $extra.Description
    }
}

Write-Host ""
Write-Host "[Done] English counterparts were restored and confirmed extra files were removed safely."

$startGame = Read-Host "Start the English version through Steam now? (Y/N)"
if ($startGame -match '^[Yy]') {
    Start-Process "steam://rungameid/2373630"
}
