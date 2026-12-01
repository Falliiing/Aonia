param(
  [string]$BundlePath,
  [string]$RedistPath,
  [switch]$Replace
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not $BundlePath) {
  $BundlePath = Join-Path $projectRoot 'build/windows/x64/runner/Release'
}
$bundle = (Resolve-Path -LiteralPath $BundlePath).Path
$compatibleRoots = @('aonia.exe', 'aonia_updater.exe', 'audioplayers_windows_plugin.dll', 'file_selector_windows_plugin.dll', 'flutter_windows.dll', 'LICENSE', 'THIRD_PARTY_NOTICES.md', 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll', 'native_assets.json')
foreach ($item in Get-ChildItem -LiteralPath $bundle -Force) {
  if (($item.PSIsContainer -and $item.Name -ne 'data') -or (!$item.PSIsContainer -and $item.Name -notin $compatibleRoots)) {
    throw "Incompatible with installed Aonia updaters: $($item.Name). Use a clean staging directory and place supporting files under data/."
  }
}
$runtime = @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')
if (-not $RedistPath -and $env:VCToolsRedistDir) {
  $RedistPath = Join-Path $env:VCToolsRedistDir 'x64\Microsoft.VC143.CRT'
}
if (-not $RedistPath -and $env:ProgramFiles) {
  $locator = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
  if (Test-Path -LiteralPath $locator) {
    $found = & $locator -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'VC\Redist\MSVC\*\x64\Microsoft.VC143.CRT\vcruntime140.dll' | Select-Object -Last 1
    if ($found) { $RedistPath = Split-Path -Parent $found }
  }
}
foreach ($dll in $runtime) {
  if (-not (Test-Path -LiteralPath (Join-Path $bundle $dll))) {
    if (-not $RedistPath) { throw "Missing $dll. Specify -RedistPath with the Visual C++ x64 CRT redistributable directory." }
    Copy-Item -LiteralPath (Join-Path $RedistPath $dll) -Destination $bundle
  }
}
foreach ($required in @('aonia.exe', 'aonia_updater.exe', 'flutter_windows.dll', 'data/app.so', 'data/flutter_assets', 'data/licenses/WebView2/LICENSE.txt', 'data/licenses/WebView2/NOTICE.txt')) {
  if (-not (Test-Path -LiteralPath (Join-Path $bundle $required))) {
    throw "Windows build is missing $required in $bundle"
  }
}

$versionLine = Select-String -LiteralPath (Join-Path $projectRoot 'pubspec.yaml') -Pattern '^version:\s*(\d+\.\d+\.\d+(?:-[A-Za-z0-9.-]+)?)(?:\+[A-Za-z0-9.-]+)?\s*$' | Select-Object -First 1
if (-not $versionLine) { throw 'Missing app version in pubspec.yaml' }
$version = $versionLine.Matches[0].Groups[1].Value
$outputDirectory = Join-Path $projectRoot "build/releases/$version"
$archive = Join-Path $outputDirectory 'Aonia-Windows-x64.zip'
[IO.Directory]::CreateDirectory($outputDirectory) | Out-Null
if ((Test-Path -LiteralPath $archive) -and !$Replace) { throw "Archive already exists: $archive. Use -Replace to rebuild this local package." }

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$temporaryArchive = Join-Path $outputDirectory ([guid]::NewGuid().ToString('N') + '.tmp')
try {
  $zip = [IO.Compression.ZipFile]::Open($temporaryArchive, [IO.Compression.ZipArchiveMode]::Create)
  try {
    $bundlePrefix = $bundle.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $entryNames = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($file in Get-ChildItem -LiteralPath $bundle -Recurse -File) {
      $entryName = $file.FullName.Substring($bundlePrefix.Length).Replace('\', '/')
      [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $entryName) | Out-Null
      $entryNames.Add($entryName) | Out-Null
    }
    foreach ($notice in @('LICENSE', 'THIRD_PARTY_NOTICES.md')) {
      if (-not $entryNames.Contains($notice)) {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $projectRoot $notice), $notice) | Out-Null
      }
    }
  } finally {
    $zip.Dispose()
  }
  if ($Replace -and (Test-Path -LiteralPath $archive)) {
    [IO.File]::Replace($temporaryArchive, $archive, [NullString]::Value)
  } else {
    [IO.File]::Move($temporaryArchive, $archive)
  }
  Get-Item -LiteralPath $archive
} finally {
  if (Test-Path -LiteralPath $temporaryArchive) { Remove-Item -LiteralPath $temporaryArchive }
}
