$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
New-Item -ItemType Directory -Force -Path tools | Out-Null
$packages = @(
    @('rojo','https://github.com/rojo-rbx/rojo/releases/download/v7.8.0/rojo-7.8.0-windows-x86_64.zip','e0030779d582ab3f1c93eedbe2255ce018225e85c306405e750eccb37366da5a'),
    @('luau','https://github.com/luau-lang/luau/releases/download/0.750/luau-windows.zip','9b89613725cf6c665020f0bdb3feee5c9dbc7884aec78db92a38b7bc3419dba4'),
    @('lune','https://github.com/lune-org/lune/releases/download/v0.11.2/lune-0.11.2-windows-x86_64.zip','6d57c0becb358e5865abc60a5b8c442f4a48e3882439c6e7c39f24216b623790')
)
foreach ($p in $packages) {
    $name, $uri, $expected = $p
    $archive = "tools/$name.zip"
    if (!(Test-Path $archive) -or (Get-FileHash -LiteralPath $archive).Hash -ne $expected) {
        Invoke-WebRequest -Uri $uri -OutFile $archive -UseBasicParsing
    }
    if ((Get-FileHash -LiteralPath $archive).Hash -ne $expected) {throw "SHA-256 incorrecto para $name"}
    Expand-Archive -LiteralPath $archive -DestinationPath tools -Force
    Write-Output "$name verificado"
}
