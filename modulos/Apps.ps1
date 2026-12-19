# EJC Toolbox - aba Remover apps (AppX)
# Só aparecem aqui os apps desta lista que estiverem instalados. Ficam SEMPRE protegidos (não estão na lista):
# - Bloco de Notas, Paint, Ferramenta de Captura, Calculadora e Fotos (escolha do dono do canal);
# - Microsoft Store e Instalador de Aplicativo (sem eles não dá para reinstalar nada, nem usar a aba Instalar);
# - Segurança do Windows, extensões de vídeo e imagem (HEVC, HEIF, VP9, WebP...) e as bibliotecas do sistema.
# Programas de outros fabricantes (WhatsApp, drivers etc.) nunca aparecem aqui.
# Qualquer app removido pode ser instalado de novo pela Microsoft Store.

$script:AppsFabrica = @(
    # Nome do pacote (aceita *), Nome em português, Recomendado?, Descrição
    ,@('Microsoft.BingNews', 'Notícias', $true, 'Notícias do Microsoft Start.')
    ,@('Microsoft.BingWeather', 'Clima', $true, 'Previsão do tempo.')
    ,@('Microsoft.BingSearch', 'Pesquisa do Bing', $true, 'Integração da pesquisa do Bing.')
    ,@('Microsoft.GetHelp', 'Obter Ajuda', $true, 'App de ajuda da Microsoft.')
    ,@('Microsoft.Getstarted', 'Dicas', $true, 'Dicas do Windows.')
    ,@('Microsoft.MicrosoftSolitaireCollection', 'Paciência (Solitaire)', $true, 'Jogos de cartas com propaganda.')
    ,@('Microsoft.MicrosoftOfficeHub', 'Microsoft 365 (Office)', $true, 'Atalho para o Office online e propaganda do Microsoft 365. Não é o Office instalado.')
    ,@('Microsoft.Office.OneNote', 'OneNote (versão da Store)', $false, 'Bloco de anotações.')
    ,@('Microsoft.People', 'Pessoas', $true, 'Contatos.')
    ,@('Microsoft.PowerAutomateDesktop', 'Power Automate', $true, 'Automação de tarefas (uso profissional).')
    ,@('Microsoft.Todos', 'Microsoft To Do', $true, 'Lista de tarefas.')
    ,@('Microsoft.WindowsFeedbackHub', 'Hub de Comentários', $true, 'Enviar opinião para a Microsoft.')
    ,@('Microsoft.WindowsMaps', 'Mapas', $true, 'Mapas do Windows.')
    ,@('Microsoft.ZuneVideo', 'Filmes e TV', $true, 'Player de vídeo antigo.')
    ,@('Microsoft.ZuneMusic', 'Media Player', $false, 'Player de música e vídeo do Windows.')
    ,@('Microsoft.YourPhone', 'Vincular ao Celular', $false, 'Liga o celular ao PC (mensagens, fotos).')
    ,@('MicrosoftWindows.CrossDevice', 'Experiência entre dispositivos', $false, 'Usado pelo Vincular ao Celular.')
    ,@('Microsoft.MicrosoftStickyNotes', 'Notas Autoadesivas', $false, 'Bilhetes na tela.')
    ,@('Microsoft.WindowsAlarms', 'Relógio', $false, 'Alarme, timer e cronômetro.')
    ,@('Microsoft.WindowsSoundRecorder', 'Gravador de Som', $false, 'Grava áudio do microfone.')
    ,@('Microsoft.Windows.DevHome', 'Dev Home', $true, 'Painel para programadores.')
    ,@('Clipchamp.Clipchamp', 'Clipchamp', $true, 'Editor de vídeo online da Microsoft.')
    ,@('Microsoft.549981C3F5F10', 'Cortana', $true, 'Assistente antiga, já desativada pela Microsoft.')
    ,@('Microsoft.Copilot', 'Copilot', $true, 'App do assistente de IA da Microsoft.')
    ,@('Microsoft.Windows.Ai.Copilot.Provider', 'Copilot (integração)', $true, 'Parte do Copilot integrada ao Windows.')
    ,@('MSTeams', 'Microsoft Teams', $true, 'Chat e reuniões do Teams.')
    ,@('MicrosoftTeams', 'Microsoft Teams (versão antiga)', $true, 'Chat do Teams.')
    ,@('Microsoft.OutlookForWindows', 'Outlook (novo)', $false, 'Novo app de e-mail.')
    ,@('microsoft.windowscommunicationsapps', 'Email e Calendário (antigo)', $true, 'App antigo de e-mail, já descontinuado.')
    ,@('Microsoft.SkypeApp', 'Skype', $true, 'Skype, já descontinuado.')
    ,@('Microsoft.MixedReality.Portal', 'Portal de Realidade Misturada', $true, 'Óculos de realidade virtual.')
    ,@('Microsoft.Microsoft3DViewer', 'Visualizador 3D', $true, 'Abre modelos 3D.')
    ,@('Microsoft.Print3D', 'Impressão 3D', $true, 'Impressão 3D.')
    ,@('Microsoft.Wallet', 'Carteira', $true, 'Carteira da Microsoft.')
    ,@('Microsoft.Messaging', 'Mensagens', $true, 'App antigo de mensagens.')
    ,@('Microsoft.OneConnect', 'Planos Móveis', $true, 'Planos de dados de celular.')
    ,@('MicrosoftCorporationII.MicrosoftFamily', 'Microsoft Family', $true, 'Controle dos pais.')
    ,@('MicrosoftCorporationII.QuickAssist', 'Assistência Rápida', $false, 'Acesso remoto da Microsoft (útil para suporte).')
    ,@('Microsoft.StartExperiencesApp', 'Experiências do Iniciar', $false, 'Conteúdo extra do menu Iniciar.')
    ,@('Microsoft.GamingApp', 'Xbox', $false, 'App do Xbox e do Game Pass.')
    ,@('Microsoft.XboxApp', 'Xbox Console Companion', $true, 'App antigo do Xbox.')
    ,@('Microsoft.XboxGamingOverlay', 'Xbox Game Bar', $false, 'Barra de jogos (Win+G): gravação, FPS, chat.')
    ,@('Microsoft.XboxSpeechToTextOverlay', 'Xbox: fala em texto', $false, 'Transcrição de voz nos jogos.')
    ,@('Microsoft.Xbox.TCUI', 'Xbox: interface', $false, 'Telas do Xbox usadas por alguns jogos.')
    ,@('Microsoft.XboxIdentityProvider', 'Xbox: login', $false, 'Login do Xbox. Jogos da Store e do Game Pass precisam dele.')
    ,@('Microsoft.Edge.GameAssist', 'Game Assist', $true, 'Navegador por cima dos jogos.')
    ,@('Microsoft.WindowsCamera', 'Câmera', $false, 'App da webcam. Chamadas no WhatsApp, Zoom e Teams continuam funcionando.')
    ,@('Microsoft.WindowsTerminal', 'Terminal', $false, 'Terminal com abas. O Prompt de Comando e o PowerShell continuam funcionando.')
    ,@('MicrosoftWindows.Client.WebExperience', 'Widgets (painel de notícias)', $false, 'Painel de notícias e clima da barra de tarefas.')
    ,@('Microsoft.MSPaint', 'Paint 3D', $true, 'Paint 3D, já descontinuado (o Paint normal continua).')
    ,@('Microsoft.Whiteboard', 'Whiteboard', $true, 'Quadro branco da Microsoft.')
    ,@('Microsoft.MicrosoftJournal', 'Journal', $true, 'Anotações com caneta.')
    ,@('7EE7776C.LinkedInforWindows', 'LinkedIn', $true, 'Rede social LinkedIn.')
    ,@('SpotifyAB.SpotifyMusic', 'Spotify (pré-instalado)', $false, 'Spotify que veio de fábrica.')
    ,@('Disney.37853FC22B2CE', 'Disney+', $true, 'Atalho do Disney+.')
    ,@('AmazonVideo.PrimeVideo', 'Prime Video', $true, 'Atalho do Prime Video.')
    ,@('*Netflix*', 'Netflix', $true, 'Atalho da Netflix.')
    ,@('BytedancePte.Ltd.TikTok', 'TikTok', $true, 'Atalho do TikTok.')
    ,@('*Facebook*', 'Facebook', $true, 'Atalho do Facebook.')
    ,@('*Instagram*', 'Instagram', $true, 'Atalho do Instagram.')
    ,@('*Twitter*', 'X (Twitter)', $true, 'Atalho do X.')
    ,@('king.com.*', 'Jogos da King (Candy Crush e outros)', $true, 'Jogos patrocinados.')
    ,@('*BubbleWitch*', 'Bubble Witch', $true, 'Jogo patrocinado.')
    ,@('*MarchofEmpires*', 'March of Empires', $true, 'Jogo patrocinado.')
    ,@('*HiddenCity*', 'Hidden City', $true, 'Jogo patrocinado.')
    ,@('*Duolingo*', 'Duolingo (pré-instalado)', $true, 'Atalho do Duolingo.')
) | ForEach-Object { [pscustomobject]@{ Padrao = $_[0]; Nome = $_[1]; Rec = $_[2]; Desc = $_[3] } }

# Trava de segurança: estes pacotes NUNCA são removidos, nem do PC nem da ISO, mesmo que algum padrão da lista os pegue.
# Sem a Store não dá para baixar de novo os apps removidos; sem o Instalador de Aplicativo não existe winget
# (e a instalação dos programas no primeiro login da ISO quebra). As bibliotecas abaixo são usadas por eles.
$script:AppsProtegidos = @(
    'Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp', 'Microsoft.DesktopAppInstaller',
    'Microsoft.VCLibs*', 'Microsoft.UI.Xaml*', 'Microsoft.NET.Native*', 'Microsoft.WindowsAppRuntime*',
    'Microsoft.Services.Store.Engagement', 'Microsoft.SecHealthUI', 'Microsoft.WindowsNotepad', 'Microsoft.Paint',
    'Microsoft.ScreenSketch', 'Microsoft.WindowsCalculator', 'Microsoft.Windows.Photos', 'Microsoft.*ImageExtension*',
    'Microsoft.*VideoExtension*'
)
function Test-AppProtegido([string]$Nome) {
    foreach ($p in $script:AppsProtegidos) { if ($Nome -like $p) { return $true } }
    return $false
}

# Devolve os apps da lista que estão instalados (para o usuário atual ou como "provisionado" para novos usuários)
function Get-AppsInstalados {
    # Se falhar, o erro sobe e aparece na tela (antes era escondido e a lista vinha vazia)
    $usuario = @(Get-AppxPackage -ErrorAction Stop)
    $prov = @()
    try { $prov = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop) } catch { }
    $res = foreach ($a in $script:AppsFabrica) {
        $u = @($usuario | Where-Object { $_.Name -like $a.Padrao })
        $p = @($prov | Where-Object { $_.DisplayName -like $a.Padrao })
        if ($u.Count -or $p.Count) {
            [pscustomobject]@{ Padrao = $a.Padrao; Nome = $a.Nome; Rec = $a.Rec; Desc = $a.Desc
                               NoUsuario = [bool]$u.Count; Provisionado = [bool]$p.Count }
        }
    }
    return @($res)
}

function Remove-AppsFabrica {
    param([string[]]$Padroes, [bool]$TodosUsuarios = $false, [bool]$PontoRestauracao = $true)
    Write-Log ('---------- REMOVENDO {0} APP(S) ----------' -f $Padroes.Count)
    if ($PontoRestauracao) { [void](New-PontoRestauracao 'EJC Toolbox - antes de remover apps') }
    $prov = @()
    if ($TodosUsuarios) { try { $prov = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop) } catch { } }
    $erros = 0; $n = 0
    foreach ($padrao in $Padroes) {
        $n++
        $item = $script:AppsFabrica | Where-Object { $_.Padrao -eq $padrao } | Select-Object -First 1
        if (-not $item) { continue }
        Set-Progresso ('Removendo {0} ({1} de {2})' -f $item.Nome, $n, $Padroes.Count) ([int](100 * ($n - 1) / $Padroes.Count))
        Write-Log "Removendo $($item.Nome)..."
        try {
            $pacotes = if ($TodosUsuarios) { @(Get-AppxPackage -AllUsers -Name $padrao -ErrorAction SilentlyContinue) }
                       else { @(Get-AppxPackage -Name $padrao -ErrorAction SilentlyContinue) }
            foreach ($p in $pacotes) {
                if ($p.NonRemovable) { Write-Log "    $($p.Name) é protegido pelo Windows e não pode ser removido."; continue }
                if (Test-AppProtegido $p.Name) { Write-Log "    $($p.Name) fica: é protegido pelo EJC Toolbox (Store, winget e bibliotecas)."; continue }
                if ($TodosUsuarios) { Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop }
                else { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop }
            }
            foreach ($p in @($prov | Where-Object { $_.DisplayName -like $padrao -and -not (Test-AppProtegido $_.DisplayName) })) {
                Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -ErrorAction Stop | Out-Null
                Write-Log '    Removido também para novos usuários.'
            }
            Write-Log '    OK'
        } catch {
            $erros++
            Write-Log "    ERRO: $($_.Exception.Message)"
        }
    }
    Set-Progresso '' 100
    Write-Log ("Concluído. Erros: {0}. Para trazer um app de volta, procure por ele na Microsoft Store." -f $erros)
    return $erros
}
