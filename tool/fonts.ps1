param([string]$Archive)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$destination = Join-Path $PSScriptRoot '../assets/fonts'
New-Item -ItemType Directory -Force $destination | Out-Null
if (!$Archive) {
    $temporary = [IO.Path]::GetTempFileName()
    $Archive = $temporary
}
try {
    if ($temporary) {
        Invoke-WebRequest 'https://api.fontshare.com/v2/fonts/download/cabinet-grotesk' -OutFile $Archive -MaximumRetryCount 3
    }
    $zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $Archive).Path)
    foreach ($name in 'Regular','Medium','Bold','Extrabold','FFL.txt') {
        $file = if ($name -eq 'FFL.txt') { $name } else { "CabinetGrotesk-$name.otf" }
        $entry = $zip.Entries | Where-Object { $_.Name -eq $file } | Select-Object -First 1
        if (!$entry) { throw "Missing $file in the Cabinet Grotesk archive" }
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $destination $file), $true)
    }
} finally {
    if ($zip) { $zip.Dispose() }
    if ($temporary) { Remove-Item -LiteralPath $temporary }
}
