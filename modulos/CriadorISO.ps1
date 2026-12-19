# EJC Toolbox - aba Criador de ISO do Windows 11
# Parte SEMPRE da ISO oficial que o próprio usuário baixou em microsoft.com/software-download/windows11.
# Só usa ferramentas da Microsoft: DISM (já vem no Windows) e oscdimg (Windows ADK, site da Microsoft).
# Nada de ativadores: a ativação continua sendo a licença normal de cada PC.

$script:CaminhoOscdimgPadrao = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe'
$script:ColmeiasEJC = @('EJC_SOFT', 'EJC_SYS', 'EJC_USER', 'EJC_DEF')

function Get-HashIso {
    param([string]$Caminho)
    Write-Log "Calculando o SHA256 de $(Split-Path $Caminho -Leaf) (leva 1 a 2 minutos)..."
    Set-Progresso 'Calculando o SHA256 da ISO...'
    $h = (Get-FileHash -LiteralPath $Caminho -Algorithm SHA256).Hash
    Write-Log "    SHA256: $h"
    Write-Log '    Compare com o valor publicado na página de download da Microsoft (link "Verify your download").'
    Set-Progresso '' 100
    return $h
}

# Monta a ISO e lê as edições. Devolve a letra da unidade e a lista de edições.
function Open-IsoWindows {
    param([string]$Caminho)
    Write-Log "Abrindo a ISO $(Split-Path $Caminho -Leaf)..."
    $img = Get-DiskImage -ImagePath $Caminho -ErrorAction SilentlyContinue
    if (-not $img -or -not $img.Attached) { $img = Mount-DiskImage -ImagePath $Caminho -StorageType ISO -PassThru -ErrorAction Stop }
    Start-Sleep -Milliseconds 500
    $letra = ($img | Get-Volume -ErrorAction Stop | Select-Object -First 1).DriveLetter
    if (-not $letra) { throw 'O Windows montou a ISO, mas não deu letra de unidade para ela.' }
    $raiz = "${letra}:\"
    $install = @('sources\install.wim', 'sources\install.esd') | ForEach-Object { Join-Path $raiz $_ } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $install -or -not (Test-Path -LiteralPath (Join-Path $raiz 'sources\boot.wim'))) {
        throw 'Esta ISO não parece ser de instalação do Windows (não tem sources\install.wim ou install.esd).'
    }
    $edicoes = foreach ($e in @(Get-WindowsImage -ImagePath $install -ErrorAction Stop)) {
        $d = Get-WindowsImage -ImagePath $install -Index $e.ImageIndex -ErrorAction Stop
        $arq = switch ([int]$d.Architecture) { 0 { 'x86' } 9 { 'x64' } 12 { 'ARM64' } default { [string]$d.Architecture } }
        [pscustomobject]@{ Indice = $e.ImageIndex; Nome = $e.ImageName; Versao = $d.Version; Build = [int]$d.Build; Arquitetura = $arq
                           Texto = '{0} ({1}, build {2})' -f $e.ImageName, $arq, $d.Build }
    }
    if (-not ($edicoes | Where-Object { $_.Build -ge 22000 })) { throw 'Esta ISO não é do Windows 11 (a versão é anterior ao build 22000).' }
    Write-Log ("    {0} edição(ões) encontrada(s)." -f @($edicoes).Count)
    return [pscustomobject]@{ Raiz = $raiz; Install = $install; Edicoes = @($edicoes) }
}

function Close-IsoWindows {
    param([string]$Caminho)
    try { Dismount-DiskImage -ImagePath $Caminho -ErrorAction SilentlyContinue | Out-Null } catch { }
}

# ---------------- oscdimg (para gerar o arquivo .iso) ----------------
function Find-Oscdimg {
    $c = @($script:CaminhoOscdimgPadrao,
           (Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\arm64\Oscdimg\oscdimg.exe')) |
         Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    return $c
}

function Install-Oscdimg {
    Write-Log 'Instalando as Ferramentas de Implantação do Windows ADK (Microsoft), que trazem o oscdimg...'
    Set-Progresso 'Baixando o Windows ADK da Microsoft (cerca de 100 MB)...'
    $cod = Invoke-Comando winget.exe @('install', '--id', 'Microsoft.WindowsADK', '--exact', '--source', 'winget',
        '--override', '/quiet /norestart /features OptionId.DeploymentTools',
        '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
    $o = Find-Oscdimg
    if (-not $o) { throw "Não foi possível instalar o Windows ADK (código $cod)." }
    Write-Log "    oscdimg pronto: $o"
    return $o
}

# ---------------- Pendrive ----------------
function Get-PendrivesUsb {
    @(Get-Disk -ErrorAction SilentlyContinue | Where-Object { $_.BusType -eq 'USB' -and -not $_.IsBoot -and -not $_.IsSystem } |
      ForEach-Object { [pscustomobject]@{ Numero = $_.Number; Nome = $_.FriendlyName; GB = [math]::Round($_.Size / 1GB, 1)
                                          Texto = '{0} - {1} GB (disco {2})' -f $_.FriendlyName, [math]::Round($_.Size / 1GB, 1), $_.Number } })
}

# Apaga o pendrive e grava os arquivos da pasta da ISO. FAT32 para dar boot em UEFI e em BIOS antiga.
function Write-PendriveWindows {
    param([int]$Disco, [string]$PastaIso, [switch]$PermitirVirtual)
    $d = Get-Disk -Number $Disco -ErrorAction Stop
    $tiposOk = @('USB'); if ($PermitirVirtual) { $tiposOk += 'File Backed Virtual' }
    if ($tiposOk -notcontains [string]$d.BusType) { throw "O disco $Disco não é um pendrive USB. Por segurança, nada foi feito." }
    if ($d.IsBoot -or $d.IsSystem) { throw "O disco $Disco é o disco do Windows. Por segurança, nada foi feito." }
    if ($d.Size -lt 7GB) { throw 'O pendrive precisa ter pelo menos 8 GB.' }

    Write-Log "Apagando o pendrive $($d.FriendlyName) ($([math]::Round($d.Size / 1GB, 1)) GB)..."
    Set-Progresso 'Preparando o pendrive...'
    if ($d.PartitionStyle -ne 'RAW') { Clear-Disk -Number $Disco -RemoveData -RemoveOEM -Confirm:$false -ErrorAction Stop }
    Initialize-Disk -Number $Disco -PartitionStyle MBR -ErrorAction SilentlyContinue
    if ((Get-Disk -Number $Disco).PartitionStyle -ne 'MBR') { Set-Disk -Number $Disco -PartitionStyle MBR -ErrorAction Stop }
    # O Windows só formata em FAT32 até 32 GB
    $tam = [math]::Min([int64]((Get-Disk -Number $Disco).LargestFreeExtent), [int64]32GB)
    $part = New-Partition -DiskNumber $Disco -Size $tam -IsActive -AssignDriveLetter -ErrorAction Stop
    Start-Sleep -Seconds 2
    $vol = Format-Volume -Partition $part -FileSystem FAT32 -NewFileSystemLabel 'EJC_WIN11' -Confirm:$false -Force -ErrorAction Stop
    $letra = (Get-Partition -DiskNumber $Disco -PartitionNumber $part.PartitionNumber).DriveLetter
    if (-not $letra) { throw 'O pendrive foi formatado, mas ficou sem letra de unidade.' }
    $destino = "${letra}:\"
    Write-Log "    Pendrive pronto como $destino (FAT32)."

    Write-Log 'Copiando os arquivos de instalação para o pendrive (pode levar 10 a 30 minutos)...'
    Set-Progresso 'Copiando arquivos para o pendrive...' 10
    & robocopy.exe $PastaIso $destino /E /XF install.wim /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Falha ao copiar os arquivos (robocopy código $LASTEXITCODE)." }

    $wim = Join-Path $PastaIso 'sources\install.wim'
    if ((Get-Item -LiteralPath $wim).Length -gt 4000MB) {
        Write-Log '    O install.wim tem mais de 4 GB (limite do FAT32): dividindo em partes .swm...'
        Set-Progresso 'Dividindo e copiando a imagem do Windows...' 50
        $cod = Invoke-Comando dism.exe @('/Split-Image', "/ImageFile:$wim", "/SWMFile:$(Join-Path $destino 'sources\install.swm')", '/FileSize:3800')
        if ($cod -ne 0) { throw "O DISM não conseguiu dividir a imagem (código $cod)." }
    } else {
        Set-Progresso 'Copiando a imagem do Windows...' 50
        Copy-Item -LiteralPath $wim -Destination (Join-Path $destino 'sources\install.wim') -Force -ErrorAction Stop
    }
    # Setor de boot para PCs antigos (BIOS/Legacy). PCs novos (UEFI) não precisam.
    $bootsect = Join-Path $PastaIso 'boot\bootsect.exe'
    if (Test-Path -LiteralPath $bootsect) { [void](Invoke-Comando $bootsect @('/nt60', "${letra}:", '/mbr') -Silencioso) }
    Write-Log "Pendrive bootável pronto em $destino."
    return $destino
}

# ---------------- Arquivo de respostas (autounattend.xml) ----------------
function New-Autounattend {
    param([bool]$PularRequisitos, [string]$ContaLocal, [bool]$ProgramasPrimeiroLogin = $false)
    $ns = 'xmlns="urn:schemas-microsoft-com:unattend" xmlns:wcm="http://schemas.microsoft.com/WMIConfig/2002/State"'
    $comp = 'publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS"'
    $sb = New-Object Text.StringBuilder
    [void]$sb.AppendLine('<?xml version="1.0" encoding="utf-8"?>')
    [void]$sb.AppendLine("<!-- Gerado pelo EJC Toolbox (EJC INFORMÁTICA) -->")
    [void]$sb.AppendLine("<unattend $ns>")
    if ($PularRequisitos) {
        [void]$sb.AppendLine('  <settings pass="windowsPE">')
        foreach ($arq in 'amd64', 'arm64') {
            [void]$sb.AppendLine("    <component name=`"Microsoft-Windows-Setup`" processorArchitecture=`"$arq`" $comp>")
            [void]$sb.AppendLine('      <RunSynchronous>')
            $o = 0
            foreach ($v in 'BypassTPMCheck', 'BypassSecureBootCheck', 'BypassRAMCheck', 'BypassCPUCheck', 'BypassStorageCheck') {
                $o++
                [void]$sb.AppendLine("        <RunSynchronousCommand wcm:action=`"add`"><Order>$o</Order><Path>reg add HKLM\SYSTEM\Setup\LabConfig /v $v /t REG_DWORD /d 1 /f</Path></RunSynchronousCommand>")
            }
            [void]$sb.AppendLine('      </RunSynchronous>')
            [void]$sb.AppendLine('    </component>')
        }
        [void]$sb.AppendLine('  </settings>')
    }
    if ($ContaLocal) {
        $nome = [Security.SecurityElement]::Escape($ContaLocal)
        [void]$sb.AppendLine('  <settings pass="specialize">')
        foreach ($arq in 'amd64', 'arm64') {
            [void]$sb.AppendLine("    <component name=`"Microsoft-Windows-Deployment`" processorArchitecture=`"$arq`" $comp>")
            [void]$sb.AppendLine('      <RunSynchronous>')
            [void]$sb.AppendLine('        <RunSynchronousCommand wcm:action="add"><Order>1</Order><Path>reg add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE /v BypassNRO /t REG_DWORD /d 1 /f</Path></RunSynchronousCommand>')
            [void]$sb.AppendLine('      </RunSynchronous>')
            [void]$sb.AppendLine('    </component>')
        }
        [void]$sb.AppendLine('  </settings>')
    }
    if ($ContaLocal -or $ProgramasPrimeiroLogin) {
        [void]$sb.AppendLine('  <settings pass="oobeSystem">')
        foreach ($arq in 'amd64', 'arm64') {
            [void]$sb.AppendLine("    <component name=`"Microsoft-Windows-Shell-Setup`" processorArchitecture=`"$arq`" $comp>")
            if ($ProgramasPrimeiroLogin) {
                # Roda no primeiro login, como administrador. O "start" solta o script para a área de trabalho abrir sem esperar.
                [void]$sb.AppendLine('      <FirstLogonCommands>')
                [void]$sb.AppendLine('        <SynchronousCommand wcm:action="add"><Order>1</Order>')
                [void]$sb.AppendLine('          <CommandLine>cmd.exe /c start "EJC Toolbox" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%WINDIR%\Setup\Scripts\EJC-Programas.ps1"</CommandLine>')
                [void]$sb.AppendLine('          <Description>EJC Toolbox - instalar os programas escolhidos</Description>')
                [void]$sb.AppendLine('        </SynchronousCommand>')
                [void]$sb.AppendLine('      </FirstLogonCommands>')
            }
            if ($ContaLocal) {
                $nome = [Security.SecurityElement]::Escape($ContaLocal)
                [void]$sb.AppendLine('      <OOBE><HideOnlineAccountScreens>true</HideOnlineAccountScreens></OOBE>')
                [void]$sb.AppendLine('      <UserAccounts><LocalAccounts><LocalAccount wcm:action="add">')
                [void]$sb.AppendLine("        <Name>$nome</Name><DisplayName>$nome</DisplayName><Group>Administrators</Group>")
                [void]$sb.AppendLine('        <Password><Value></Value><PlainText>true</PlainText></Password>')
                [void]$sb.AppendLine('      </LocalAccount></LocalAccounts></UserAccounts>')
            }
            [void]$sb.AppendLine('    </component>')
        }
        [void]$sb.AppendLine('  </settings>')
    }
    [void]$sb.AppendLine('</unattend>')
    return $sb.ToString()
}

# ---------------- Programas instalados no primeiro login ----------------
# Gera o script que vai dentro da imagem (C:\Windows\Setup\Scripts\EJC-Programas.ps1).
# Cada item de $Programas é "fonte|id|nome" (ex.: "winget|Google.Chrome|Google Chrome").
function New-ScriptProgramas {
    param([string[]]$Programas)
    $linhas = foreach ($p in $Programas) {
        $f, $id, $nome = $p -split '\|', 3
        "    ,@('{0}', '{1}', '{2}')" -f $f.Replace("'", "''"), $id.Replace("'", "''"), $nome.Replace("'", "''")
    }
    $lista = "`$programas = @(`r`n" + ($linhas -join "`r`n") + "`r`n)"
    $corpo = @'
# EJC Toolbox - instala os programas escolhidos no primeiro login depois da instalação do Windows.
# Gerado pelo EJC Toolbox (EJC INFORMÁTICA). Usa o winget, que baixa do site oficial de cada fabricante.
param([switch]$Simular)
$ErrorActionPreference = 'Continue'
try { $Host.UI.RawUI.WindowTitle = 'EJC Toolbox - instalando programas' } catch { }
$pasta = Join-Path $env:ProgramData 'EJC-Toolbox'
New-Item -ItemType Directory -Path $pasta -Force | Out-Null
$log = Join-Path $pasta 'programas-primeiro-login.log'
function Log([string]$t, [string]$cor = 'Gray') {
    $l = '{0:dd/MM/yyyy HH:mm:ss}  {1}' -f (Get-Date), $t
    Write-Host $t -ForegroundColor $cor
    Add-Content -LiteralPath $log -Value $l -Encoding UTF8
}

# Precisa ser administrador (os programas são instalados para todos os usuários)
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin -and -not $Simular) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

#LISTA#

Write-Host ''
Write-Host '  EJC Toolbox - instalando os seus programas' -ForegroundColor Cyan
Write-Host '  Pode usar o PC normalmente. Não desligue até esta janela dizer que terminou.' -ForegroundColor Cyan
Write-Host ''
Log ("Início. {0} programa(s) na lista." -f $programas.Count)

# 1. Esperar a internet (até 30 minutos)
$limite = (Get-Date).AddMinutes(30); $avisou = $false
while ($true) {
    $ok = $false
    try { $r = Invoke-WebRequest -Uri 'https://cdn.winget.microsoft.com/cache/source.msix' -Method Head -UseBasicParsing -TimeoutSec 15; $ok = $r.StatusCode -lt 400 } catch { }
    if ($ok) { break }
    if ((Get-Date) -gt $limite) { Log 'Sem internet depois de 30 minutos. Instale os programas depois pelo EJC Toolbox.' 'Red'; Read-Host 'Aperte Enter para fechar'; exit 1 }
    if (-not $avisou) { Log 'Esperando a internet... (conecte o cabo ou o Wi-Fi)' 'Yellow'; $avisou = $true }
    Start-Sleep -Seconds 10
}
Log 'Internet OK.'

# 2. Esperar o winget ficar pronto (o Windows registra o "Instalador de Aplicativo" nos primeiros minutos)
function Find-Winget {
    $c = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    $p = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
    if (Test-Path -LiteralPath $p) { return $p }
    return $null
}
$winget = Find-Winget
$limite = (Get-Date).AddMinutes(20); $tentouRegistrar = $false
while (-not $winget) {
    if (-not $tentouRegistrar) {
        Log 'Esperando o winget (Instalador de Aplicativo) ficar pronto...' 'Yellow'
        try { Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop } catch { }
        $tentouRegistrar = $true
    }
    if ((Get-Date) -gt $limite) { Log 'O winget não ficou pronto em 20 minutos. Atualize o "Instalador de Aplicativo" na Microsoft Store e instale os programas pelo EJC Toolbox.' 'Red'; Read-Host 'Aperte Enter para fechar'; exit 1 }
    Start-Sleep -Seconds 15
    $winget = Find-Winget
}
Log "winget encontrado: $winget"
& $winget source update --disable-interactivity 2>&1 | Out-Null

# 3. Instalar um por um (com uma segunda tentativa)
$okCodigos = @(0, -1978335189, -1978335135)   # 0 / nada novo / já instalado
$falhas = @()
$n = 0
foreach ($p in $programas) {
    $n++
    $fonte, $id, $nome = $p
    Log ("[{0}/{1}] {2}..." -f $n, $programas.Count, $nome) 'White'
    $args1 = @('install', '--id', $id, '--exact', '--source', $fonte, '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
    if ($fonte -eq 'winget') { $args1 += @('--silent', '--scope', 'machine') }
    if ($Simular) { $args1 = @('show', '--id', $id, '--exact', '--source', $fonte, '--accept-source-agreements', '--disable-interactivity') }
    $cod = $null
    foreach ($tentativa in 1, 2) {
        & $winget @args1 2>&1 | Out-Null
        $cod = $LASTEXITCODE
        # Alguns pacotes não aceitam "--scope machine": tenta de novo sem ele
        if ($cod -notin $okCodigos -and $args1 -contains '--scope') { $args1 = @($args1 | Where-Object { $_ -ne '--scope' -and $_ -ne 'machine' }); continue }
        if ($cod -in $okCodigos) { break }
        Start-Sleep -Seconds 20
    }
    if ($cod -in $okCodigos) { Log "    OK" 'Green' }
    else { Log ("    Não deu certo (código {0}: 0x{1:X8})" -f $cod, $cod) 'Red'; $falhas += $nome }
}

Write-Host ''
if ($falhas.Count) {
    Log ("Terminou. {0} de {1} instalados. Não instalados: {2}" -f ($programas.Count - $falhas.Count), $programas.Count, ($falhas -join ', ')) 'Yellow'
    Log 'Tente instalar esses de novo pelo EJC Toolbox (aba Instalar programas).' 'Yellow'
} else {
    Log ("Terminou. Todos os {0} programas foram instalados." -f $programas.Count) 'Green'
}
Write-Host "Registro completo em $log"
Read-Host 'Aperte Enter para fechar'
'@
    return $corpo.Replace('#LISTA#', $lista)
}

# ---------------- Registro da imagem (offline) ----------------
function Mount-ColmeiasImagem {
    param([string]$Montagem)
    $cfg = Join-Path $Montagem 'Windows\System32\config'
    $mapa = @{ EJC_SOFT = Join-Path $cfg 'SOFTWARE'; EJC_SYS = Join-Path $cfg 'SYSTEM'
               EJC_USER = Join-Path $Montagem 'Users\Default\NTUSER.DAT'; EJC_DEF = Join-Path $cfg 'DEFAULT' }
    foreach ($k in $script:ColmeiasEJC) {
        & reg.exe load "HKLM\$k" $mapa[$k] 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Não foi possível abrir o registro da imagem ($k)." }
    }
}

function Dismount-ColmeiasImagem {
    [gc]::Collect(); [gc]::WaitForPendingFinalizers()
    foreach ($k in $script:ColmeiasEJC) {
        if (-not (Test-Path -LiteralPath "Registry::HKEY_LOCAL_MACHINE\$k")) { continue }
        for ($i = 0; $i -lt 5; $i++) {
            & reg.exe unload "HKLM\$k" 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) { break }
            Start-Sleep -Seconds 2; [gc]::Collect()
        }
    }
}

# Converte um caminho do PC ligado para o caminho equivalente no registro da imagem
function ConvertTo-CaminhoImagem {
    param([string]$Caminho)
    switch -Regex ($Caminho) {
        '^HKLM:\\SOFTWARE\\(.*)$'                              { return "HKLM\EJC_SOFT\$($Matches[1])" }
        '^HKLM:\\SYSTEM\\CurrentControlSet\\(.*)$'             { return "HKLM\EJC_SYS\ControlSet001\$($Matches[1])" }
        '^HKCU:\\(.*)$'                                        { return "HKLM\EJC_USER\$($Matches[1])" }
        '^Registry::HKEY_USERS\\\.DEFAULT\\(.*)$'              { return "HKLM\EJC_DEF\$($Matches[1])" }
    }
    return $null
}

function Set-RegImagem {
    param([string]$Chave, [string]$Nome, $Valor, [string]$Tipo)
    $t = switch ($Tipo) { 'String' { 'REG_SZ' } 'Binary' { 'REG_BINARY' } 'QWord' { 'REG_QWORD' } default { 'REG_DWORD' } }
    $d = if ($Tipo -eq 'Binary') { ($Valor -replace '[ ,]', '') } else { [string]$Valor }
    & reg.exe add $Chave /v $Nome /t $t /d $d /f 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Log "    Aviso: não gravou $Chave\$Nome" }
}

function Set-TweaksImagem {
    $tweaks = @($script:Tweaks | Where-Object { $_.Imagem -and $_.Nivel -eq 'Recomendado' })
    foreach ($t in $tweaks) {
        Write-Log "    $($t.Nome)"
        foreach ($r in $t.Reg) {
            $c = ConvertTo-CaminhoImagem $r.C
            if ($c) { Set-RegImagem $c $r.N $r.V $r.T }
        }
        foreach ($s in $t.Svc) {
            $n = switch ($s.I) { 'Automatic' { 2 } 'Manual' { 3 } default { 4 } }
            Set-RegImagem "HKLM\EJC_SYS\ControlSet001\Services\$($s.N)" 'Start' $n 'DWord'
        }
    }
}

# ---------------- Processo completo ----------------
function New-IsoPersonalizada {
    param(
        [Parameter(Mandatory)][string]$Iso,
        [Parameter(Mandatory)][int]$Indice,
        [Parameter(Mandatory)][string]$PastaTrabalho,
        [string[]]$RemoverApps = @(),
        [string[]]$Programas = @(),
        [bool]$AplicarTweaks = $false,
        [string]$ContaLocal = '',
        [bool]$PularRequisitos = $false,
        [string]$SaidaIso = '',
        [int]$DiscoUsb = -1,
        [switch]$PermitirVirtual
    )
    if ($PastaTrabalho -match '\s') { throw 'A pasta de trabalho não pode ter espaços no caminho (exemplo: C:\EJC-ISO).' }
    if (-not $SaidaIso -and $DiscoUsb -lt 0) { throw 'Escolha gerar um arquivo .iso, gravar num pendrive, ou os dois.' }
    $letraTrab = (Split-Path -Qualifier $PastaTrabalho).TrimEnd(':')
    $livre = (Get-PSDrive -Name $letraTrab).Free
    if ($livre -lt 25GB) { throw ('A unidade {0}: precisa de pelo menos 25 GB livres (tem {1:N0} GB).' -f $letraTrab, ($livre / 1GB)) }

    $pIso = Join-Path $PastaTrabalho 'iso'
    $pMontagem = Join-Path $PastaTrabalho 'montagem'
    $pTemp = Join-Path $PastaTrabalho 'temp'
    $wimTemp = Join-Path $pTemp 'install.wim'
    $montado = $false
    $inicio = Get-Date
    Write-Log '========== CRIADOR DE ISO DO WINDOWS 11 =========='
    try {
        # Sobras de uma execução anterior que deu errado
        foreach ($m in @(Get-WindowsImage -Mounted -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $pMontagem })) {
            Write-Log 'Desmontando uma imagem que ficou aberta da última vez...'
            Dismount-WindowsImage -Path $pMontagem -Discard -ErrorAction SilentlyContinue | Out-Null
        }
        Dismount-ColmeiasImagem
        foreach ($p in $pIso, $pMontagem, $pTemp) {
            if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction Stop }
            New-Item -ItemType Directory -Path $p -Force | Out-Null
        }

        # 1. Copiar a ISO
        Set-Progresso 'Etapa 1 de 6: copiando os arquivos da ISO...' 2
        $info = Open-IsoWindows $Iso
        $ed = $info.Edicoes | Where-Object { $_.Indice -eq $Indice }
        if (-not $ed) { throw "A edição $Indice não existe nesta ISO." }
        Write-Log "Edição escolhida: $($ed.Texto)"
        Write-Log 'Copiando os arquivos da ISO...'
        & robocopy.exe $info.Raiz $pIso /E /XF install.wim install.esd /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "Falha ao copiar os arquivos da ISO (robocopy código $LASTEXITCODE)." }
        & attrib.exe -r "$pIso\*" /s /d | Out-Null

        # 2. Separar só a edição escolhida
        Set-Progresso 'Etapa 2 de 6: separando a edição escolhida (5 a 15 minutos)...' 10
        Write-Log 'Separando a edição escolhida da imagem (5 a 15 minutos)...'
        Export-WindowsImage -SourceImagePath $info.Install -SourceIndex $Indice -DestinationImagePath $wimTemp -CompressionType Max -ErrorAction Stop | Out-Null
        Close-IsoWindows $Iso

        # 3. Abrir a imagem
        Set-Progresso 'Etapa 3 de 6: abrindo a imagem do Windows...' 30
        Write-Log 'Abrindo a imagem do Windows para personalizar...'
        Mount-WindowsImage -ImagePath $wimTemp -Index 1 -Path $pMontagem -ErrorAction Stop | Out-Null
        $montado = $true

        # 4. Personalizar
        Set-Progresso 'Etapa 4 de 6: personalizando...' 45
        if ($RemoverApps.Count) {
            Write-Log 'Removendo apps de fábrica da imagem...'
            $prov = @(Get-AppxProvisionedPackage -Path $pMontagem -ErrorAction Stop)
            foreach ($padrao in $RemoverApps) {
                foreach ($p in @($prov | Where-Object { $_.DisplayName -like $padrao })) {
                    if (Test-AppProtegido $p.DisplayName) { Write-Log "    Fica (protegido: Store, winget e bibliotecas): $($p.DisplayName)"; continue }
                    try {
                        Remove-AppxProvisionedPackage -Path $pMontagem -PackageName $p.PackageName -ErrorAction Stop | Out-Null
                        Write-Log "    Removido: $($p.DisplayName)"
                    } catch { Write-Log "    Não removido: $($p.DisplayName) ($($_.Exception.Message))" }
                }
            }
        }
        if ($Programas.Count) {
            # Script que instala os programas pelo winget no primeiro login (chamado pelo autounattend.xml)
            $pScripts = Join-Path $pMontagem 'Windows\Setup\Scripts'
            New-Item -ItemType Directory -Path $pScripts -Force | Out-Null
            [IO.File]::WriteAllText((Join-Path $pScripts 'EJC-Programas.ps1'), (New-ScriptProgramas $Programas), (New-Object Text.UTF8Encoding $true))
            Write-Log ('{0} programa(s) serão instalados pelo winget no primeiro login: {1}' -f $Programas.Count, (($Programas | ForEach-Object { ($_ -split '\|', 3)[2] }) -join ', '))
        }
        if ($AplicarTweaks -or $ContaLocal) {
            Mount-ColmeiasImagem $pMontagem
            try {
                if ($AplicarTweaks) { Write-Log 'Aplicando os tweaks recomendados na imagem:'; Set-TweaksImagem }
                if ($ContaLocal) { Set-RegImagem 'HKLM\EJC_SOFT\Microsoft\Windows\CurrentVersion\OOBE' 'BypassNRO' 1 'DWord' }
            } finally { Dismount-ColmeiasImagem }
        }

        # 5. Salvar e compactar a imagem
        Set-Progresso 'Etapa 5 de 6: salvando a imagem (5 a 15 minutos)...' 55
        Write-Log 'Salvando a imagem personalizada...'
        Dismount-WindowsImage -Path $pMontagem -Save -ErrorAction Stop | Out-Null
        $montado = $false
        Write-Log 'Compactando a imagem...'
        Export-WindowsImage -SourceImagePath $wimTemp -SourceIndex 1 -DestinationImagePath (Join-Path $pIso 'sources\install.wim') -CompressionType Max -ErrorAction Stop | Out-Null
        Remove-Item -LiteralPath $pTemp -Recurse -Force -ErrorAction SilentlyContinue

        $xml = Join-Path $pIso 'autounattend.xml'
        if ($PularRequisitos -or $ContaLocal -or $Programas.Count) {
            [IO.File]::WriteAllText($xml, (New-Autounattend $PularRequisitos $ContaLocal ([bool]$Programas.Count)), (New-Object Text.UTF8Encoding $false))
            Write-Log 'Arquivo de respostas autounattend.xml criado.'
        }

        # 6. Gerar a saída
        $resultado = @()
        if ($SaidaIso) {
            Set-Progresso 'Etapa 6 de 6: gerando o arquivo .iso...' 75
            $osc = Find-Oscdimg
            if (-not $osc) { $osc = Install-Oscdimg }
            $isoTemp = Join-Path $PastaTrabalho 'EJC-Windows11.iso'
            Write-Log 'Gerando o arquivo .iso (boot UEFI e BIOS)...'
            $boot = '-bootdata:2#p0,e,b{0}#pEF,e,b{1}' -f (Join-Path $pIso 'boot\etfsboot.com'), (Join-Path $pIso 'efi\microsoft\boot\efisys.bin')
            $cod = Invoke-Comando $osc @('-m', '-o', '-u2', '-udfver102', '-lEJC_WIN11', $boot, $pIso, $isoTemp)
            if ($cod -ne 0 -or -not (Test-Path -LiteralPath $isoTemp)) { throw "O oscdimg não conseguiu gerar a ISO (código $cod)." }
            Move-Item -LiteralPath $isoTemp -Destination $SaidaIso -Force
            Write-Log "ISO pronta: $SaidaIso ($([math]::Round((Get-Item -LiteralPath $SaidaIso).Length / 1GB, 2)) GB)"
            $resultado += $SaidaIso
        }
        if ($DiscoUsb -ge 0) {
            Set-Progresso 'Etapa 6 de 6: gravando o pendrive...' 85
            $resultado += Write-PendriveWindows -Disco $DiscoUsb -PastaIso $pIso -PermitirVirtual:$PermitirVirtual
        }
        Write-Log ('Tudo pronto em {0:N0} minutos.' -f ((Get-Date) - $inicio).TotalMinutes)
        Set-Progresso '' 100
        return $resultado
    } finally {
        if ($montado) {
            Write-Log 'Desfazendo a montagem da imagem...'
            Dismount-ColmeiasImagem
            Dismount-WindowsImage -Path $pMontagem -Discard -ErrorAction SilentlyContinue | Out-Null
        }
        Close-IsoWindows $Iso
    }
}

function Remove-PastaTrabalhoIso {
    param([string]$PastaTrabalho)
    foreach ($p in 'iso', 'montagem', 'temp') {
        $c = Join-Path $PastaTrabalho $p
        if (Test-Path -LiteralPath $c) { Remove-Item -LiteralPath $c -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
