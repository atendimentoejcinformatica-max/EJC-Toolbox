# Gera o "EJC Toolbox.exe" e o pacote para a máquina de testes na pasta dist\
# usando o compilador C# que já vem no Windows. Não muda nada no PC.
# Uso: powershell -ExecutionPolicy Bypass -File .\build\build.ps1
$ErrorActionPreference = 'Stop'
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$raiz = Split-Path -Parent $aqui
$dist = Join-Path $raiz 'dist'
New-Item -ItemType Directory -Path $dist -Force | Out-Null

# Os scripts precisam estar em UTF-8 com BOM para o Windows PowerShell ler os acentos
$bom = New-Object Text.UTF8Encoding $true
Get-ChildItem $raiz -Recurse -Filter *.ps1 | Where-Object { $_.FullName -notlike "$dist*" } | ForEach-Object {
    $t = [IO.File]::ReadAllText($_.FullName, [Text.Encoding]::UTF8)
    [IO.File]::WriteAllText($_.FullName, $t.TrimStart([char]0xFEFF), $bom)
}

$recursos = @("/resource:$(Join-Path $raiz 'EJC-Toolbox.ps1'),arquivo:EJC-Toolbox.ps1")
foreach ($m in Get-ChildItem (Join-Path $raiz 'modulos') -Filter *.ps1) {
    $recursos += "/resource:$($m.FullName),arquivo:modulos/$($m.Name)"
}

$csc = Join-Path $env:SystemRoot 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { $csc = Join-Path $env:SystemRoot 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
$exe = Join-Path $dist 'EJC Toolbox.exe'
& $csc /nologo /target:winexe /platform:anycpu /optimize+ /codepage:65001 `
    "/out:$exe" "/win32icon:$(Join-Path $aqui 'ejc.ico')" "/win32manifest:$(Join-Path $aqui 'app.manifest')" `
    @recursos /reference:System.Windows.Forms.dll (Join-Path $aqui 'Launcher.cs')
if ($LASTEXITCODE -ne 0) { throw 'Falha ao compilar.' }
Write-Host "Gerado: $exe" -ForegroundColor Green

# Pacote para copiar para a máquina de testes (programa + teste automático + README)
$pac = Join-Path $dist 'EJC-Toolbox'
if (Test-Path $pac) { Remove-Item $pac -Recurse -Force }
New-Item -ItemType Directory -Path $pac | Out-Null
Copy-Item $exe, (Join-Path $raiz 'EJC-Toolbox.ps1'), (Join-Path $raiz 'README.md'), (Join-Path $raiz 'Abrir EJC Toolbox.bat'),
          (Join-Path $raiz 'Testar na maquina de testes.bat') -Destination $pac
Copy-Item (Join-Path $raiz 'modulos'), (Join-Path $raiz 'testes') -Destination $pac -Recurse
$zip = Join-Path $dist 'EJC-Toolbox.zip'
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $pac -DestinationPath $zip
Write-Host "Gerado: $zip" -ForegroundColor Green
