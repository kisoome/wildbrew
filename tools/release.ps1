# Builds the standalone game. With -Publish it also becomes the newest download on GitHub.
#   tools\release.ps1 -Version 1.1 -Notes "What changed" -Publish
param([Parameter(Mandatory)][string]$Version, [string]$Notes = "", [switch]$Publish)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot
$godot = "${env:ProgramFiles(x86)}\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
$out = "$root\build\$Version"
if (Test-Path $out) { throw "$out already exists. Pick a new version number." }
New-Item -ItemType Directory "$out\Wildbrew" | Out-Null
$p = Start-Process $godot -ArgumentList "--headless", "--path", "`"$root`"", "--export-pack", "Windows", "`"$out\Wildbrew\Wildbrew.pck`"" -PassThru -Wait -NoNewWindow
if ($p.ExitCode -ne 0 -or -not (Test-Path "$out\Wildbrew\Wildbrew.pck")) { throw "The export failed." }
Copy-Item $godot "$out\Wildbrew\Wildbrew.exe"
Copy-Item "$PSScriptRoot\dist\*" "$out\Wildbrew" -Recurse
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory("$out\Wildbrew", "$out\Wildbrew.zip", "Optimal", $true)
Write-Output "Built $out\Wildbrew.zip"
if ($Publish) {
	gh release create "v$Version" "$out\Wildbrew.zip" --repo kisoome/wildbrew --title "Wildbrew $Version" --notes $Notes
	if ($LASTEXITCODE -ne 0) { throw "Publishing failed." }
}