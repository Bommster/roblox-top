param([switch]$SoloStudio)
$ErrorActionPreference = "Stop"
Set-Location -LiteralPath $PSScriptRoot
function Confirm-LastBuildStep {
    if ($LASTEXITCODE -ne 0) { throw "Falló el paso de compilación con código $LASTEXITCODE." }
}
if (!(Test-Path tools/rojo.exe) -or !(Test-Path tools/luau.exe) -or !(Test-Path tools/lune.exe)) {
    & ./InstalarHerramientas.ps1
}
& ./tools/luau-compile.exe --null (Get-ChildItem src -Filter *.luau).FullName
Confirm-LastBuildStep
& ./tools/luau.exe tests/duel.luau
Confirm-LastBuildStep
& ./tools/luau.exe tests/loadouts.luau
Confirm-LastBuildStep
& ./tools/lune.exe run tests/network.luau
Confirm-LastBuildStep
& ./tools/lune.exe run src/Harbor.build.luau
Confirm-LastBuildStep
& ./tools/rojo.exe build default.project.json -o build/port.rbxl
Confirm-LastBuildStep
& ./tools/lune.exe run src/Finish.build.luau
Confirm-LastBuildStep
& ./tools/lune.exe run tests/place.luau
Confirm-LastBuildStep
if (!$SoloStudio) {
    if (!(Test-Path node_modules/esbuild)) {
        npm.cmd ci --ignore-scripts --no-fund --no-audit
        Confirm-LastBuildStep
    }
    npm.cmd run preview
    Confirm-LastBuildStep
}
Write-Output "OK. Abrí Roblox TOP.rbxl en Studio."
