# EJC Toolbox

Caixa de ferramentas gratuita para **Windows 10 e Windows 11**, do canal **EJC INFORMÁTICA** (ejcinformatica.com.br).

Num programa só: instalar vários programas de uma vez, ajustes de privacidade e desempenho, controle do Windows Update, remoção dos apps que vêm de fábrica e criação de um Windows 11 personalizado a partir da ISO oficial da Microsoft.

> Versão 1.1, **ainda em teste**. Use primeiro numa máquina de testes (veja "Como testar" abaixo).

## Como abrir

1. Clique duas vezes em **EJC Toolbox.exe**.
2. O Windows pergunta se o programa pode fazer alterações: clique em **Sim**.

Se aparecer a tela azul **"O Windows protegeu o computador"**, clique em **Mais informações** e depois em **Executar assim mesmo**. Isso acontece com todo programa novo que ainda não tem assinatura digital paga.

Prefere sem .exe? Clique duas vezes em **Abrir EJC Toolbox.bat** (precisa da pasta `modulos` ao lado).

Na parte de baixo da janela, o botão **Mostrar registro** mostra tudo o que o programa está fazendo. Tudo também é gravado num arquivo de log (botão **Abrir arquivo de log**).

## As 5 abas

### 1. Instalar programas
Marque os programas e clique em **Instalar marcados**. São 53 programas gratuitos (navegadores, WhatsApp, LibreOffice, VLC, OBS, 7-Zip, CPU-Z, CrystalDiskInfo, Rufus, Ventoy, Steam, Visual C++ e outros).

Tudo é instalado pelo **winget**, o instalador oficial da Microsoft: ele baixa do site de cada fabricante e confere a assinatura (SHA256) do instalador antes de rodar. Os programas que já estão no PC aparecem com a etiqueta **INSTALADO**.

Também tem **Desinstalar marcados**, **Atualizar todos os programas** e uma caixa para procurar.

### 2. Tweaks
São 32 ajustes em quatro grupos:

- **Privacidade:** telemetria, ID de anúncios, propagandas do Windows, dicas da tela de bloqueio, Bing na pesquisa, Copilot, Recall, histórico de atividades, pedidos de opinião, localização.
- **Desempenho:** limpar temporários, menus mais rápidos, Game DVR, plano Alto Desempenho, efeitos visuais, apps em segundo plano, inicialização rápida, hibernação, aceleração do mouse.
- **Edge e OneDrive:** deixar o Microsoft Edge quieto e remover o OneDrive (veja abaixo).
- **Interface:** menu clássico do botão direito, recomendações do Iniciar, Widgets, extensões de arquivo, arquivos ocultos, abrir em "Este Computador", "Finalizar tarefa" na barra, Teclas de Aderência, NumLock, modo escuro, barra à esquerda.

Cada ajuste tem uma explicação e uma etiqueta:
- **RECOMENDADO**: seguro para quase todo mundo (botão **Marcar recomendados**).
- **AVANÇADO**: muda o jeito de usar o PC. Leia a explicação antes de marcar.
- **ATIVO**: o ajuste já está ligado neste PC.

**Como desfazer:** marque o ajuste e clique em **Desfazer marcados**. Antes de mudar qualquer coisa, o programa guarda o valor original (em `C:\ProgramData\EJC-Toolbox\valores-originais.json`), e o Desfazer devolve **exatamente** o que estava antes, não um "padrão" genérico. Por segurança, o programa também cria um **ponto de restauração** do Windows antes de aplicar.

**Edge e OneDrive:**
- **Deixar o Microsoft Edge quieto:** o Edge para de abrir sozinho com o Windows, de rodar escondido, de pedir para ser o navegador padrão e de mostrar a barra lateral do Copilot, as ofertas de compras e as propagandas. Ele continua instalado. Dentro do Edge vai aparecer o aviso "gerenciado pela sua organização": é normal e vem dessas regras. O Desfazer tira as regras e o aviso some.
- **Remover o OneDrive:** desinstala o OneDrive sem apagar nada. O que já está no PC continua na pasta OneDrive, e o que está na nuvem continua na sua conta. O Desfazer instala o OneDrive de novo pelo winget. Uma atualização grande do Windows pode reinstalá-lo.
- **Por que não remove o Edge:** no Brasil, a Microsoft não permite desinstalar o Edge pelo jeito normal. Arrancar o Edge à força costuma quebrar os Widgets, a ajuda do Windows e programas que usam o componente WebView2, como o Teams e o WhatsApp. Por isso o programa só deixa o Edge quieto.
- O **Copilot** e o **Outlook novo** são removidos na aba **Remover apps**.

Embaixo ficam as **Ferramentas rápidas**: ponto de restauração, reparar o Windows (SFC + DISM), limpar cache de DNS, resetar a rede e atalhos para os painéis antigos (Painel de Controle, Conexões de rede, Energia, Contas de usuário...).

### 3. Windows Update
Mostra a situação atual e oferece 4 opções:
- **Padrão do Windows**: atualiza normalmente. Também desfaz as outras opções.
- **Só segurança** (recomendado): continua recebendo as correções de segurança, mas fica na versão atual do Windows (por exemplo 25H2) e não recebe a atualização grande de versão.
- **Pausar**: de 1 a 5 semanas (o máximo que o Windows aceita).
- **Desativar**: para o Windows Update. O PC fica sem correções de segurança, então use só em caso especial.

Também tem o botão **Limpar cache do Windows Update**, para atualizações travadas.

### 4. Remover apps
Lista só os apps que vieram com o Windows **e que estão instalados** (Notícias, Clima, Solitaire, Clipchamp, Teams, To Do, Xbox, Câmera, Terminal, Widgets, apps patrocinados...).

- **Marcar recomendados:** marca só os apps que quase ninguém usa.
- **Marcar todos:** marca todos os apps da lista. Depois de remover, ficam só os apps protegidos da lista abaixo.

Ficam **sempre protegidos** e nunca aparecem na lista:
- Bloco de Notas, Paint, Ferramenta de Captura, Calculadora e **Fotos**;
- **Microsoft Store** e **Instalador de Aplicativo**: sem eles não daria para reinstalar nada, nem usar a aba Instalar;
- **Segurança do Windows** e as **extensões de vídeo e imagem** (HEVC, HEIF, VP9, WebP...): sem elas, vídeos e fotos do celular deixam de abrir.

Programas de outros fabricantes (WhatsApp, drivers de vídeo etc.) nunca aparecem aqui.

Opção **Remover também para novos usuários**: o app não volta quando alguém cria uma conta nova no PC.

**Como desfazer:** qualquer app removido volta se você procurar por ele na **Microsoft Store** e clicar em **Obter**.

### 5. Criador de ISO do Windows 11
Cria um Windows 11 personalizado a partir da **ISO oficial** da Microsoft.

1. Baixe a ISO em **microsoft.com/software-download/windows11** (o botão **Baixar no site da Microsoft** abre a página). Escolha "Windows 11 (multi-edition ISO)" e o idioma Português (Brasil).
2. No programa, clique em **Escolher ISO...** e depois em **Conferir SHA256**. Compare o código com o que a Microsoft mostra na página de download. Se for igual, a ISO é original.
3. Escolha a **edição** (a mesma da licença do PC: Home ou Pro).
4. Escolha o que personalizar:
   - tirar os apps de fábrica;
   - já vir com os tweaks recomendados;
   - criar uma **conta local** na instalação (sem obrigar conta Microsoft);
   - instalar em PC **sem TPM 2.0, Secure Boot ou processador compatível**. A Microsoft não dá suporte a esses PCs.
5. Escolha onde gravar: **arquivo .ISO** (para Ventoy, Rufus ou máquina virtual) e/ou **direto no pendrive**. O pendrive é **apagado por inteiro**, e o programa mostra o nome e o tamanho dele antes de confirmar.

Precisa de 25 GB livres e leva de 20 a 60 minutos. Para gerar o arquivo .ISO, o programa instala na primeira vez as Ferramentas de Implantação do **Windows ADK** (da Microsoft, pelo winget).

O programa **não baixa nem distribui o Windows** e **não mexe na ativação**: cada PC continua usando a própria licença.

## Como testar numa máquina virtual (VMware)

O jeito seguro de experimentar é numa máquina virtual, que não mexe no seu PC.

1. Baixe a ISO oficial do Windows 11 (passo 1 da aba Criador de ISO acima).
2. No VMware Workstation: **File > New Virtual Machine > Typical**, escolha a ISO e o sistema **Windows 11 x64**. Dê 4 GB de memória e 64 GB de disco. Na tela de criptografia, escolha **Only the files needed to support a TPM are encrypted** e crie uma senha (o Windows 11 exige TPM).
3. Instale o Windows. Não precisa ativar para testar.
4. Instale o **VMware Tools** (menu VM > Install VMware Tools) para poder copiar arquivos para dentro da máquina virtual.
5. Antes de testar, tire um **snapshot** (VM > Snapshot > Take Snapshot). Se algo der errado, você volta a máquina exatamente para esse ponto.
6. Copie a pasta **EJC-Toolbox** (ou o `EJC-Toolbox.zip`, depois extraia) para a Área de Trabalho da máquina virtual.
7. Clique duas vezes em **Testar na maquina de testes.bat**, responda **S** e clique em **Sim**.

O teste automático aplica e desfaz cada tweak e confere se tudo voltou **exatamente** ao valor original. Depois testa os 4 modos do Windows Update, remove e reinstala a Paciência, instala e desinstala o SumatraPDF e cria um ponto de restauração. No fim abre o **relatório** (pasta "Teste EJC Toolbox" na Área de Trabalho). Cada linha diz **OK** ou **FALHA**.

Depois, abra o **EJC Toolbox.exe** na máquina virtual e teste as abas à mão, principalmente o **Criador de ISO**, que não tem teste automático.

## O que já foi testado (16/12/2026, Windows 11 Pro 26H2, build 26300)

| Parte | Resultado |
|---|---|
| 27 tweaks | Aplicaram, ficaram ATIVOS e, ao desfazer, voltaram **exatamente** ao valor original |
| Efeitos visuais | Aplicou e desfez certo. A etiqueta ATIVO não aparecia (erro na conferência, já corrigido; falta confirmar) |
| Widgets | **Falhou**: o Windows negou a gravação da política. Foi colocado um segundo caminho de gravação; falta testar na VM |
| Limpar temporários | Testado numa pasta falsa (não apagou temporários de verdade) |
| Windows Update | Só segurança, Pausar, Desativar e Padrão funcionaram; o Padrão devolveu exatamente os valores originais |
| Remover apps | Removeu a Paciência; a reinstalação automática pela loja falhou (o teste agora reinstala pelos arquivos do Windows; falta confirmar) |
| Instalar programas | Instalou o SumatraPDF. Desinstalar falhou porque ele foi instalado "só para o usuário"; agora o programa instala para o computador todo quando possível (falta confirmar) |
| Ponto de restauração | Criado |
| Visual das 5 abas | Conferido em modo teste |
| Edge quieto e Remover OneDrive | **Ainda não testados** (acrescentados depois do teste; o teste automático já inclui os dois) |
| Botão Marcar todos e apps novos da lista (Câmera, Terminal, Widgets...) | **Ainda não testados** |
| Criador de ISO | **Ainda não testado** (precisa da ISO oficial e de uma máquina virtual) |

## Para quem mexe no código

- `EJC-Toolbox.ps1`: a janela (WPF) e as abas.
- `modulos\`: `Base` (registro, cópia dos valores originais, log), `Catalogo`, `Tweaks`, `WindowsUpdate`, `Apps` e `CriadorISO`.
- `testes\Testar-Tudo.ps1`: o teste automático. Use só em máquina de testes.
- `build\build.ps1`: gera o `dist\EJC Toolbox.exe` e o `dist\EJC-Toolbox.zip`.
- `EJC-Toolbox.ps1 -Teste` abre sem administrador e só simula (não muda nada).

## Aviso

Use por sua conta e risco e tenha backup dos seus arquivos. O programa só usa programas gratuitos e legais, baixados das fontes oficiais. Não tem ativador nem nada pirata.

Inspirado nas funções do WinUtil, de Chris Titus Tech. O EJC Toolbox foi escrito do zero, com código e visual próprios.
