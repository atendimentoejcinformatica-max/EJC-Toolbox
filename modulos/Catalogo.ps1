# EJC Toolbox - aba Instalar
# Catálogo de programas gratuitos. Tudo é instalado pelo winget, o instalador oficial da Microsoft,
# que baixa do site do fabricante e confere o SHA256 de cada instalador.
# Fonte: 'winget' (repositório da comunidade, revisado pela Microsoft) ou 'msstore' (Microsoft Store).

$script:Catalogo = @(
    # Categoria, Nome, Id do winget, Fonte, Descrição
    ,@('Navegadores', 'Google Chrome', 'Google.Chrome', 'winget', 'Navegador do Google.')
    ,@('Navegadores', 'Firefox', 'Mozilla.Firefox', 'winget', 'Navegador da Mozilla, focado em privacidade.')
    ,@('Navegadores', 'Brave', 'Brave.Brave', 'winget', 'Navegador com bloqueio de anúncios.')
    ,@('Navegadores', 'Opera', 'Opera.Opera', 'winget', 'Navegador com VPN gratuita embutida.')

    ,@('Comunicação', 'WhatsApp', '9NKSQGP7F2NH', 'msstore', 'WhatsApp para computador (Microsoft Store).')
    ,@('Comunicação', 'Telegram', 'Telegram.TelegramDesktop', 'winget', 'Mensagens do Telegram no PC.')
    ,@('Comunicação', 'Discord', 'Discord.Discord', 'winget', 'Chat de voz e texto.')
    ,@('Comunicação', 'Zoom', 'Zoom.Zoom', 'winget', 'Reuniões por vídeo.')

    ,@('Escritório e PDF', 'LibreOffice', 'TheDocumentFoundation.LibreOffice', 'winget', 'Pacote de escritório gratuito (texto, planilha, apresentação).')
    ,@('Escritório e PDF', 'ONLYOFFICE', 'ONLYOFFICE.DesktopEditors', 'winget', 'Escritório gratuito com visual parecido com o Office.')
    ,@('Escritório e PDF', 'Adobe Acrobat Reader', 'Adobe.Acrobat.Reader.64-bit', 'winget', 'Leitor de PDF da Adobe.')
    ,@('Escritório e PDF', 'SumatraPDF', 'SumatraPDF.SumatraPDF', 'winget', 'Leitor de PDF bem leve.')
    ,@('Escritório e PDF', 'Notepad++', 'Notepad++.Notepad++', 'winget', 'Bloco de notas avançado.')

    ,@('Compactadores', '7-Zip', '7zip.7zip', 'winget', 'Abre e cria ZIP, RAR, 7Z e outros.')
    ,@('Compactadores', 'PeaZip', 'Giorgiotani.Peazip', 'winget', 'Compactador com visual mais amigável.')

    ,@('Multimídia', 'VLC', 'VideoLAN.VLC', 'winget', 'Toca qualquer vídeo e música.')
    ,@('Multimídia', 'Spotify', '9NCBCSZSJRSB', 'msstore', 'Música e podcasts (Microsoft Store).')
    ,@('Multimídia', 'OBS Studio', 'OBSProject.OBSStudio', 'winget', 'Grava a tela e faz lives.')
    ,@('Multimídia', 'Audacity', 'Audacity.Audacity', 'winget', 'Grava e edita áudio.')
    ,@('Multimídia', 'GIMP', 'GIMP.GIMP.3', 'winget', 'Editor de imagens.')
    ,@('Multimídia', 'HandBrake', 'HandBrake.HandBrake', 'winget', 'Converte e diminui o tamanho de vídeos.')
    ,@('Multimídia', 'Kdenlive', 'KDE.Kdenlive', 'winget', 'Editor de vídeo.')
    ,@('Multimídia', 'ShareX', 'ShareX.ShareX', 'winget', 'Captura de tela e gravação em GIF.')

    ,@('Utilitários', 'PowerToys', 'Microsoft.PowerToys', 'winget', 'Ferramentas extras da Microsoft para o Windows.')
    ,@('Utilitários', 'Everything', 'voidtools.Everything', 'winget', 'Acha qualquer arquivo na hora.')
    ,@('Utilitários', 'WizTree', 'AntibodySoftware.WizTree', 'winget', 'Mostra o que está ocupando o disco.')
    ,@('Utilitários', 'CPU-Z', 'CPUID.CPU-Z', 'winget', 'Informações do processador, memória e placa-mãe.')
    ,@('Utilitários', 'GPU-Z', 'TechPowerUp.GPU-Z', 'winget', 'Informações da placa de vídeo.')
    ,@('Utilitários', 'HWiNFO', 'REALiX.HWiNFO', 'winget', 'Temperaturas e sensores de todo o PC.')
    ,@('Utilitários', 'CrystalDiskInfo', 'CrystalDewWorld.CrystalDiskInfo', 'winget', 'Saúde do HD e do SSD.')
    ,@('Utilitários', 'CrystalDiskMark', 'CrystalDewWorld.CrystalDiskMark', 'winget', 'Testa a velocidade do HD e do SSD.')
    ,@('Utilitários', 'Revo Uninstaller', 'RevoUninstaller.RevoUninstaller', 'winget', 'Desinstala programas e limpa as sobras.')
    ,@('Utilitários', 'BleachBit', 'BleachBit.BleachBit', 'winget', 'Limpeza de arquivos temporários.')

    ,@('Pendrive e manutenção', 'Rufus', 'Rufus.Rufus', 'winget', 'Cria pendrive bootável.')
    ,@('Pendrive e manutenção', 'Ventoy', 'Ventoy.Ventoy', 'winget', 'Vários ISOs num pendrive só.')
    ,@('Pendrive e manutenção', 'Malwarebytes', 'Malwarebytes.Malwarebytes', 'winget', 'Procura e remove vírus e programas maliciosos.')

    ,@('Acesso remoto', 'AnyDesk', 'AnyDesk.AnyDesk', 'winget', 'Acesso remoto para suporte.')
    ,@('Acesso remoto', 'TeamViewer', 'TeamViewer.TeamViewer', 'winget', 'Acesso remoto para suporte.')

    ,@('Senhas', 'Bitwarden', 'Bitwarden.Bitwarden', 'winget', 'Gerenciador de senhas na nuvem.')
    ,@('Senhas', 'KeePassXC', 'KeePassXCTeam.KeePassXC', 'winget', 'Gerenciador de senhas offline.')

    ,@('Jogos', 'Steam', 'Valve.Steam', 'winget', 'Loja e biblioteca de jogos.')
    ,@('Jogos', 'Epic Games', 'EpicGames.EpicGamesLauncher', 'winget', 'Loja da Epic (jogos grátis toda semana).')
    ,@('Jogos', 'GOG Galaxy', 'GOG.Galaxy', 'winget', 'Loja de jogos sem DRM.')

    ,@('Para técnicos', 'VS Code', 'Microsoft.VisualStudioCode', 'winget', 'Editor de código.')
    ,@('Para técnicos', 'Git', 'Git.Git', 'winget', 'Controle de versões.')
    ,@('Para técnicos', 'Python 3.13', 'Python.Python.3.13', 'winget', 'Linguagem de programação Python.')
    ,@('Para técnicos', 'Windows Terminal', 'Microsoft.WindowsTerminal', 'winget', 'Terminal moderno com abas.')
    ,@('Para técnicos', 'PowerShell 7', 'Microsoft.PowerShell', 'winget', 'Versão nova do PowerShell.')

    ,@('Bibliotecas', 'Visual C++ 2015-2022 (64 bits)', 'Microsoft.VCRedist.2015+.x64', 'winget', 'Pedido por muitos jogos e programas.')
    ,@('Bibliotecas', 'Visual C++ 2015-2022 (32 bits)', 'Microsoft.VCRedist.2015+.x86', 'winget', 'Pedido por programas mais antigos.')
    ,@('Bibliotecas', '.NET Desktop 8', 'Microsoft.DotNet.DesktopRuntime.8', 'winget', 'Pedido por vários programas modernos.')
    ,@('Bibliotecas', 'Java (Temurin 21)', 'EclipseAdoptium.Temurin.21.JRE', 'winget', 'Java gratuito, para programas que pedem Java.')
    ,@('Bibliotecas', 'DirectX (pacote antigo)', 'Microsoft.DirectX', 'winget', 'Bibliotecas do DirectX 9 que jogos antigos pedem.')
) | ForEach-Object {
    [pscustomobject]@{ Cat = $_[0]; Nome = $_[1]; Id = $_[2]; Fonte = $_[3]; Desc = $_[4] }
}

function Test-Winget {
    return [bool](Get-Command winget.exe -ErrorAction SilentlyContinue)
}

# Lista os Ids instalados (usa "winget export", que devolve uma lista organizada).
function Get-IdsInstalados {
    $tmp = Join-Path $env:TEMP ('ejc-winget-{0}.json' -f [guid]::NewGuid().ToString('N'))
    $ids = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    try {
        & winget.exe export -o $tmp --accept-source-agreements --include-versions --disable-interactivity 2>&1 | Out-Null
        if (Test-Path -LiteralPath $tmp) {
            $j = Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($s in $j.Sources) { foreach ($p in $s.Packages) { [void]$ids.Add($p.PackageIdentifier) } }
        }
    } catch { } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    return ,$ids
}

# Códigos do winget que não são erro de verdade
$script:CodigosWingetOk = @(0, -1978335189, -1978335135, -1978335215)  # 0x8A15002B nada novo / 0x8A150061 já instalado / 0x8A150011 sem atualização

function Install-Programas {
    param([object[]]$Itens)
    $erros = @()
    $n = 0
    foreach ($p in $Itens) {
        $n++
        Set-Progresso ("Instalando {0} ({1} de {2})" -f $p.Nome, $n, $Itens.Count) ([int](100 * ($n - 1) / $Itens.Count))
        Write-Log "Instalando $($p.Nome)..."
        $arg = @('install', '--id', $p.Id, '--exact', '--source', $p.Fonte, '--silent',
                 '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
        # Prefere instalar para todos os usuários do PC: assim o programa também pode ser desinstalado por aqui
        $cod = if ($p.Fonte -eq 'winget') { Invoke-Comando winget.exe ($arg + @('--scope', 'machine')) } else { -1 }
        if ($script:CodigosWingetOk -notcontains $cod) {
            if ($p.Fonte -eq 'winget') { Write-Log '    Este programa não tem instalador para todos os usuários; instalando só para você...' }
            $cod = Invoke-Comando winget.exe $arg
        }
        if ($script:CodigosWingetOk -contains $cod) { Write-Log "    $($p.Nome): OK" }
        else { Write-Log ("    $($p.Nome): ERRO (código {0})" -f $cod); $erros += $p.Nome }
    }
    Set-Progresso '' 100
    return $erros
}

function Uninstall-Programas {
    param([object[]]$Itens)
    $erros = @()
    $n = 0
    foreach ($p in $Itens) {
        $n++
        Set-Progresso ("Desinstalando {0} ({1} de {2})" -f $p.Nome, $n, $Itens.Count) ([int](100 * ($n - 1) / $Itens.Count))
        Write-Log "Desinstalando $($p.Nome)..."
        $cod = Invoke-Comando winget.exe @('uninstall', '--id', $p.Id, '--exact', '--silent', '--accept-source-agreements', '--disable-interactivity')
        if ($cod -eq 0) { Write-Log "    $($p.Nome): OK" }
        elseif ($cod -eq -1978335107) {
            Write-Log "    $($p.Nome) foi instalado só para o seu usuário: desinstale em Configurações > Aplicativos > Aplicativos instalados."
            $erros += $p.Nome
        }
        else { Write-Log ("    $($p.Nome): não foi desinstalado (código {0})" -f $cod); $erros += $p.Nome }
    }
    Set-Progresso '' 100
    return $erros
}

function Update-TodosProgramas {
    Set-Progresso 'Atualizando todos os programas (pode demorar)...'
    Write-Log 'Atualizando todos os programas que o winget conhece...'
    $cod = Invoke-Comando winget.exe @('upgrade', '--all', '--silent',
                                       '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
    Write-Log ("Atualização terminada (código {0})." -f $cod)
    Set-Progresso '' 100
    return $cod
}
