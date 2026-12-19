# EJC Toolbox

Caixa de ferramentas gratuita para **Windows 10 e Windows 11**, do canal **EJC INFORMÁTICA** (ejcinformatica.com.br).

Num programa só: instalar vários programas de uma vez, ajustes de privacidade e desempenho, controle do Windows Update, remoção dos apps que vêm de fábrica e criação de um Windows 11 personalizado a partir da ISO oficial da Microsoft.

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

## Para quem mexe no código

- `EJC-Toolbox.ps1`: a janela (WPF) e as abas.
- `modulos\`: `Base` (registro, cópia dos valores originais, log), `Catalogo`, `Tweaks`, `WindowsUpdate`, `Apps` e `CriadorISO`.
- `testes\Testar-Tudo.ps1`: o teste automático. Use só em máquina de testes.
- `build\build.ps1`: gera o `dist\EJC Toolbox.exe` e o `dist\EJC-Toolbox.zip`.
- `EJC-Toolbox.ps1 -Teste` abre sem administrador e só simula (não muda nada).

## Aviso

Use por sua conta e risco e tenha backup dos seus arquivos. O programa só usa programas gratuitos e legais, baixados das fontes oficiais. Não tem ativador nem nada pirata.

Inspirado nas funções do WinUtil, de Chris Titus Tech. O EJC Toolbox foi escrito do zero, com código e visual próprios.
