# EJC Toolbox - aba Tweaks (ajustes)
# Cada ajuste é uma lista de valores do registro (Reg) e de serviços (Svc), mais passos extras quando precisa.
# Aplicar: guarda o valor original e grava o novo.  Desfazer: devolve o original (ou o padrão do Windows).

# Atalhos para escrever a lista com menos texto
function Novo-Reg { param([string]$C, [string]$N, $V, [string]$T = 'DWord', $P = $null) @{ C = $C; N = $N; V = $V; T = $T; P = $P } }
function Novo-Svc { param([string]$N, [string]$I, [string]$P) @{ N = $N; I = $I; P = $P } }

$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$script:GuidAltoDesempenho = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:GuidEquilibrado    = '381b4222-f694-41f0-9685-ff5bb260df2e'

function New-Tweak {
    param([string]$Id, [string]$Cat, [string]$Nome, [string]$Desc, [string]$Nivel = 'Recomendado',
          [object[]]$Reg = @(), [object[]]$Svc = @(), [scriptblock]$Aplicar, [scriptblock]$Desfazer,
          [scriptblock]$Status, [switch]$So11, [switch]$So10, [switch]$Explorer, [switch]$Acao,
          [switch]$Imagem, [string]$Aviso)
    [pscustomobject]@{
        Id = $Id; Cat = $Cat; Nome = $Nome; Desc = $Desc; Nivel = $Nivel; Reg = $Reg; Svc = $Svc
        Aplicar = $Aplicar; Desfazer = $Desfazer; Status = $Status; So11 = [bool]$So11; So10 = [bool]$So10
        Explorer = [bool]$Explorer; Acao = [bool]$Acao; Imagem = [bool]$Imagem; Aviso = $Aviso
    }
}

$sugestoes = 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled', 'SubscribedContent-338393Enabled',
             'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled', 'SubscribedContent-310093Enabled',
             'SystemPaneSuggestionsEnabled', 'SilentInstalledAppsEnabled', 'SoftLandingEnabled',
             'OemPreInstalledAppsEnabled', 'PreInstalledAppsEnabled', 'PreInstalledAppsEverEnabled', 'ContentDeliveryAllowed'

$script:Tweaks = @(
    # ======================= PRIVACIDADE =======================
    New-Tweak -Id 'telemetria' -Cat 'Privacidade' -Nome 'Reduzir a telemetria' -Imagem `
        -Desc 'Diminui os dados de uso e diagnóstico enviados à Microsoft e desliga o serviço que coleta esses dados (DiagTrack).' `
        -Reg @(
            (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0)
            (Novo-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' 'AllowTelemetry' 0)
            (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'DoNotShowFeedbackNotifications' 1)
        ) -Svc @( (Novo-Svc 'DiagTrack' 'Disabled' 'Automatic') )

    New-Tweak -Id 'idanuncios' -Cat 'Privacidade' -Nome 'Desligar o ID de anúncios' -Imagem `
        -Desc 'Impede que os apps usem um código seu para mostrar propaganda personalizada.' `
        -Reg @( (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0 'DWord' 1) )

    New-Tweak -Id 'sugestoes' -Cat 'Privacidade' -Nome 'Tirar sugestões e propagandas do Windows' -Imagem `
        -Desc 'Tira as propagandas do Iniciar e das Configurações e impede que o Windows instale sozinho apps patrocinados (Candy Crush e outros).' `
        -Reg (@($sugestoes | ForEach-Object { Novo-Reg $cdm $_ 0 'DWord' 1 }) +
              @(Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0 'DWord' 1) +
              @(Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableWindowsConsumerFeatures' 1))

    New-Tweak -Id 'telabloqueio' -Cat 'Privacidade' -Nome 'Tirar dicas da tela de bloqueio' -Imagem `
        -Desc 'Some com as dicas, curiosidades e propagandas que aparecem na tela de bloqueio.' `
        -Reg @( (Novo-Reg $cdm 'RotatingLockScreenOverlayEnabled' 0 'DWord' 1), (Novo-Reg $cdm 'SubscribedContent-338387Enabled' 0 'DWord' 1) )

    New-Tweak -Id 'bing' -Cat 'Privacidade' -Nome 'Tirar o Bing da pesquisa do Iniciar' -Explorer -Imagem `
        -Desc 'A pesquisa do Iniciar passa a procurar só no seu PC, sem mandar o que você digita para o Bing.' `
        -Reg @( (Novo-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1)
                (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0) )

    New-Tweak -Id 'copilot' -Cat 'Privacidade' -Nome 'Desligar o Copilot do Windows' -Explorer -Imagem `
        -Desc 'Desliga o assistente Copilot integrado e tira o botão da barra. O app Copilot pode ser removido na aba Remover apps.' `
        -Reg @( (Novo-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1)
                (Novo-Reg $adv 'ShowCopilotButton' 0) )

    New-Tweak -Id 'recall' -Cat 'Privacidade' -Nome 'Desligar o Recall' -So11 -Imagem `
        -Desc 'Impede o Recall, recurso de IA que tira fotos da tela de tempos em tempos (só existe em PCs Copilot+).' `
        -Reg @( (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'AllowRecallEnablement' 0)
                (Novo-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1) )

    New-Tweak -Id 'historico' -Cat 'Privacidade' -Nome 'Desligar o histórico de atividades' -Imagem `
        -Desc 'O Windows para de guardar e enviar a lista de programas e arquivos que você abriu.' `
        -Reg @( (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableActivityFeed' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'PublishUserActivities' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'UploadUserActivities' 0) )

    New-Tweak -Id 'personalizadas' -Cat 'Privacidade' -Nome 'Desligar experiências personalizadas e pedidos de opinião' -Imagem `
        -Desc 'A Microsoft para de usar seus dados de diagnóstico para dicas e ofertas, e o Windows para de pedir sua opinião.' `
        -Reg @( (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0 'DWord' 1)
                (Novo-Reg 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0) )

    New-Tweak -Id 'localizacao' -Cat 'Privacidade' -Nome 'Desligar a localização' -Nivel 'Avançado' `
        -Desc 'Nenhum app consegue saber onde você está. Atenção: o Clima, os Mapas e o "Encontrar meu dispositivo" deixam de funcionar.' `
        -Reg @( (Novo-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location' 'Value' 'Deny' 'String' 'Allow') )

    # ======================= DESEMPENHO =======================
    New-Tweak -Id 'temporarios' -Cat 'Desempenho' -Nome 'Limpar arquivos temporários' -Acao `
        -Desc 'Apaga os arquivos temporários do Windows e dos programas. É uma limpeza: não tem desfazer, e não apaga nada seu.' `
        -Aplicar {
            $pastas = @($env:TEMP, (Join-Path $env:SystemRoot 'Temp')) | Select-Object -Unique
            $antes = 0; $depois = 0
            foreach ($p in $pastas) { $antes += (Get-ChildItem -LiteralPath $p -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum }
            foreach ($p in $pastas) {
                Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue |
                    Where-Object { $_.FullName -notlike 'EJC-Toolbox*' -and $_.Name -notlike 'EJC-Toolbox*' } |
                    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            }
            foreach ($p in $pastas) { $depois += (Get-ChildItem -LiteralPath $p -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum }
            Write-Log ('    Liberados {0:N0} MB (arquivos em uso ficam para depois).' -f (($antes - $depois) / 1MB))
        }

    New-Tweak -Id 'menus' -Cat 'Desempenho' -Nome 'Menus mais rápidos' -Imagem `
        -Desc 'Os menus abrem sem a espera padrão de quase meio segundo.' `
        -Reg @( (Novo-Reg 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' '100' 'String' '400') )

    New-Tweak -Id 'gamedvr' -Cat 'Desempenho' -Nome 'Desligar a gravação de jogos em segundo plano' -Imagem `
        -Desc 'Desliga o Game DVR, que grava os jogos o tempo todo e pesa em PCs mais fracos. A Game Bar continua funcionando.' `
        -Reg @( (Novo-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0 'DWord' 1)
                (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0) )

    New-Tweak -Id 'energia' -Cat 'Desempenho' -Nome 'Plano de energia Alto Desempenho' -Nivel 'Avançado' `
        -Desc 'O processador trabalha sempre no máximo. Bom em PC de mesa; em notebook gasta mais bateria e esquenta mais.' `
        -Status {
            $a = (powercfg.exe /getactivescheme) -join ' '
            $criado = Get-BackupLivre 'planoCriado'
            ($a -match $script:GuidAltoDesempenho) -or ($criado -and $a -match $criado)
        } -Aplicar {
            $a = (powercfg.exe /getactivescheme) -join ' '
            if ($a -match '([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})') { Set-BackupLivre 'planoAnterior' $Matches[1] }
            $lista = (powercfg.exe /list) -join ' '
            if ($lista -match $script:GuidAltoDesempenho) { $guid = $script:GuidAltoDesempenho }
            else {
                $novo = (powercfg.exe /duplicatescheme $script:GuidAltoDesempenho) -join ' '
                if ($novo -notmatch '([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})') { throw 'Este PC não tem o plano Alto Desempenho.' }
                $guid = $Matches[1]; Set-BackupLivre 'planoCriado' $guid
            }
            powercfg.exe /setactive $guid | Out-Null
        } -Desfazer {
            $ant = Get-BackupLivre 'planoAnterior'
            if (-not $ant) { $ant = $script:GuidEquilibrado }
            powercfg.exe /setactive $ant | Out-Null
            Clear-BackupLivre 'planoAnterior'
        }

    New-Tweak -Id 'efeitos' -Cat 'Desempenho' -Nome 'Efeitos visuais para desempenho' -Nivel 'Avançado' -Explorer `
        -Desc 'Desliga animações, sombras e transparências. Deixa PC fraco mais ágil, mas o Windows fica com visual mais simples. Vale por completo depois de sair e entrar de novo na conta.' `
        -Reg @( (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 2 'DWord' 0)
                (Novo-Reg 'HKCU:\Control Panel\Desktop' 'UserPreferencesMask' '90 12 03 80 10 00 00 00' 'Binary' '9E 1E 07 80 12 00 00 00')
                (Novo-Reg 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' '0' 'String' '1')
                (Novo-Reg $adv 'TaskbarAnimations' 0)
                (Novo-Reg $adv 'ListviewAlphaSelect' 0)
                (Novo-Reg $adv 'ListviewShadow' 0)
                (Novo-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'EnableAeroPeek' 0)
                (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0 'DWord' 1) )

    New-Tweak -Id 'segundoplano' -Cat 'Desempenho' -Nome 'Impedir apps da Store em segundo plano' -Nivel 'Avançado' `
        -Desc 'Apps da Microsoft Store só rodam quando estão abertos. Atenção: WhatsApp, Spotify e outros apps da Store deixam de mostrar notificações com a janela fechada.' `
        -Reg @( (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsRunInBackground' 2) )

    New-Tweak -Id 'inicrapida' -Cat 'Desempenho' -Nome 'Desligar a inicialização rápida' -Nivel 'Avançado' `
        -Desc 'O desligar passa a ser completo. Ajuda em dual boot com Linux, em problemas de driver e na manutenção; o PC pode demorar alguns segundos a mais para ligar.' `
        -Reg @( (Novo-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0 'DWord' 1) )

    New-Tweak -Id 'hibernacao' -Cat 'Desempenho' -Nome 'Desligar a hibernação' -Nivel 'Avançado' `
        -Desc 'Apaga o arquivo hiberfil.sys e libera alguns GB no disco. Também desliga a inicialização rápida. Em notebook, perde a opção Hibernar.' `
        -Status { $v = Get-RegValor 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'; $v -and [int]$v.Valor -eq 0 } `
        -Aplicar {
            $v = Get-RegValor 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
            Set-BackupLivre 'hibernacao' $(if ($v) { [int]$v.Valor } else { 1 })
            powercfg.exe /hibernate off | Out-Null
        } -Desfazer {
            $ant = Get-BackupLivre 'hibernacao'
            if ($null -eq $ant -or [int]$ant -eq 1) { powercfg.exe /hibernate on | Out-Null }
            Clear-BackupLivre 'hibernacao'
        }

    New-Tweak -Id 'mouse' -Cat 'Desempenho' -Nome 'Desligar a aceleração do mouse' -Nivel 'Avançado' `
        -Desc 'O ponteiro anda sempre na mesma proporção do movimento da mão (preferido em jogos). Vale depois de sair e entrar de novo na conta.' `
        -Reg @( (Novo-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0' 'String' '1')
                (Novo-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '0' 'String' '6')
                (Novo-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '0' 'String' '10') )

    # ======================= INTERFACE =======================
    New-Tweak -Id 'menuclassico' -Cat 'Interface' -Nome 'Menu clássico do botão direito' -So11 -Explorer `
        -Desc 'O botão direito volta a mostrar o menu completo, sem precisar clicar em "Mostrar mais opções".' `
        -Status { Test-Path -LiteralPath 'Registry::HKEY_CURRENT_USER\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' } `
        -Aplicar { Set-RegValor 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' '(Default)' '' 'String' } `
        -Desfazer { Remove-Item -LiteralPath 'Registry::HKEY_CURRENT_USER\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}' -Recurse -Force -ErrorAction SilentlyContinue }

    New-Tweak -Id 'promocoesiniciar' -Cat 'Interface' -Nome 'Tirar recomendações e promoções do Iniciar' -So11 -Explorer -Imagem `
        -Desc 'Some com as sugestões de apps e dicas da área "Recomendados" do menu Iniciar.' `
        -Reg @( (Novo-Reg $adv 'Start_IrisRecommendations' 0) )

    New-Tweak -Id 'widgets' -Cat 'Interface' -Nome 'Remover os Widgets (notícias e clima da barra)' -Explorer -Imagem `
        -Desc 'Tira o painel de notícias e clima da barra de tarefas.' `
        -Reg @( (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds' 'EnableFeeds' 0) )

    New-Tweak -Id 'extensoes' -Cat 'Interface' -Nome 'Mostrar as extensões dos arquivos' -Explorer -Imagem `
        -Desc 'Mostra o final do nome (.pdf, .exe, .jpg). Ajuda a perceber arquivos falsos, como "foto.jpg.exe".' `
        -Reg @( (Novo-Reg $adv 'HideFileExt' 0 'DWord' 1) )

    New-Tweak -Id 'ocultos' -Cat 'Interface' -Nome 'Mostrar arquivos ocultos' -Nivel 'Avançado' -Explorer `
        -Desc 'Mostra pastas e arquivos escondidos, como a AppData. Útil para manutenção.' `
        -Reg @( (Novo-Reg $adv 'Hidden' 1 'DWord' 2) )

    New-Tweak -Id 'estepc' -Cat 'Interface' -Nome 'Explorador abre em "Este Computador"' -Explorer -Imagem `
        -Desc 'Ao abrir o Explorador de Arquivos, aparecem direto os discos e pendrives.' `
        -Reg @( (Novo-Reg $adv 'LaunchTo' 1) )

    New-Tweak -Id 'finalizartarefa' -Cat 'Interface' -Nome 'Opção "Finalizar tarefa" na barra de tarefas' -So11 -Explorer -Imagem `
        -Desc 'Clique com o botão direito num programa travado na barra para fechá-lo, sem abrir o Gerenciador de Tarefas.' `
        -Reg @( (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings' 'TaskbarEndTask' 1) )

    New-Tweak -Id 'aderencia' -Cat 'Interface' -Nome 'Desligar o atalho das Teclas de Aderência' -Imagem `
        -Desc 'Aquele aviso que aparece ao apertar Shift 5 vezes (muito comum em jogos) para de aparecer.' `
        -Reg @( (Novo-Reg 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' 'String' '510') )

    New-Tweak -Id 'numlock' -Cat 'Interface' -Nome 'NumLock ligado ao iniciar' -Imagem `
        -Desc 'O teclado numérico já vem ligado na tela de senha e ao entrar no Windows.' `
        -Reg @( (Novo-Reg 'Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' 'String' '2147483648')
                (Novo-Reg 'HKCU:\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' 'String' '0') )

    New-Tweak -Id 'escuro' -Cat 'Interface' -Nome 'Modo escuro' -Nivel 'Avançado' -Explorer `
        -Desc 'Deixa o Windows e os apps com fundo escuro.' `
        -Reg @( (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' 0 'DWord' 1)
                (Novo-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'SystemUsesLightTheme' 0 'DWord' 1) )

    New-Tweak -Id 'barraesquerda' -Cat 'Interface' -Nome 'Barra de tarefas à esquerda' -Nivel 'Avançado' -So11 -Explorer `
        -Desc 'Coloca o botão Iniciar e os ícones no canto esquerdo, como no Windows 10.' `
        -Reg @( (Novo-Reg $adv 'TaskbarAl' 0) )

    # ======================= EDGE E ONEDRIVE =======================
    New-Tweak -Id 'edgequieto' -Cat 'Edge e OneDrive' -Nome 'Deixar o Microsoft Edge quieto' -Nivel 'Avançado' `
        -Desc 'O Edge para de abrir sozinho com o Windows, de rodar escondido, de pedir para ser o navegador padrão e de mostrar barra lateral do Copilot, ofertas de compras e propagandas. O Edge continua instalado e funcionando. Dentro do Edge vai aparecer o aviso "gerenciado pela sua organização": é normal, vem destas regras.' `
        -Reg @( (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'StartupBoostEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'BackgroundModeEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'DefaultBrowserSettingEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'HubsSidebarEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'EdgeShoppingAssistantEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'ShowRecommendationsEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'SpotlightExperiencesAndRecommendationsEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'PersonalizationReportingEnabled' 0)
                (Novo-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'HideFirstRunExperience' 1) )

    New-Tweak -Id 'onedrive' -Cat 'Edge e OneDrive' -Nome 'Remover o OneDrive' -Nivel 'Avançado' `
        -Desc 'Desinstala o OneDrive deste PC. Nada é apagado: o que já está no PC continua na pasta OneDrive, e o que está na nuvem continua na sua conta (acesse em onedrive.live.com). Desfazer instala o OneDrive de novo, pelo winget. Uma atualização grande do Windows pode reinstalá-lo.' `
        -Status { -not (Get-CaminhoOneDrive) } `
        -Aplicar {
            Get-Process -Name OneDrive -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
            $setups = @(Get-ChildItem "$env:LOCALAPPDATA\Microsoft\OneDrive\*\OneDriveSetup.exe", "$env:ProgramFiles\Microsoft OneDrive\*\OneDriveSetup.exe",
                                      "${env:ProgramFiles(x86)}\Microsoft OneDrive\*\OneDriveSetup.exe" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName)
            $setups += @("$env:SystemRoot\System32\OneDriveSetup.exe", "$env:SystemRoot\SysWOW64\OneDriveSetup.exe") | Where-Object { Test-Path -LiteralPath $_ }
            if (-not $setups.Count) { throw 'O desinstalador do OneDrive não foi encontrado.' }
            foreach ($s in $setups) {
                if (-not (Get-CaminhoOneDrive)) { break }
                $arg = @('/uninstall'); if ($s -like "$env:ProgramFiles*" -or $s -like "${env:ProgramFiles(x86)}*") { $arg += '/allusers' }
                Write-Log "    Rodando $s $($arg -join ' ')"
                $p = Start-Process -FilePath $s -ArgumentList $arg -Wait -PassThru -WindowStyle Hidden
                Start-Sleep -Seconds 3
            }
            if (Get-CaminhoOneDrive) { throw 'O OneDrive continua instalado. Tente desinstalar em Configurações > Aplicativos.' }
            Write-Log '    OneDrive removido. Seus arquivos não foram apagados.'
        } -Desfazer {
            if (Get-CaminhoOneDrive) { Write-Log '    O OneDrive já está instalado.'; return }
            $arg = @('install', '--id', 'Microsoft.OneDrive', '--exact', '--source', 'winget', '--silent',
                     '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
            # Como administrador, o instalador do OneDrive funciona melhor no modo "para todos os usuários"
            $cod = Invoke-Comando winget.exe ($arg + @('--scope', 'machine'))
            if (-not (Get-CaminhoOneDrive)) { $cod = Invoke-Comando winget.exe $arg }
            if (-not (Get-CaminhoOneDrive)) { throw "Não foi possível reinstalar o OneDrive (código $cod). Baixe em microsoft.com/microsoft-365/onedrive/download." }
            Write-Log '    OneDrive instalado de novo. Abra o OneDrive e entre na sua conta.'
        }
) | Where-Object { $_ }

# Devolve o caminho do OneDrive.exe, ou $null se não estiver instalado
function Get-CaminhoOneDrive {
    @("$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe", "$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe",
      "${env:ProgramFiles(x86)}\Microsoft OneDrive\OneDrive.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}

function Get-TweaksDisponiveis {
    $info = Get-InfoWindows
    $script:Tweaks | Where-Object { -not ($_.So11 -and -not $info.EhWin11) -and -not ($_.So10 -and $info.EhWin11) }
}

# $true = aplicado, $false = não aplicado, $null = é uma ação (não tem estado)
function Get-TweakStatus {
    param($T)
    if ($T.Acao) { return $null }
    try {
        if ($T.Status) { return [bool](& $T.Status) }
        foreach ($r in $T.Reg) {
            $atual = Get-RegValor $r.C $r.N
            if ($null -eq $atual -or -not (Test-ValorIgual $atual.Valor $r.V)) { return $false }
        }
        foreach ($s in $T.Svc) {
            $i = Get-InicioServico $s.N
            $alvo = switch ($s.I) { 'Automatic' { 2 } 'Manual' { 3 } 'Disabled' { 4 } }
            if ($i -and $i.Start -ne $alvo) { return $false }
        }
        return $true
    } catch { return $false }
}

function Invoke-Tweak {
    param($T, [ValidateSet('Aplicar', 'Desfazer')][string]$Modo)
    if ($Modo -eq 'Aplicar') {
        foreach ($r in $T.Reg) { Backup-RegValor $r.C $r.N; Set-RegValor $r.C $r.N $r.V $r.T }
        foreach ($s in $T.Svc) { Backup-Servico $s.N; Set-InicioServico $s.N $s.I }
        if ($T.Aplicar) { & $T.Aplicar }
    } else {
        if ($T.Acao) { Write-Log "    $($T.Nome): é uma limpeza, não tem desfazer."; return }
        foreach ($r in $T.Reg) { Restore-RegValor $r.C $r.N $r.P $r.T }
        foreach ($s in $T.Svc) { Restore-Servico $s.N $s.P }
        if ($T.Desfazer) { & $T.Desfazer }
    }
}

# Roda uma lista de ajustes (usado pela janela numa tarefa em segundo plano)
function Invoke-ListaTweaks {
    param([string[]]$Ids, [string]$Modo, [bool]$PontoRestauracao = $true)
    $erros = 0; $explorer = $false
    Write-Log ('---------- {0} {1} AJUSTE(S) ----------' -f $(if ($Modo -eq 'Aplicar') { 'APLICANDO' } else { 'DESFAZENDO' }), $Ids.Count)
    if ($PontoRestauracao) { [void](New-PontoRestauracao 'EJC Toolbox - antes dos tweaks') }
    $n = 0
    foreach ($id in $Ids) {
        $t = $script:Tweaks | Where-Object { $_.Id -eq $id }
        if (-not $t) { continue }
        $n++
        Set-Progresso ('{0} ({1} de {2})' -f $t.Nome, $n, $Ids.Count) ([int](100 * ($n - 1) / $Ids.Count))
        Write-Log ('{0}: {1}...' -f $(if ($Modo -eq 'Aplicar') { 'Aplicando' } else { 'Desfazendo' }), $t.Nome)
        try {
            Invoke-Tweak $t $Modo
            if ($t.Explorer) { $explorer = $true }
            Write-Log '    OK'
        } catch {
            $erros++
            Write-Log "    ERRO: $($_.Exception.Message)"
        }
    }
    if ($explorer) { Restart-Explorer }
    Set-Progresso '' 100
    Write-Log ("Concluído. Erros: {0}." -f $erros)
    return $erros
}

# ---------------- Ferramentas rápidas ----------------
function Invoke-ReparoWindows {
    Write-Log '---------- REPARO DO WINDOWS ----------'
    Set-Progresso 'Etapa 1 de 2: DISM verificando a imagem do Windows (10 a 30 minutos)...'
    Write-Log 'DISM /RestoreHealth: confere e baixa da Microsoft os arquivos do sistema que estiverem danificados.'
    $c1 = Invoke-Comando dism.exe @('/Online', '/Cleanup-Image', '/RestoreHealth')
    Set-Progresso 'Etapa 2 de 2: SFC verificando os arquivos do sistema...' 50
    Write-Log 'SFC /scannow: confere e corrige os arquivos do sistema.'
    # O SFC escreve em UTF-16; trocar a página de código evita letras embaralhadas
    $saida = cmd.exe /u /c 'sfc /scannow' 2>&1
    $texto = ($saida | Out-String) -replace "`0", ''
    foreach ($l in ($texto -split "`r?`n")) { $t = $l.Trim(); if ($t -and $t -notmatch '^[\d\s%\.]+$' -and $t -notmatch '^Verifica.*%') { Write-Log "    $t" } }
    Set-Progresso '' 100
    Write-Log ("Reparo terminado (DISM código {0}, SFC código {1}). Reinicie o PC." -f $c1, $LASTEXITCODE)
}

function Clear-CacheDns {
    Write-Log 'Limpando o cache de DNS...'
    [void](Invoke-Comando ipconfig.exe @('/flushdns'))
}

function Reset-Rede {
    Write-Log '---------- RESET DA REDE ----------'
    [void](Invoke-Comando netsh.exe @('winsock', 'reset'))
    [void](Invoke-Comando netsh.exe @('int', 'ip', 'reset'))
    [void](Invoke-Comando ipconfig.exe @('/flushdns'))
    Write-Log 'Pronto. Reinicie o PC para terminar o reset da rede.'
}

function Clear-CacheWindowsUpdate {
    Write-Log 'Limpando o cache do Windows Update...'
    foreach ($s in 'wuauserv', 'bits') { Stop-Service -Name $s -Force -ErrorAction SilentlyContinue }
    $pasta = Join-Path $env:SystemRoot 'SoftwareDistribution\Download'
    $mb = (Get-ChildItem -LiteralPath $pasta -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1MB
    Get-ChildItem -LiteralPath $pasta -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($s in 'bits', 'wuauserv') { Start-Service -Name $s -ErrorAction SilentlyContinue }
    Write-Log ('    Liberados {0:N0} MB.' -f $mb)
}
