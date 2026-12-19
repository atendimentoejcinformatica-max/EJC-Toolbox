<#
    EJC Toolbox - caixa de ferramentas para Windows 10 e 11
    Canal EJC INFORMÁTICA - ejcinformatica.com.br

    Como abrir: clique duas vezes em "EJC Toolbox.exe" (ou em "Abrir EJC Toolbox.bat").
    O Windows pede permissão de administrador: clique em Sim.

    Parâmetros opcionais:
      -Teste            abre sem administrador e só SIMULA (não muda nada no PC)
      -Captura <pasta>  salva uma imagem de cada aba e fecha (usado nos testes)
#>
param(
    [switch]$Teste,
    [string]$Captura
)

$Versao = '1.1'
$Raiz = Split-Path -Parent $MyInvocation.MyCommand.Path
if ($Captura) {
    $Teste = $true
    $Captura = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Captura)
}

# ================= Windows PowerShell 5.1 e administrador =================
$ehAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
$extra = ''
if ($Teste) { $extra += ' -Teste' }
if ($Captura) { $extra += " -Captura `"$Captura`"" }
if ($PSVersionTable.PSEdition -eq 'Core') {
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"$extra"
    exit
}
if (-not $ehAdmin -and -not $Teste) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

# Esconde a janela preta do PowerShell
if (-not $Teste) {
    try {
        Add-Type -Name Janela -Namespace EJCToolbox -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern System.IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int n);
'@
        $null = [EJCToolbox.Janela]::ShowWindow([EJCToolbox.Janela]::GetConsoleWindow(), 0)
    } catch { }
}

# ================= Módulos =================
$Modulos = 'Base', 'Catalogo', 'Tweaks', 'WindowsUpdate', 'Apps', 'CriadorISO'
foreach ($m in $Modulos) { . (Join-Path $Raiz "modulos\$m.ps1") }

$global:EJCSync = [hashtable]::Synchronized(@{
    Fila = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
    Progresso = ''; Porcento = -1; ArquivoLog = $global:EJCArquivoLog
})
$Info = Get-InfoWindows
Write-Log "EJC Toolbox $Versao - $($Info.Nome) $($Info.Edicao) $($Info.Versao) (build $($Info.Build))$(if ($Teste) { ' - MODO TESTE' })"

# ================= Tela =================
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="EJC Toolbox" Width="1200" Height="780" MinWidth="980" MinHeight="620"
        WindowStartupLocation="CenterScreen" Background="#05070D" FontFamily="Segoe UI" FontSize="13"
        Foreground="#F2F6FF" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>

    <Style TargetType="ToolTip">
      <Setter Property="Background" Value="#0B1F3A"/><Setter Property="Foreground" Value="#F2F6FF"/>
      <Setter Property="BorderBrush" Value="#37B4FF"/><Setter Property="MaxWidth" Value="420"/>
    </Style>

    <!-- Botão principal (azul) -->
    <Style x:Key="BotaoAzul" TargetType="Button">
      <Setter Property="Foreground" Value="#F2F6FF"/><Setter Property="Background" Value="#1457FF"/>
      <Setter Property="BorderBrush" Value="#1457FF"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Padding" Value="16,8"/>
      <Setter Property="Margin" Value="0,0,8,0"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="6" Padding="{TemplateBinding Padding}"
                    BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#37B4FF"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <!-- Botão secundário (contorno) -->
    <Style x:Key="BotaoContorno" TargetType="Button" BasedOn="{StaticResource BotaoAzul}">
      <Setter Property="Background" Value="#12294A"/><Setter Property="BorderBrush" Value="#2A4A78"/><Setter Property="FontWeight" Value="Normal"/>
    </Style>

    <!-- Caixa de marcar -->
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#F2F6FF"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Background="Transparent">
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="caixa" Width="18" Height="18" CornerRadius="4" BorderThickness="1.5" BorderBrush="#4A6A96"
                      Background="#05070D" VerticalAlignment="Top" Margin="0,1,10,0">
                <Path x:Name="marca" Data="M3,9 L7,13 L15,4" Stroke="#F2F6FF" StrokeThickness="2.2" Visibility="Collapsed"/>
              </Border>
              <ContentPresenter Grid.Column="1" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="caixa" Property="Background" Value="#1457FF"/>
                <Setter TargetName="caixa" Property="BorderBrush" Value="#37B4FF"/>
                <Setter TargetName="marca" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="caixa" Property="BorderBrush" Value="#37B4FF"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Item do menu lateral -->
    <Style x:Key="Menu" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#8DA2C4"/><Setter Property="FontSize" Value="14"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="GroupName" Value="menu"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="Transparent" CornerRadius="6" Margin="10,2" Padding="14,11">
              <Grid>
                <Border x:Name="linha" Width="3" HorizontalAlignment="Left" Margin="-14,-4,0,-4" CornerRadius="2"
                        Background="#1457FF" Visibility="Hidden">
                  <Border.Effect><DropShadowEffect Color="#37B4FF" BlurRadius="10" ShadowDepth="0" Opacity="0.9"/></Border.Effect>
                </Border>
                <ContentPresenter/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#0A1830"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="#0B1F3A"/>
                <Setter TargetName="linha" Property="Visibility" Value="Visible"/>
                <Setter Property="Foreground" Value="#F2F6FF"/><Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Opção grande (Windows Update) -->
    <Style x:Key="Opcao" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#F2F6FF"/><Setter Property="Cursor" Value="Hand"/><Setter Property="GroupName" Value="wu"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="#0B1F3A" BorderBrush="#1C3558" BorderThickness="1.5" CornerRadius="8" Padding="16,14" Margin="0,0,0,10">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#37B4FF"/></Trigger>
              <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#1457FF"/><Setter TargetName="b" Property="Background" Value="#12294A"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="TextBox">
      <Setter Property="Background" Value="#05070D"/><Setter Property="Foreground" Value="#F2F6FF"/>
      <Setter Property="BorderBrush" Value="#1C3558"/><Setter Property="Padding" Value="8,6"/>
      <Setter Property="CaretBrush" Value="#37B4FF"/>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="Padding" Value="8,5"/><Setter Property="MinWidth" Value="120"/>
    </Style>
    <Style x:Key="Cartao" TargetType="Border">
      <Setter Property="Background" Value="#0B1F3A"/><Setter Property="CornerRadius" Value="10"/>
      <Setter Property="Padding" Value="18,14"/><Setter Property="Margin" Value="0,0,0,14"/>
      <Setter Property="BorderBrush" Value="#1C3558"/><Setter Property="BorderThickness" Value="1"/>
    </Style>
    <Style x:Key="Titulo" TargetType="TextBlock">
      <Setter Property="FontSize" Value="22"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Margin" Value="0,0,0,4"/>
    </Style>
    <Style x:Key="Subtitulo" TargetType="TextBlock">
      <Setter Property="Foreground" Value="#8DA2C4"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="Margin" Value="0,0,0,14"/>
    </Style>
    <Style x:Key="Secao" TargetType="TextBlock">
      <Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Foreground" Value="#37B4FF"/>
      <Setter Property="Margin" Value="0,0,0,10"/>
    </Style>
  </Window.Resources>

  <Grid Background="#05070D">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <!-- Topo com a marca -->
    <Border Grid.Row="0" Background="#05070D" BorderBrush="#1C3558" BorderThickness="0,0,0,1" Padding="22,14">
      <Grid>
        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
          <TextBlock FontSize="26" FontWeight="Black" FontStyle="Italic" VerticalAlignment="Center">
            <Run Text="EJC" Foreground="#F2F6FF"/><Run Text=" INFORMÁTICA" Foreground="#1457FF"/>
            <TextBlock.Effect><DropShadowEffect Color="#37B4FF" BlurRadius="16" ShadowDepth="0" Opacity="0.85"/></TextBlock.Effect>
          </TextBlock>
          <Border Background="#0B1F3A" BorderBrush="#1457FF" BorderThickness="1" CornerRadius="4" Padding="8,2" Margin="14,4,0,0" VerticalAlignment="Center">
            <TextBlock Text="TOOLBOX" FontWeight="Bold" FontSize="12" Foreground="#37B4FF"/>
          </Border>
        </StackPanel>
        <StackPanel HorizontalAlignment="Right" VerticalAlignment="Center">
          <TextBlock x:Name="txtSistema" HorizontalAlignment="Right" Foreground="#F2F6FF" FontWeight="SemiBold"/>
          <TextBlock x:Name="txtModo" HorizontalAlignment="Right" Foreground="#8DA2C4" FontSize="12"/>
        </StackPanel>
      </Grid>
    </Border>

    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions><ColumnDefinition Width="220"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>

      <!-- Menu lateral -->
      <Border Grid.Column="0" BorderBrush="#1C3558" BorderThickness="0,0,1,0" Padding="0,14,0,0">
        <DockPanel>
          <TextBlock DockPanel.Dock="Bottom" x:Name="txtVersao" Foreground="#4A6A96" FontSize="11" Margin="24,0,0,14"/>
          <StackPanel>
            <RadioButton x:Name="navInstalar" Style="{StaticResource Menu}" Content="Instalar programas" IsChecked="True"/>
            <RadioButton x:Name="navTweaks" Style="{StaticResource Menu}" Content="Tweaks"/>
            <RadioButton x:Name="navWU" Style="{StaticResource Menu}" Content="Windows Update"/>
            <RadioButton x:Name="navApps" Style="{StaticResource Menu}" Content="Remover apps"/>
            <RadioButton x:Name="navIso" Style="{StaticResource Menu}" Content="Criador de ISO"/>
          </StackPanel>
        </DockPanel>
      </Border>

      <Grid Grid.Column="1" Margin="26,20,26,10">

        <!-- ============ INSTALAR ============ -->
        <DockPanel x:Name="pnlInstalar">
          <StackPanel DockPanel.Dock="Top">
            <TextBlock Style="{StaticResource Titulo}" Text="Instalar programas"/>
            <TextBlock Style="{StaticResource Subtitulo}" Text="Marque os programas e clique em Instalar. Tudo vem do site oficial de cada fabricante, pelo winget da Microsoft, que confere a assinatura de cada instalador. Os que já estão no PC aparecem com a etiqueta INSTALADO."/>
            <WrapPanel Margin="0,0,0,14">
              <Grid Width="240" Margin="0,0,12,0">
                <TextBox x:Name="txtBusca" VerticalContentAlignment="Center"/>
                <TextBlock x:Name="txtBuscaDica" Text="Procurar programa..." Foreground="#4A6A96" Margin="11,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
              </Grid>
              <Button x:Name="btnInstalar" Style="{StaticResource BotaoAzul}" Content="Instalar marcados"/>
              <Button x:Name="btnDesinstalar" Style="{StaticResource BotaoContorno}" Content="Desinstalar marcados"/>
              <Button x:Name="btnAtualizarTudo" Style="{StaticResource BotaoContorno}" Content="Atualizar todos os programas"/>
              <Button x:Name="btnLimparProg" Style="{StaticResource BotaoContorno}" Content="Limpar seleção"/>
              <TextBlock x:Name="txtContaProg" Foreground="#8DA2C4" VerticalAlignment="Center"/>
            </WrapPanel>
          </StackPanel>
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <WrapPanel x:Name="wrapProgramas"/>
          </ScrollViewer>
        </DockPanel>

        <!-- ============ TWEAKS ============ -->
        <DockPanel x:Name="pnlTweaks" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top">
            <TextBlock Style="{StaticResource Titulo}" Text="Tweaks"/>
            <TextBlock Style="{StaticResource Subtitulo}" Text="Ajustes de privacidade, desempenho e aparência. A etiqueta ATIVO mostra o que já está ligado neste PC. Desfazer devolve exatamente como estava antes. Os itens AVANÇADO mudam o jeito de usar o PC: leia a explicação antes."/>
            <WrapPanel Margin="0,0,0,14">
              <Button x:Name="btnTwRecomendados" Style="{StaticResource BotaoContorno}" Content="Marcar recomendados"/>
              <Button x:Name="btnTwLimpar" Style="{StaticResource BotaoContorno}" Content="Limpar seleção"/>
              <Button x:Name="btnTwAplicar" Style="{StaticResource BotaoAzul}" Content="Aplicar marcados"/>
              <Button x:Name="btnTwDesfazer" Style="{StaticResource BotaoContorno}" Content="Desfazer marcados"/>
              <CheckBox x:Name="chkTwPonto" Content="Criar ponto de restauração antes" IsChecked="True" VerticalAlignment="Center" Margin="8,0,0,0"/>
            </WrapPanel>
          </StackPanel>
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="stkTweaks"/>
          </ScrollViewer>
        </DockPanel>

        <!-- ============ WINDOWS UPDATE ============ -->
        <ScrollViewer x:Name="pnlWU" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
          <StackPanel MaxWidth="820" HorizontalAlignment="Left">
            <TextBlock Style="{StaticResource Titulo}" Text="Windows Update"/>
            <TextBlock Style="{StaticResource Subtitulo}" Text="Escolha como o Windows deve se atualizar. Dá para voltar ao padrão a qualquer momento."/>
            <Border Style="{StaticResource Cartao}" BorderBrush="#1457FF">
              <StackPanel>
                <TextBlock Text="SITUAÇÃO ATUAL" Foreground="#37B4FF" FontWeight="Bold" FontSize="11"/>
                <TextBlock x:Name="txtWUAtual" FontSize="16" FontWeight="SemiBold" Margin="0,4,0,0" TextWrapping="Wrap"/>
              </StackPanel>
            </Border>
            <RadioButton x:Name="rbWUPadrao" Style="{StaticResource Opcao}">
              <StackPanel>
                <TextBlock Text="Padrão do Windows" FontSize="15" FontWeight="Bold"/>
                <TextBlock Foreground="#8DA2C4" TextWrapping="Wrap" Margin="0,4,0,0" Text="O Windows baixa e instala tudo sozinho, como veio de fábrica. Também desfaz as outras opções."/>
              </StackPanel>
            </RadioButton>
            <RadioButton x:Name="rbWUSeguranca" Style="{StaticResource Opcao}">
              <StackPanel>
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="Só segurança" FontSize="15" FontWeight="Bold"/>
                  <Border Background="#1457FF" CornerRadius="3" Padding="6,1" Margin="10,0,0,0" VerticalAlignment="Center"><TextBlock Text="RECOMENDADO" FontSize="10" FontWeight="Bold"/></Border>
                </StackPanel>
                <TextBlock Foreground="#8DA2C4" TextWrapping="Wrap" Margin="0,4,0,0" Text="Continua recebendo as correções de segurança, mas o PC fica na versão atual do Windows e não recebe as atualizações grandes de versão (que trocam o visual e às vezes trazem problemas)."/>
              </StackPanel>
            </RadioButton>
            <RadioButton x:Name="rbWUPausar" Style="{StaticResource Opcao}">
              <StackPanel>
                <TextBlock Text="Pausar" FontSize="15" FontWeight="Bold"/>
                <TextBlock Foreground="#8DA2C4" TextWrapping="Wrap" Margin="0,4,0,8" Text="Não instala nada durante o tempo escolhido (o máximo que o Windows aceita é 5 semanas). Depois volta sozinho ao normal."/>
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="Pausar por" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <ComboBox x:Name="cmbSemanas" Width="130" SelectedIndex="0">
                    <ComboBoxItem Content="1 semana"/><ComboBoxItem Content="2 semanas"/><ComboBoxItem Content="3 semanas"/>
                    <ComboBoxItem Content="4 semanas"/><ComboBoxItem Content="5 semanas"/>
                  </ComboBox>
                </StackPanel>
              </StackPanel>
            </RadioButton>
            <RadioButton x:Name="rbWUDesativar" Style="{StaticResource Opcao}">
              <StackPanel>
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="Desativar" FontSize="15" FontWeight="Bold"/>
                  <Border Background="#3A2A05" BorderBrush="#F5C542" BorderThickness="1" CornerRadius="3" Padding="6,1" Margin="10,0,0,0" VerticalAlignment="Center"><TextBlock Text="CUIDADO" FontSize="10" FontWeight="Bold" Foreground="#F5C542"/></Border>
                </StackPanel>
                <TextBlock Foreground="#8DA2C4" TextWrapping="Wrap" Margin="0,4,0,0" Text="Para o Windows Update. O PC fica sem correções de segurança, então use só em casos especiais (PC sem internet, máquina de testes) e volte ao padrão depois."/>
              </StackPanel>
            </RadioButton>
            <StackPanel Orientation="Horizontal" Margin="0,6,0,0">
              <Button x:Name="btnWUAplicar" Style="{StaticResource BotaoAzul}" Content="Aplicar a opção escolhida"/>
              <Button x:Name="btnWULimparCache" Style="{StaticResource BotaoContorno}" Content="Limpar cache do Windows Update"/>
              <Button x:Name="btnWUAbrir" Style="{StaticResource BotaoContorno}" Content="Abrir o Windows Update"/>
            </StackPanel>
          </StackPanel>
        </ScrollViewer>

        <!-- ============ REMOVER APPS ============ -->
        <DockPanel x:Name="pnlApps" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top">
            <TextBlock Style="{StaticResource Titulo}" Text="Remover apps de fábrica"/>
            <TextBlock Style="{StaticResource Subtitulo}" Text="Aparecem só os apps que vieram com o Windows e estão instalados neste PC. Ficam sempre protegidos: Bloco de Notas, Paint, Ferramenta de Captura, Calculadora, Fotos, Microsoft Store, Instalador de Aplicativo, Segurança do Windows e as extensões de vídeo e imagem. Qualquer app removido volta se você baixar de novo na Microsoft Store."/>
            <WrapPanel Margin="0,0,0,14">
              <Button x:Name="btnApRecomendados" Style="{StaticResource BotaoContorno}" Content="Marcar recomendados"/>
              <Button x:Name="btnApTodos" Style="{StaticResource BotaoContorno}" Content="Marcar todos" ToolTip="Marca todos os apps da lista. Ficam o Bloco de Notas, o Paint, a Ferramenta de Captura, a Calculadora, o Fotos, a Microsoft Store e as extensões de vídeo e imagem."/>
              <Button x:Name="btnApLimpar" Style="{StaticResource BotaoContorno}" Content="Limpar seleção"/>
              <Button x:Name="btnApRemover" Style="{StaticResource BotaoAzul}" Content="Remover marcados"/>
              <Button x:Name="btnApRecarregar" Style="{StaticResource BotaoContorno}" Content="Atualizar a lista"/>
              <CheckBox x:Name="chkApTodos" Content="Remover também para novos usuários" VerticalAlignment="Center" Margin="8,0,16,0"/>
              <CheckBox x:Name="chkApPonto" Content="Criar ponto de restauração antes" IsChecked="True" VerticalAlignment="Center"/>
            </WrapPanel>
          </StackPanel>
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <WrapPanel x:Name="wrapApps"/>
          </ScrollViewer>
        </DockPanel>

        <!-- ============ CRIADOR DE ISO ============ -->
        <ScrollViewer x:Name="pnlIso" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
          <StackPanel MaxWidth="860" HorizontalAlignment="Left">
            <TextBlock Style="{StaticResource Titulo}" Text="Criador de ISO do Windows 11"/>
            <TextBlock Style="{StaticResource Subtitulo}" Text="Cria um Windows 11 personalizado a partir da ISO oficial da Microsoft, que você mesmo baixa. O programa não baixa nem distribui o Windows, e não mexe na ativação: cada PC continua usando a própria licença."/>

            <Border Style="{StaticResource Cartao}">
              <StackPanel>
                <TextBlock Style="{StaticResource Secao}" Text="1. ISO oficial do Windows 11"/>
                <DockPanel>
                  <Button x:Name="btnIsoEscolher" DockPanel.Dock="Right" Style="{StaticResource BotaoAzul}" Content="Escolher ISO..." Margin="8,0,0,0"/>
                  <TextBox x:Name="txtIso" IsReadOnly="True"/>
                </DockPanel>
                <WrapPanel Margin="0,10,0,0">
                  <Button x:Name="btnIsoBaixar" Style="{StaticResource BotaoContorno}" Content="Baixar no site da Microsoft"/>
                  <Button x:Name="btnIsoHash" Style="{StaticResource BotaoContorno}" Content="Conferir SHA256"/>
                </WrapPanel>
                <TextBox x:Name="txtHash" IsReadOnly="True" Margin="0,10,0,0" FontFamily="Consolas" Visibility="Collapsed"/>
              </StackPanel>
            </Border>

            <Border Style="{StaticResource Cartao}">
              <StackPanel>
                <TextBlock Style="{StaticResource Secao}" Text="2. Edição"/>
                <ComboBox x:Name="cmbEdicao" HorizontalAlignment="Left" MinWidth="420"/>
                <TextBlock Foreground="#8DA2C4" Margin="0,6,0,0" TextWrapping="Wrap" Text="Escolha a mesma edição da licença do PC (Home ou Pro). Só essa edição vai para a ISO nova, que fica menor."/>
              </StackPanel>
            </Border>

            <Border Style="{StaticResource Cartao}">
              <StackPanel>
                <TextBlock Style="{StaticResource Secao}" Text="3. Personalizar"/>
                <TextBlock Text="Apps do Windows que saem da ISO" FontWeight="SemiBold" FontSize="14"/>
                <TextBlock Foreground="#8DA2C4" TextWrapping="Wrap" Margin="0,2,0,8" Text="Marque o que deve sair. Vem pré-marcado igual a este PC (o que você já removeu daqui), mas você pode mudar qualquer item. Se um app marcado não existir na ISO, ele é ignorado. A Microsoft Store, o Instalador de Aplicativo (winget), as bibliotecas deles, Bloco de Notas, Paint, Calculadora, Fotos, Captura e Segurança do Windows ficam sempre e não aparecem aqui."/>
                <WrapPanel Margin="0,0,0,8">
                  <Button x:Name="btnIsoAppsPC" Style="{StaticResource BotaoContorno}" Content="Igual a este PC"/>
                  <Button x:Name="btnIsoAppsRec" Style="{StaticResource BotaoContorno}" Content="Só os recomendados"/>
                  <Button x:Name="btnIsoAppsTodos" Style="{StaticResource BotaoContorno}" Content="Marcar todos"/>
                  <Button x:Name="btnIsoAppsNenhum" Style="{StaticResource BotaoContorno}" Content="Desmarcar todos"/>
                  <TextBlock x:Name="txtIsoContaApps" VerticalAlignment="Center" Foreground="#37B4FF" Margin="8,0,0,0"/>
                </WrapPanel>
                <Border BorderBrush="#1E3A66" BorderThickness="1" CornerRadius="4" Padding="10,8,4,0" Margin="0,0,0,14">
                  <ScrollViewer MaxHeight="280" VerticalScrollBarVisibility="Auto"><WrapPanel x:Name="wrapIsoApps"/></ScrollViewer>
                </Border>

                <TextBlock Text="Programas instalados pelo winget no primeiro login" FontWeight="SemiBold" FontSize="14"/>
                <TextBlock Foreground="#8DA2C4" TextWrapping="Wrap" Margin="0,2,0,8" Text="Marque o que deve ser instalado logo depois do primeiro login no Windows novo (precisa de internet nessa hora). Vem pré-marcado com os programas instalados neste PC e os marcados na aba Instalar programas, mas você pode mudar qualquer item."/>
                <WrapPanel Margin="0,0,0,8">
                  <Button x:Name="btnIsoProgsPC" Style="{StaticResource BotaoContorno}" Content="Igual a este PC"/>
                  <Button x:Name="btnIsoProgsNenhum" Style="{StaticResource BotaoContorno}" Content="Desmarcar todos"/>
                  <TextBlock x:Name="txtIsoContaProgs" VerticalAlignment="Center" Foreground="#37B4FF" Margin="8,0,0,0"/>
                </WrapPanel>
                <Border BorderBrush="#1E3A66" BorderThickness="1" CornerRadius="4" Padding="10,8,4,0" Margin="0,0,0,14">
                  <ScrollViewer MaxHeight="280" VerticalScrollBarVisibility="Auto"><WrapPanel x:Name="wrapIsoProgs"/></ScrollViewer>
                </Border>

                <CheckBox x:Name="chkIsoTweaks" IsChecked="True" Margin="0,0,0,10">
                  <StackPanel><TextBlock Text="Já vir com os tweaks recomendados" FontWeight="SemiBold"/>
                  <TextBlock Foreground="#8DA2C4" TextWrapping="Wrap" Text="Telemetria reduzida, sem propagandas, sem Bing na pesquisa, sem Copilot, extensões de arquivo visíveis e outros."/></StackPanel>
                </CheckBox>
                <CheckBox x:Name="chkIsoConta" Margin="0,0,0,4">
                  <StackPanel><TextBlock Text="Criar conta local (sem obrigar conta Microsoft)" FontWeight="SemiBold"/>
                  <TextBlock Foreground="#8DA2C4" TextWrapping="Wrap" Text="A instalação cria esta conta sem senha. Depois, crie uma senha em Configurações > Contas."/></StackPanel>
                </CheckBox>
                <StackPanel Orientation="Horizontal" Margin="28,4,0,10">
                  <TextBlock Text="Nome da conta:" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <TextBox x:Name="txtConta" Width="200" Text="Usuario"/>
                </StackPanel>
                <CheckBox x:Name="chkIsoRequisitos">
                  <StackPanel><TextBlock Text="Instalar em PC sem TPM 2.0, Secure Boot ou processador compatível" FontWeight="SemiBold"/>
                  <TextBlock Foreground="#F5C542" TextWrapping="Wrap" Text="A Microsoft não dá suporte oficial ao Windows 11 nesses PCs e pode deixar de mandar atualizações para eles. Use em PC antigo por sua conta."/></StackPanel>
                </CheckBox>
              </StackPanel>
            </Border>

            <Border Style="{StaticResource Cartao}">
              <StackPanel>
                <TextBlock Style="{StaticResource Secao}" Text="4. Onde gravar"/>
                <CheckBox x:Name="chkIsoArquivo" Content="Gerar um arquivo .ISO (para Ventoy, Rufus ou máquina virtual)" IsChecked="True" Margin="0,0,0,6"/>
                <DockPanel Margin="28,0,0,12">
                  <Button x:Name="btnIsoSalvar" DockPanel.Dock="Right" Style="{StaticResource BotaoContorno}" Content="Salvar como..." Margin="8,0,0,0"/>
                  <TextBox x:Name="txtIsoSaida"/>
                </DockPanel>
                <CheckBox x:Name="chkIsoUsb" Content="Gravar direto num pendrive (o pendrive é APAGADO por inteiro)" Margin="0,0,0,6"/>
                <StackPanel Orientation="Horizontal" Margin="28,0,0,12">
                  <ComboBox x:Name="cmbUsb" MinWidth="360"/>
                  <Button x:Name="btnUsbAtualizar" Style="{StaticResource BotaoContorno}" Content="Procurar pendrives" Margin="8,0,0,0"/>
                </StackPanel>
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="Pasta de trabalho (precisa de 25 GB livres):" VerticalAlignment="Center" Margin="0,0,8,0" Foreground="#8DA2C4"/>
                  <TextBox x:Name="txtTrabalho" Width="220" Text="C:\EJC-ISO"/>
                </StackPanel>
              </StackPanel>
            </Border>

            <StackPanel Orientation="Horizontal" Margin="0,0,0,20">
              <Button x:Name="btnIsoCriar" Style="{StaticResource BotaoAzul}" Content="Criar Windows 11 personalizado" Padding="22,10" FontSize="14"/>
              <TextBlock Foreground="#8DA2C4" VerticalAlignment="Center" TextWrapping="Wrap" MaxWidth="440" Text="Leva de 20 a 60 minutos, conforme o PC. Pode continuar usando o computador enquanto isso."/>
            </StackPanel>
          </StackPanel>
        </ScrollViewer>
      </Grid>
    </Grid>

    <!-- Registro (log) -->
    <Border x:Name="pnlLog" Grid.Row="2" Height="170" Background="#03050A" BorderBrush="#1C3558" BorderThickness="0,1,0,0" Visibility="Collapsed">
      <TextBox x:Name="txtLog" IsReadOnly="True" Background="Transparent" BorderThickness="0" FontFamily="Consolas" FontSize="12"
               Foreground="#B8C8E4" VerticalScrollBarVisibility="Auto" TextWrapping="Wrap" Padding="18,8"/>
    </Border>

    <!-- Barra de status -->
    <Border Grid.Row="3" Background="#0B1F3A" Padding="18,7">
      <DockPanel>
        <Button x:Name="btnLog" DockPanel.Dock="Right" Style="{StaticResource BotaoContorno}" Content="Mostrar registro" Padding="12,4" Margin="8,0,0,0"/>
        <Button x:Name="btnAbrirLog" DockPanel.Dock="Right" Style="{StaticResource BotaoContorno}" Content="Abrir arquivo de log" Padding="12,4" Margin="8,0,0,0"/>
        <ProgressBar x:Name="barra" DockPanel.Dock="Right" Width="200" Height="6" Background="#05070D" Foreground="#1457FF" BorderThickness="0" Visibility="Hidden"/>
        <TextBlock x:Name="txtStatus" VerticalAlignment="Center" Foreground="#F2F6FF" Text="Pronto."/>
      </DockPanel>
    </Border>
  </Grid>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
$xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object {
    $n = $_.Attributes | Where-Object { $_.LocalName -eq 'Name' } | Select-Object -First 1
    if ($n) { $ui[$n.Value] = $window.FindName($n.Value) }
}

$conversor = New-Object Windows.Media.BrushConverter
function Get-Cor([string]$Hex) { $conversor.ConvertFromString($Hex) }

$ui.txtSistema.Text = '{0} {1} {2}  -  build {3}' -f $Info.Nome, $Info.Edicao, $Info.Versao, $Info.Build
$ui.txtModo.Text = if ($Teste) { 'MODO TESTE: nada é alterado no PC' } else { 'Executando como administrador' }
if ($Teste) { $ui.txtModo.Foreground = Get-Cor '#F5C542' }
$ui.txtVersao.Text = "Versão $Versao  -  ejcinformatica.com.br"

function Show-Msg([string]$Texto, [string]$Botoes = 'OK', [string]$Icone = 'Information') {
    [System.Windows.MessageBox]::Show($window, $Texto, 'EJC Toolbox', $Botoes, $Icone)
}

function New-Etiqueta([string]$Texto, [string]$Fundo, [string]$Frente, [string]$Borda = $null) {
    $b = New-Object Windows.Controls.Border
    $b.Background = Get-Cor $Fundo; $b.CornerRadius = 3; $b.Padding = '6,1'; $b.Margin = '8,0,0,0'
    $b.VerticalAlignment = 'Center'
    if ($Borda) { $b.BorderBrush = Get-Cor $Borda; $b.BorderThickness = 1 }
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Texto; $t.FontSize = 10; $t.FontWeight = 'Bold'; $t.Foreground = Get-Cor $Frente
    $b.Child = $t
    return $b
}

function New-Cartao([string]$Titulo, [double]$Largura = [double]::NaN) {
    $b = New-Object Windows.Controls.Border
    $b.Style = $window.FindResource('Cartao')
    if (-not [double]::IsNaN($Largura)) { $b.Width = $Largura; $b.Margin = '0,0,14,14' }
    $s = New-Object Windows.Controls.StackPanel
    if ($Titulo) {
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = $Titulo; $t.Style = $window.FindResource('Secao')
        [void]$s.Children.Add($t)
    }
    $b.Child = $s
    return $b
}

# Caixa de marcar com nome, etiquetas e descrição (o "Tag" guarda o item)
function New-ItemMarcavel($Item, [string]$Nome, [string]$Desc, [object[]]$Etiquetas = @()) {
    $c = New-Object Windows.Controls.CheckBox
    $c.Margin = '0,0,0,10'; $c.Tag = $Item
    $sp = New-Object Windows.Controls.StackPanel
    $linha = New-Object Windows.Controls.WrapPanel
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Nome; $t.FontWeight = 'SemiBold'; $t.VerticalAlignment = 'Center'
    [void]$linha.Children.Add($t)
    foreach ($e in $Etiquetas) { if ($e) { [void]$linha.Children.Add($e) } }
    [void]$sp.Children.Add($linha)
    if ($Desc) {
        $d = New-Object Windows.Controls.TextBlock
        $d.Text = $Desc; $d.TextWrapping = 'Wrap'; $d.Foreground = Get-Cor '#8DA2C4'; $d.FontSize = 12; $d.Margin = '0,2,0,0'
        [void]$sp.Children.Add($d)
    }
    $c.Content = $sp
    return $c
}

# ================= Tarefas em segundo plano =================
# O trabalho pesado roda num "runspace" separado, para a janela não travar.
$script:Tarefa = $null
$script:FilaTarefas = New-Object System.Collections.Generic.List[hashtable]
$script:BotoesAcao = @($ui.btnInstalar, $ui.btnDesinstalar, $ui.btnAtualizarTudo, $ui.btnTwAplicar, $ui.btnTwDesfazer,
                       $ui.btnWUAplicar, $ui.btnWULimparCache, $ui.btnApRemover, $ui.btnApRecarregar,
                       $ui.btnIsoCriar, $ui.btnIsoHash, $ui.btnIsoEscolher)

function Set-Ocupado([bool]$Sim) {
    foreach ($b in $script:BotoesAcao) { if ($b) { $b.IsEnabled = -not $Sim } }
    $ui.barra.Visibility = if ($Sim) { 'Visible' } else { 'Hidden' }
    if (-not $Sim) { $ui.txtStatus.Text = 'Pronto.' }
}

function Start-Tarefa {
    param([string]$Titulo, [scriptblock]$Codigo, [hashtable]$Argumentos = @{}, [scriptblock]$AoTerminar, [switch]$SomenteLeitura,
          [int]$LimiteSegundos = 0)
    if ($script:Tarefa) {
        # Consultas (só leitura) esperam na fila e rodam assim que a tarefa atual terminar.
        # Antes eram recusadas e a tela ficava "Procurando..." para sempre.
        if ($SomenteLeitura) {
            $iguais = @($script:FilaTarefas | Where-Object { $_.Titulo -eq $Titulo })
            foreach ($x in $iguais) { [void]$script:FilaTarefas.Remove($x) }
            $script:FilaTarefas.Add(@{ Titulo = $Titulo; Codigo = $Codigo; Argumentos = $Argumentos; AoTerminar = $AoTerminar
                                       SomenteLeitura = $true; LimiteSegundos = $LimiteSegundos })
            return
        }
        Show-Msg 'Espere a tarefa atual terminar.' | Out-Null; return
    }
    $ui.txtStatus.Text = "$Titulo..."
    if ($Teste -and -not $SomenteLeitura) {
        Write-Log "$Titulo (MODO TESTE: nada foi alterado)"
        return
    }
    Set-Ocupado $true
    $ui.barra.IsIndeterminate = $true
    $global:EJCSync.Progresso = ''; $global:EJCSync.Porcento = -1
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'; $rs.ThreadOptions = 'ReuseThread'
    $rs.Open()
    $ps = [powershell]::Create(); $ps.Runspace = $rs
    [void]$ps.AddScript({
        param($sync, $raiz, $modulos, $codigo, $argumentos)
        $global:EJCSync = $sync; $global:EJCArquivoLog = $sync.ArquivoLog
        foreach ($m in $modulos) { . (Join-Path $raiz "modulos\$m.ps1") }
        $sb = [scriptblock]::Create($codigo)
        try { & $sb @argumentos }
        catch { Write-Log "ERRO: $($_.Exception.Message)"; [pscustomobject]@{ ErroEJC = $_.Exception.Message } }
    }).AddArgument($global:EJCSync).AddArgument($Raiz).AddArgument($Modulos).AddArgument($Codigo.ToString()).AddArgument($Argumentos)
    $script:Tarefa = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke(); AoTerminar = $AoTerminar; Titulo = $Titulo
                        Inicio = [DateTime]::Now; LimiteSegundos = $LimiteSegundos }
}

# Começa a próxima consulta que estava esperando na fila
function Start-ProximaDaFila {
    if ($script:Tarefa -or -not $script:FilaTarefas.Count) { return }
    $p = $script:FilaTarefas[0]; $script:FilaTarefas.RemoveAt(0)
    Start-Tarefa @p
}

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(200)
$timer.Add_Tick({
    $linha = $null; $novas = New-Object Text.StringBuilder
    while ($global:EJCSync.Fila.TryDequeue([ref]$linha)) { [void]$novas.AppendLine($linha) }
    if ($novas.Length) { $ui.txtLog.AppendText($novas.ToString()); $ui.txtLog.ScrollToEnd() }
    $t = $script:Tarefa
    if (-not $t) { return }
    if ($global:EJCSync.Progresso) { $ui.txtStatus.Text = $global:EJCSync.Progresso }
    if ($global:EJCSync.Porcento -ge 0) { $ui.barra.IsIndeterminate = $false; $ui.barra.Value = $global:EJCSync.Porcento }
    if (-not $t.Handle.IsCompleted -and $t.LimiteSegundos -gt 0 -and ([DateTime]::Now - $t.Inicio).TotalSeconds -gt $t.LimiteSegundos) {
        # Demorou demais: abandona a tarefa (sem esperar por ela) e avisa na tela em vez de ficar procurando para sempre
        $msg = "$($t.Titulo): não respondeu em $($t.LimiteSegundos) segundos."
        Write-Log "ERRO: $msg"
        try { [void]$t.PS.BeginStop($null, $null) } catch { }
        $script:Tarefa = $null
        Set-Ocupado $false
        if ($t.AoTerminar) { try { & $t.AoTerminar $null $msg } catch { Write-Log "ERRO: $($_.Exception.Message)" } }
        Start-ProximaDaFila
        return
    }
    if ($t.Handle.IsCompleted) {
        $res = $null; $falha = $null
        try { $res = $t.PS.EndInvoke($t.Handle) } catch { $falha = $_.Exception.Message; Write-Log "ERRO: $falha" }
        foreach ($e in $t.PS.Streams.Error) { Write-Log "ERRO: $e" }
        $t.PS.Dispose(); $t.RS.Close()
        $script:Tarefa = $null
        Set-Ocupado $false
        $erro = @($res | Where-Object { $_ -and $_.PSObject.Properties['ErroEJC'] }) | Select-Object -First 1
        if ($erro) { $falha = $erro.ErroEJC }
        if ($t.AoTerminar) {
            try { & $t.AoTerminar $res $falha }
            catch { Write-Log "ERRO: $($_.Exception.Message)" }
        }
        Start-ProximaDaFila
    }
})
$timer.Start()

# ================= Navegação =================
$paineis = [ordered]@{ navInstalar = 'pnlInstalar'; navTweaks = 'pnlTweaks'; navWU = 'pnlWU'; navApps = 'pnlApps'; navIso = 'pnlIso' }
foreach ($k in $paineis.Keys) {
    $ui[$k].Add_Checked({
        param($s)
        foreach ($k2 in $paineis.Keys) { $ui[$paineis[$k2]].Visibility = if ($ui[$k2] -eq $s) { 'Visible' } else { 'Collapsed' } }
    })
}

$ui.btnLog.Add_Click({
    if ($ui.pnlLog.Visibility -eq 'Visible') { $ui.pnlLog.Visibility = 'Collapsed'; $ui.btnLog.Content = 'Mostrar registro' }
    else { $ui.pnlLog.Visibility = 'Visible'; $ui.btnLog.Content = 'Esconder registro'; $ui.txtLog.ScrollToEnd() }
})
$ui.btnAbrirLog.Add_Click({ if (Test-Path -LiteralPath $global:EJCArquivoLog) { Start-Process notepad.exe $global:EJCArquivoLog } })
function Show-Log { if ($ui.pnlLog.Visibility -ne 'Visible') { $ui.pnlLog.Visibility = 'Visible'; $ui.btnLog.Content = 'Esconder registro' } }

# ================= Aba INSTALAR =================
$script:ChecksProg = New-Object System.Collections.Generic.List[object]
$script:Cartoes = @{}
foreach ($cat in ($script:Catalogo | Select-Object -ExpandProperty Cat -Unique)) {
    $cartao = New-Cartao $cat 300
    foreach ($p in ($script:Catalogo | Where-Object { $_.Cat -eq $cat })) {
        $etq = New-Etiqueta 'INSTALADO' '#0E3B2A' '#7FE0B0'
        $etq.Visibility = 'Collapsed'
        $c = New-ItemMarcavel $p $p.Nome $p.Desc @($etq)
        $c.Add_Checked({ Update-ContaProg }); $c.Add_Unchecked({ Update-ContaProg })
        [void]$cartao.Child.Children.Add($c)
        $script:ChecksProg.Add([pscustomobject]@{ Item = $p; Check = $c; Etiqueta = $etq; Cartao = $cartao })
    }
    [void]$ui.wrapProgramas.Children.Add($cartao)
}

function Update-ContaProg {
    $n = @($script:ChecksProg | Where-Object { $_.Check.IsChecked }).Count
    $ui.txtContaProg.Text = if ($n) { "$n marcado(s)" } else { '' }
}

function Update-Instalados {
    if (-not (Test-Winget)) {
        Write-Log 'O winget não foi encontrado. Instale o "Instalador de Aplicativo" pela Microsoft Store.'
        $ui.txtStatus.Text = 'winget não encontrado: atualize o "Instalador de Aplicativo" na Microsoft Store.'
        return
    }
    Start-Tarefa 'Verificando os programas instalados' -SomenteLeitura -LimiteSegundos 120 -Codigo { ,(Get-IdsInstalados) } -AoTerminar {
        param($res)
        $ids = $res | Where-Object { $_ -is [System.Collections.Generic.HashSet[string]] } | Select-Object -First 1
        if (-not $ids) { $ids = @($res | ForEach-Object { $_ }) }
        foreach ($x in $script:ChecksProg) {
            $x.Etiqueta.Visibility = if ($ids -contains $x.Item.Id) { 'Visible' } else { 'Collapsed' }
        }
        if (-not $script:IsoProgsMexido) { Set-IsoProgsIgualPC }
    }
}

$ui.txtBusca.Add_TextChanged({
    $f = $ui.txtBusca.Text.Trim()
    $ui.txtBuscaDica.Visibility = if ($f) { 'Collapsed' } else { 'Visible' }
    foreach ($x in $script:ChecksProg) {
        $ok = (-not $f) -or $x.Item.Nome -like "*$f*" -or $x.Item.Desc -like "*$f*" -or $x.Item.Cat -like "*$f*"
        $x.Check.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
    }
    foreach ($cartao in ($script:ChecksProg | Select-Object -ExpandProperty Cartao -Unique)) {
        $vis = @($script:ChecksProg | Where-Object { $_.Cartao -eq $cartao -and $_.Check.Visibility -eq 'Visible' }).Count
        $cartao.Visibility = if ($vis) { 'Visible' } else { 'Collapsed' }
    }
})

$ui.btnLimparProg.Add_Click({ foreach ($x in $script:ChecksProg) { $x.Check.IsChecked = $false } })

$ui.btnInstalar.Add_Click({
    $sel = @($script:ChecksProg | Where-Object { $_.Check.IsChecked } | ForEach-Object { $_.Item })
    if (-not $sel.Count) { Show-Msg 'Marque pelo menos um programa.' | Out-Null; return }
    if ((Show-Msg ("Instalar {0} programa(s)?`n`n{1}" -f $sel.Count, (($sel | ForEach-Object Nome) -join ', ')) 'YesNo' 'Question') -ne 'Yes') { return }
    Show-Log
    Start-Tarefa 'Instalando programas' -Argumentos @{ Itens = $sel } -Codigo { param($Itens) Install-Programas $Itens } -AoTerminar {
        param($res, $erro)
        $falhas = @($res | Where-Object { $_ -is [string] })
        Update-Instalados
        if ($erro) { Show-Msg "Erro: $erro" 'OK' 'Error' | Out-Null }
        elseif ($falhas.Count) { Show-Msg ("Terminou, mas não foi possível instalar: {0}.`n`nVeja os detalhes no registro." -f ($falhas -join ', ')) 'OK' 'Warning' | Out-Null }
        else { Show-Msg 'Pronto! Todos os programas foram instalados.' | Out-Null }
    }
})

$ui.btnDesinstalar.Add_Click({
    $sel = @($script:ChecksProg | Where-Object { $_.Check.IsChecked } | ForEach-Object { $_.Item })
    if (-not $sel.Count) { Show-Msg 'Marque os programas que quer desinstalar.' | Out-Null; return }
    if ((Show-Msg ("Desinstalar {0} programa(s)?`n`n{1}" -f $sel.Count, (($sel | ForEach-Object Nome) -join ', ')) 'YesNo' 'Warning') -ne 'Yes') { return }
    Show-Log
    Start-Tarefa 'Desinstalando programas' -Argumentos @{ Itens = $sel } -Codigo { param($Itens) Uninstall-Programas $Itens } -AoTerminar {
        param($res, $erro)
        Update-Instalados
        $falhas = @($res | Where-Object { $_ -is [string] })
        if ($falhas.Count) { Show-Msg ("Não foi possível desinstalar: {0}." -f ($falhas -join ', ')) 'OK' 'Warning' | Out-Null }
        else { Show-Msg 'Pronto!' | Out-Null }
    }
})

$ui.btnAtualizarTudo.Add_Click({
    if ((Show-Msg 'Atualizar todos os programas do PC que o winget conhece?`n`nAlguns programas podem fechar durante a atualização.'.Replace('`n', "`n") 'YesNo' 'Question') -ne 'Yes') { return }
    Show-Log
    Start-Tarefa 'Atualizando todos os programas' -Codigo { Update-TodosProgramas } -AoTerminar {
        Update-Instalados; Show-Msg 'Atualização terminada. Veja os detalhes no registro.' | Out-Null
    }
})

# ================= Aba TWEAKS =================
$script:ItensTweak = New-Object System.Collections.Generic.List[object]
foreach ($cat in 'Privacidade', 'Desempenho', 'Interface', 'Edge e OneDrive') {
    $cartao = New-Cartao $cat
    foreach ($t in (Get-TweaksDisponiveis | Where-Object { $_.Cat -eq $cat })) {
        $etqNivel = if ($t.Nivel -eq 'Recomendado') { New-Etiqueta 'RECOMENDADO' '#0B1F3A' '#37B4FF' '#1457FF' }
                    else { New-Etiqueta 'AVANÇADO' '#3A2A05' '#F5C542' '#F5C542' }
        $etqAtivo = New-Etiqueta 'ATIVO' '#1457FF' '#F2F6FF'
        $etqAtivo.Visibility = 'Collapsed'
        $etqAcao = if ($t.Acao) { New-Etiqueta 'LIMPEZA' '#12294A' '#8DA2C4' } else { $null }
        $c = New-ItemMarcavel $t $t.Nome $t.Desc @($etqNivel, $etqAcao, $etqAtivo)
        [void]$cartao.Child.Children.Add($c)
        $script:ItensTweak.Add([pscustomobject]@{ T = $t; Check = $c; Ativo = $etqAtivo })
    }
    [void]$ui.stkTweaks.Children.Add($cartao)
}

# Ferramentas rápidas
$cartaoFerr = New-Cartao 'Ferramentas rápidas'
$wp = New-Object Windows.Controls.WrapPanel
function New-BotaoFerramenta([string]$Texto, [scriptblock]$Acao) {
    $b = New-Object Windows.Controls.Button
    $b.Content = $Texto; $b.Style = $window.FindResource('BotaoContorno'); $b.Margin = '0,0,8,8'
    $b.Add_Click($Acao)
    [void]$wp.Children.Add($b)
    return $b
}
$script:BotoesAcao += New-BotaoFerramenta 'Criar ponto de restauração' {
    Show-Log; Start-Tarefa 'Criando ponto de restauração' -Codigo { [void](New-PontoRestauracao 'EJC Toolbox - manual') } -AoTerminar { Show-Msg 'Terminado. Veja o resultado no registro.' | Out-Null }
}
$script:BotoesAcao += New-BotaoFerramenta 'Reparar o Windows (SFC + DISM)' {
    if ((Show-Msg "Verificar e reparar os arquivos do Windows?`n`nLeva de 15 a 40 minutos e usa a internet. Pode continuar usando o PC." 'YesNo' 'Question') -ne 'Yes') { return }
    Show-Log; Start-Tarefa 'Reparando o Windows' -Codigo { Invoke-ReparoWindows } -AoTerminar { Show-Msg 'Reparo terminado. Reinicie o PC.' | Out-Null }
}
$script:BotoesAcao += New-BotaoFerramenta 'Limpar cache de DNS' {
    Show-Log; Start-Tarefa 'Limpando o cache de DNS' -Codigo { Clear-CacheDns }
}
$script:BotoesAcao += New-BotaoFerramenta 'Resetar a rede' {
    if ((Show-Msg "Resetar as configurações de rede?`n`nUse quando a internet não funciona de jeito nenhum. Depois é preciso reiniciar o PC, e redes Wi-Fi com IP fixo ou VPN podem precisar ser configuradas de novo." 'YesNo' 'Warning') -ne 'Yes') { return }
    Show-Log; Start-Tarefa 'Resetando a rede' -Codigo { Reset-Rede } -AoTerminar { Show-Msg 'Pronto. Reinicie o PC.' | Out-Null }
}
foreach ($par in @(@('Painel de Controle', 'control.exe', ''), @('Conexões de rede', 'control.exe', 'ncpa.cpl'),
                   @('Opções de energia', 'control.exe', 'powercfg.cpl'), @('Programas e Recursos', 'control.exe', 'appwiz.cpl'),
                   @('Contas de usuário', 'netplwiz.exe', ''), @('Gerenciador de Dispositivos', 'devmgmt.msc', ''),
                   @('Propriedades do Sistema', 'control.exe', 'sysdm.cpl'))) {
    $a = $par
    [void](New-BotaoFerramenta $a[0] ([scriptblock]::Create("if ('$($a[2])') { Start-Process '$($a[1])' '$($a[2])' } else { Start-Process '$($a[1])' }")))
}
[void]$cartaoFerr.Child.Children.Add($wp)
[void]$ui.stkTweaks.Children.Add($cartaoFerr)

function Update-StatusTweaks {
    foreach ($x in $script:ItensTweak) {
        $s = Get-TweakStatus $x.T
        $x.Ativo.Visibility = if ($s) { 'Visible' } else { 'Collapsed' }
    }
}

$ui.btnTwRecomendados.Add_Click({ foreach ($x in $script:ItensTweak) { $x.Check.IsChecked = ($x.T.Nivel -eq 'Recomendado') } })
$ui.btnTwLimpar.Add_Click({ foreach ($x in $script:ItensTweak) { $x.Check.IsChecked = $false } })

function Start-Tweaks([string]$Modo) {
    $sel = @($script:ItensTweak | Where-Object { $_.Check.IsChecked } | ForEach-Object { $_.T })
    if (-not $sel.Count) { Show-Msg 'Marque pelo menos um ajuste.' | Out-Null; return }
    $verbo = if ($Modo -eq 'Aplicar') { 'Aplicar' } else { 'Desfazer' }
    if ((Show-Msg ("{0} {1} ajuste(s)?" -f $verbo, $sel.Count) 'YesNo' 'Question') -ne 'Yes') { return }
    Show-Log
    Start-Tarefa "$verbo ajustes" -Argumentos @{ Ids = [string[]]($sel | ForEach-Object Id); Modo = $Modo; PontoRestauracao = [bool]$ui.chkTwPonto.IsChecked } `
        -Codigo { param($Ids, $Modo, $PontoRestauracao) Invoke-ListaTweaks -Ids $Ids -Modo $Modo -PontoRestauracao $PontoRestauracao } `
        -AoTerminar {
            param($res, $erro)
            Update-StatusTweaks
            $n = @($res | Where-Object { $_ -is [int] }) | Select-Object -Last 1
            if ($erro) { Show-Msg "Erro: $erro" 'OK' 'Error' | Out-Null }
            elseif ($n) { Show-Msg "Terminou com $n erro(s). Veja os detalhes no registro." 'OK' 'Warning' | Out-Null }
            else { Show-Msg "Pronto!`n`nAlguns ajustes só valem por completo depois de reiniciar o computador." | Out-Null }
        }
}
$ui.btnTwAplicar.Add_Click({ Start-Tweaks 'Aplicar' })
$ui.btnTwDesfazer.Add_Click({ Start-Tweaks 'Desfazer' })

# ================= Aba WINDOWS UPDATE =================
function Update-StatusWU {
    $m = Get-ModoWindowsUpdate
    $ui.txtWUAtual.Text = $m.Texto
    switch ($m.Modo) {
        'Padrao' { $ui.rbWUPadrao.IsChecked = $true }
        'Seguranca' { $ui.rbWUSeguranca.IsChecked = $true }
        'Pausar' { $ui.rbWUPausar.IsChecked = $true }
        'Desativar' { $ui.rbWUDesativar.IsChecked = $true }
    }
}
$ui.btnWUAplicar.Add_Click({
    $modo = if ($ui.rbWUSeguranca.IsChecked) { 'Seguranca' } elseif ($ui.rbWUPausar.IsChecked) { 'Pausar' }
            elseif ($ui.rbWUDesativar.IsChecked) { 'Desativar' } else { 'Padrao' }
    $semanas = $ui.cmbSemanas.SelectedIndex + 1
    if ($modo -eq 'Desativar') {
        if ((Show-Msg "Desativar o Windows Update?`n`nO PC deixa de receber correções de segurança até você voltar ao padrão." 'YesNo' 'Warning') -ne 'Yes') { return }
    }
    Show-Log
    Start-Tarefa 'Configurando o Windows Update' -Argumentos @{ Modo = $modo; Semanas = $semanas } `
        -Codigo { param($Modo, $Semanas) Set-ModoWindowsUpdate -Modo $Modo -Semanas $Semanas } `
        -AoTerminar { param($res, $erro) Update-StatusWU; if ($erro) { Show-Msg "Erro: $erro" 'OK' 'Error' | Out-Null } else { Show-Msg 'Pronto!' | Out-Null } }
})
$ui.btnWULimparCache.Add_Click({
    if ((Show-Msg "Apagar os arquivos de atualização já baixados?`n`nResolve atualizações travadas ou com erro. O Windows baixa de novo o que precisar." 'YesNo' 'Question') -ne 'Yes') { return }
    Show-Log; Start-Tarefa 'Limpando o cache do Windows Update' -Codigo { Clear-CacheWindowsUpdate }
})
$ui.btnWUAbrir.Add_Click({ Start-Process 'ms-settings:windowsupdate' })

# ================= Aba REMOVER APPS =================
$script:ChecksApps = New-Object System.Collections.Generic.List[object]
$script:AppsDestePC = $null   # última lista de apps lida deste PC (usada pelo Criador de ISO)
function Show-Apps($Lista) {
    $ui.wrapApps.Children.Clear(); $script:ChecksApps.Clear()
    if (-not @($Lista).Count) {
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = 'Nenhum app de fábrica da lista está instalado neste PC.'; $t.Foreground = Get-Cor '#8DA2C4'
        [void]$ui.wrapApps.Children.Add($t); return
    }
    foreach ($a in ($Lista | Sort-Object @{ e = { -not $_.Rec } }, Nome)) {
        $b = New-Object Windows.Controls.Border
        $b.Style = $window.FindResource('Cartao'); $b.Width = 300; $b.Margin = '0,0,12,12'; $b.Padding = '14,12,14,2'
        $etq = if ($a.Rec) { New-Etiqueta 'RECOMENDADO' '#0B1F3A' '#37B4FF' '#1457FF' } else { $null }
        $etqP = if (-not $a.NoUsuario) { New-Etiqueta 'SÓ PARA NOVOS USUÁRIOS' '#12294A' '#8DA2C4' } else { $null }
        $c = New-ItemMarcavel $a $a.Nome $a.Desc @($etq, $etqP)
        $b.Child = $c
        [void]$ui.wrapApps.Children.Add($b)
        $script:ChecksApps.Add([pscustomobject]@{ App = $a; Check = $c })
    }
}
function Update-Apps {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = 'Procurando os apps instalados...'; $t.Foreground = Get-Cor '#8DA2C4'
    $ui.wrapApps.Children.Clear(); [void]$ui.wrapApps.Children.Add($t)
    Start-Tarefa 'Procurando os apps instalados' -SomenteLeitura -LimiteSegundos 90 -Codigo { Get-AppsInstalados } -AoTerminar {
        param($res, $erro)
        if ($erro) { Show-ErroApps $erro; return }
        $script:AppsDestePC = @($res | Where-Object { $_ -and $_.Padrao })
        Show-Apps $script:AppsDestePC
        if (-not $script:IsoAppsMexido) { Set-IsoAppsIgualPC -Automatico }
    }
}
function Show-ErroApps([string]$Erro) {
    $ui.wrapApps.Children.Clear(); $script:ChecksApps.Clear()
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = "Não foi possível listar os apps instalados.`n`n$Erro`n`nClique em ""Atualizar a lista"" para tentar de novo. Os detalhes ficam no registro (botão ""Mostrar registro"")."
    $t.TextWrapping = 'Wrap'; $t.Foreground = Get-Cor '#FF8A80'; $t.MaxWidth = 700
    [void]$ui.wrapApps.Children.Add($t)
}
$ui.btnApRecomendados.Add_Click({ foreach ($x in $script:ChecksApps) { $x.Check.IsChecked = [bool]$x.App.Rec } })
$ui.btnApTodos.Add_Click({ foreach ($x in $script:ChecksApps) { $x.Check.IsChecked = $true } })
$ui.btnApLimpar.Add_Click({ foreach ($x in $script:ChecksApps) { $x.Check.IsChecked = $false } })
$ui.btnApRecarregar.Add_Click({ Update-Apps })
$ui.btnApRemover.Add_Click({
    $sel = @($script:ChecksApps | Where-Object { $_.Check.IsChecked } | ForEach-Object { $_.App })
    if (-not $sel.Count) { Show-Msg 'Marque os apps que quer remover.' | Out-Null; return }
    $txt = "Remover {0} app(s)?`n`n{1}`n`nContinuam no PC: Bloco de Notas, Paint, Ferramenta de Captura, Calculadora, Fotos, Microsoft Store, extensões de vídeo e imagem e Segurança do Windows.`n`nPara trazer algum de volta, é só baixar de novo na Microsoft Store." -f $sel.Count, (($sel | ForEach-Object Nome) -join ', ')
    if ((Show-Msg $txt 'YesNo' 'Question') -ne 'Yes') { return }
    Show-Log
    Start-Tarefa 'Removendo apps' -Argumentos @{ Padroes = [string[]]($sel | ForEach-Object Padrao); TodosUsuarios = [bool]$ui.chkApTodos.IsChecked; PontoRestauracao = [bool]$ui.chkApPonto.IsChecked } `
        -Codigo { param($Padroes, $TodosUsuarios, $PontoRestauracao) Remove-AppsFabrica -Padroes $Padroes -TodosUsuarios $TodosUsuarios -PontoRestauracao $PontoRestauracao } `
        -AoTerminar {
            param($res, $erro)
            $n = @($res | Where-Object { $_ -is [int] }) | Select-Object -Last 1
            if ($n) { Show-Msg "Terminou com $n erro(s). Veja os detalhes no registro." 'OK' 'Warning' | Out-Null } else { Show-Msg 'Pronto!' | Out-Null }
            Update-Apps
        }
})

# ================= Aba CRIADOR DE ISO =================
$script:IsoInfo = $null
$ui.btnIsoBaixar.Add_Click({ Start-Process 'https://www.microsoft.com/software-download/windows11' })
$ui.btnIsoEscolher.Add_Click({
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Filter = 'Imagem de disco (*.iso)|*.iso'; $d.Title = 'Escolha a ISO oficial do Windows 11'
    if (-not $d.ShowDialog($window)) { return }
    $ui.txtIso.Text = $d.FileName; $ui.txtHash.Visibility = 'Collapsed'
    $ui.cmbEdicao.Items.Clear()
    if (-not $ui.txtIsoSaida.Text) {
        $ui.txtIsoSaida.Text = Join-Path (Split-Path $d.FileName) 'Windows11-EJC.iso'
    }
    Show-Log
    Start-Tarefa 'Lendo as edições da ISO' -SomenteLeitura -Argumentos @{ Iso = $d.FileName } -Codigo {
        param($Iso)
        try { Open-IsoWindows $Iso } finally { Close-IsoWindows $Iso }
    } -AoTerminar {
        param($res, $erro)
        $info = $res | Where-Object { $_ -and $_.PSObject.Properties['Edicoes'] } | Select-Object -First 1
        if ($erro -or -not $info) { Show-Msg "Não foi possível ler a ISO.`n`n$erro" 'OK' 'Error' | Out-Null; return }
        $script:IsoInfo = $info
        foreach ($e in $info.Edicoes) { [void]$ui.cmbEdicao.Items.Add($e.Texto) }
        $pro = [array]::IndexOf(@($info.Edicoes | ForEach-Object Nome), (@($info.Edicoes | Where-Object { $_.Nome -match 'Pro$' } | ForEach-Object Nome) | Select-Object -First 1))
        $ui.cmbEdicao.SelectedIndex = [math]::Max(0, $pro)
    }
})
$ui.btnIsoHash.Add_Click({
    if (-not $ui.txtIso.Text) { Show-Msg 'Escolha a ISO primeiro.' | Out-Null; return }
    Show-Log
    Start-Tarefa 'Calculando o SHA256' -SomenteLeitura -Argumentos @{ Iso = $ui.txtIso.Text } -Codigo { param($Iso) Get-HashIso $Iso } -AoTerminar {
        param($res)
        $h = @($res | Where-Object { $_ -is [string] }) | Select-Object -Last 1
        if ($h) {
            $ui.txtHash.Text = "SHA256: $h"; $ui.txtHash.Visibility = 'Visible'
            Show-Msg "SHA256 da ISO:`n`n$h`n`nCompare com o valor da página de download da Microsoft (link ""Verify your download"" / ""Verificar o download""). Se for igual, a ISO é original e não foi alterada." | Out-Null
        }
    }
})
$ui.btnIsoSalvar.Add_Click({
    $d = New-Object Microsoft.Win32.SaveFileDialog
    $d.Filter = 'Imagem de disco (*.iso)|*.iso'; $d.FileName = 'Windows11-EJC.iso'
    if ($d.ShowDialog($window)) { $ui.txtIsoSaida.Text = $d.FileName }
})
function Update-Pendrives {
    $ui.cmbUsb.Items.Clear()
    $script:Pendrives = @(Get-PendrivesUsb)
    foreach ($p in $script:Pendrives) { [void]$ui.cmbUsb.Items.Add($p.Texto) }
    if ($script:Pendrives.Count) { $ui.cmbUsb.SelectedIndex = 0 } else { [void]$ui.cmbUsb.Items.Add('Nenhum pendrive encontrado'); $ui.cmbUsb.SelectedIndex = 0 }
}
$ui.btnUsbAtualizar.Add_Click({ Update-Pendrives })

# ---- Listas de escolha do passo 3 (apps que saem e programas do primeiro login) ----
$script:IsoApps = New-Object System.Collections.Generic.List[object]
$script:IsoProgs = New-Object System.Collections.Generic.List[object]
$script:IsoAppsMexido = $false; $script:IsoProgsMexido = $false; $script:IsoAplicando = $true   # depois que você mexe, a sugestão automática não muda mais nada
function Update-ContaIso {
    $ui.txtIsoContaApps.Text = '{0} de {1} marcados' -f @($script:IsoApps | Where-Object { $_.Check.IsChecked }).Count, $script:IsoApps.Count
    $ui.txtIsoContaProgs.Text = '{0} marcado(s)' -f @($script:IsoProgs | Where-Object { $_.Check.IsChecked }).Count
}
foreach ($a in ($script:AppsFabrica | Where-Object { -not (Test-AppProtegido $_.Padrao) } | Sort-Object @{ e = { -not $_.Rec } }, Nome)) {
    $c = New-ItemMarcavel $a $a.Nome $a.Desc
    $c.Width = 250; $c.Margin = '0,0,14,10'; $c.IsChecked = [bool]$a.Rec
    $c.Add_Checked({ if (-not $script:IsoAplicando) { $script:IsoAppsMexido = $true }; Update-ContaIso })
    $c.Add_Unchecked({ if (-not $script:IsoAplicando) { $script:IsoAppsMexido = $true }; Update-ContaIso })
    [void]$ui.wrapIsoApps.Children.Add($c)
    $script:IsoApps.Add([pscustomobject]@{ App = $a; Check = $c })
}
foreach ($p in $script:Catalogo) {
    $c = New-ItemMarcavel $p $p.Nome $p.Cat
    $c.Width = 250; $c.Margin = '0,0,14,10'
    $c.Add_Checked({ if (-not $script:IsoAplicando) { $script:IsoProgsMexido = $true }; Update-ContaIso })
    $c.Add_Unchecked({ if (-not $script:IsoAplicando) { $script:IsoProgsMexido = $true }; Update-ContaIso })
    [void]$ui.wrapIsoProgs.Children.Add($c)
    $script:IsoProgs.Add([pscustomobject]@{ Item = $p; Check = $c })
}
# Sugestão "igual a este PC": saem os apps que já foram removidos daqui e os marcados na aba Remover apps
function Set-IsoAppsIgualPC([switch]$Automatico) {
    if ($null -eq $script:AppsDestePC) {
        if (-not $Automatico) { Show-Msg 'A lista de apps deste PC ainda não carregou. Espere a aba Remover apps mostrar a lista e tente de novo.' | Out-Null }
        return
    }
    $ficam = @($script:AppsDestePC | Where-Object { $_.NoUsuario } | ForEach-Object Padrao)
    $marcados = @($script:ChecksApps | Where-Object { $_.Check.IsChecked } | ForEach-Object { $_.App.Padrao })
    $script:IsoAplicando = $true
    foreach ($x in $script:IsoApps) { $x.Check.IsChecked = ($x.App.Padrao -notin $ficam) -or ($x.App.Padrao -in $marcados) }
    $script:IsoAplicando = $false
    Update-ContaIso
}
# Sugestão "igual a este PC" para programas: os com a etiqueta INSTALADO e os marcados na aba Instalar programas
function Set-IsoProgsIgualPC {
    $sel = @($script:ChecksProg | Where-Object { $_.Check.IsChecked -or $_.Etiqueta.Visibility -eq 'Visible' } | ForEach-Object { $_.Item.Id })
    $script:IsoAplicando = $true
    foreach ($x in $script:IsoProgs) { $x.Check.IsChecked = $x.Item.Id -in $sel }
    $script:IsoAplicando = $false
    Update-ContaIso
}
$ui.btnIsoAppsPC.Add_Click({ $script:IsoAppsMexido = $true; Set-IsoAppsIgualPC })
$ui.btnIsoAppsRec.Add_Click({ $script:IsoAppsMexido = $true; foreach ($x in $script:IsoApps) { $x.Check.IsChecked = [bool]$x.App.Rec }; Update-ContaIso })
$ui.btnIsoAppsTodos.Add_Click({ $script:IsoAppsMexido = $true; foreach ($x in $script:IsoApps) { $x.Check.IsChecked = $true }; Update-ContaIso })
$ui.btnIsoAppsNenhum.Add_Click({ $script:IsoAppsMexido = $true; foreach ($x in $script:IsoApps) { $x.Check.IsChecked = $false }; Update-ContaIso })
$ui.btnIsoProgsPC.Add_Click({ $script:IsoProgsMexido = $true; Set-IsoProgsIgualPC })
$ui.btnIsoProgsNenhum.Add_Click({ $script:IsoProgsMexido = $true; foreach ($x in $script:IsoProgs) { $x.Check.IsChecked = $false }; Update-ContaIso })
$script:IsoAplicando = $false
Update-ContaIso

$ui.btnIsoCriar.Add_Click({
    if (-not $script:IsoInfo) { Show-Msg 'Escolha a ISO oficial do Windows 11 primeiro (passo 1).' | Out-Null; return }
    $ed = $script:IsoInfo.Edicoes[$ui.cmbEdicao.SelectedIndex]
    $saida = if ($ui.chkIsoArquivo.IsChecked) { $ui.txtIsoSaida.Text.Trim() } else { '' }
    if ($ui.chkIsoArquivo.IsChecked -and -not $saida) { Show-Msg 'Escolha onde salvar o arquivo .iso.' | Out-Null; return }
    if ($saida -and $saida -eq $ui.txtIso.Text) { Show-Msg 'O arquivo novo não pode ter o mesmo nome da ISO original.' | Out-Null; return }
    $disco = -1; $textoUsb = ''
    if ($ui.chkIsoUsb.IsChecked) {
        if (-not $script:Pendrives -or $ui.cmbUsb.SelectedIndex -lt 0 -or $ui.cmbUsb.SelectedIndex -ge $script:Pendrives.Count) {
            Show-Msg 'Nenhum pendrive escolhido. Conecte o pendrive e clique em Procurar pendrives.' | Out-Null; return
        }
        $pd = $script:Pendrives[$ui.cmbUsb.SelectedIndex]; $disco = $pd.Numero; $textoUsb = $pd.Texto
    }
    if (-not $saida -and $disco -lt 0) { Show-Msg 'Marque pelo menos uma opção no passo 4 (arquivo .iso ou pendrive).' | Out-Null; return }
    # O que foi escolhido nas duas listas do passo 3
    $selA = @($script:IsoApps | Where-Object { $_.Check.IsChecked } | ForEach-Object App)
    $apps = [string[]]@($selA | ForEach-Object Padrao); $nomesApps = @($selA | ForEach-Object Nome)
    $selP = @($script:IsoProgs | Where-Object { $_.Check.IsChecked } | ForEach-Object Item)
    $progs = [string[]]@($selP | ForEach-Object { '{0}|{1}|{2}' -f $_.Fonte, $_.Id, $_.Nome }); $nomesProgs = @($selP | ForEach-Object Nome)
    $conta = if ($ui.chkIsoConta.IsChecked) { ($ui.txtConta.Text.Trim() -replace '[\\/\[\]:;|=,+*?<>"@]', '') } else { '' }
    if ($ui.chkIsoConta.IsChecked -and -not $conta) { Show-Msg 'Escreva um nome para a conta local.' | Out-Null; return }

    $resumo = "Edição: $($ed.Texto)"
    if ($saida) { $resumo += "`nArquivo: $saida" }
    $resumo += if ($nomesApps.Count) { "`n`nApps que saem ($($nomesApps.Count)): $($nomesApps -join ', ')" } else { "`n`nApps que saem: nenhum (a ISO fica com todos)." }
    $resumo += if ($nomesProgs.Count) { "`n`nProgramas instalados no primeiro login ($($nomesProgs.Count)): $($nomesProgs -join ', ')" } else { "`n`nProgramas no primeiro login: nenhum." }
    if ($disco -ge 0) { $resumo += "`n`nATENÇÃO: o pendrive abaixo será APAGADO por inteiro:`n$textoUsb" }
    if ((Show-Msg "Criar o Windows 11 personalizado?`n`n$resumo" 'YesNo' $(if ($disco -ge 0) { 'Warning' } else { 'Question' })) -ne 'Yes') { return }

    Show-Log
    Start-Tarefa 'Criando o Windows 11 personalizado' -Argumentos @{
        Iso = $ui.txtIso.Text; Indice = $ed.Indice; PastaTrabalho = $ui.txtTrabalho.Text.Trim(); RemoverApps = $apps; Programas = $progs
        AplicarTweaks = [bool]$ui.chkIsoTweaks.IsChecked; ContaLocal = $conta; PularRequisitos = [bool]$ui.chkIsoRequisitos.IsChecked
        SaidaIso = $saida; DiscoUsb = $disco
    } -Codigo {
        param($Iso, $Indice, $PastaTrabalho, $RemoverApps, $Programas, $AplicarTweaks, $ContaLocal, $PularRequisitos, $SaidaIso, $DiscoUsb)
        New-IsoPersonalizada -Iso $Iso -Indice $Indice -PastaTrabalho $PastaTrabalho -RemoverApps $RemoverApps -Programas $Programas -AplicarTweaks $AplicarTweaks `
            -ContaLocal $ContaLocal -PularRequisitos $PularRequisitos -SaidaIso $SaidaIso -DiscoUsb $DiscoUsb
    } -AoTerminar {
        param($res, $erro)
        if ($erro) { Show-Msg "Não foi possível criar.`n`n$erro" 'OK' 'Error' | Out-Null; return }
        $pastaT = $ui.txtTrabalho.Text.Trim()
        if ((Show-Msg "Pronto!`n`n$((@($res | Where-Object { $_ -is [string] })) -join "`n")`n`nApagar a pasta de trabalho $pastaT para liberar espaço?" 'YesNo' 'Information') -eq 'Yes') {
            Remove-PastaTrabalhoIso $pastaT
        }
    }
})

# ================= Início =================
$window.Add_ContentRendered({
    Update-StatusTweaks
    Update-StatusWU
    if (-not $Captura) { Update-Instalados }
    Update-Apps
    Update-Pendrives
})
$window.Add_Closing({
    param($s, $e)
    if ($script:Tarefa) {
        if ((Show-Msg 'Uma tarefa ainda está rodando. Fechar mesmo assim pode deixar o trabalho pela metade.`n`nFechar?'.Replace('`n', "`n") 'YesNo' 'Warning') -ne 'Yes') { $e.Cancel = $true }
    }
})

# Modo captura: salva uma imagem de cada aba (para conferir o visual) e fecha
if ($Captura) {
    $window.Add_ContentRendered({
        New-Item -ItemType Directory -Path $Captura -Force | Out-Null
        $i = 0
        foreach ($k in $paineis.Keys) {
            $i++
            $ui[$k].IsChecked = $true
            if ($i -eq 2) { foreach ($x in $script:ItensTweak) { $x.Check.IsChecked = ($x.T.Nivel -eq 'Recomendado') } }
            $window.UpdateLayout()
            $window.Dispatcher.Invoke([action] {}, [Windows.Threading.DispatcherPriority]::Background)
            $rtb = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$window.ActualWidth), ([int]$window.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
            $rtb.Render($window.Content)
            $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
            $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rtb))
            $fs = [IO.File]::Create((Join-Path $Captura ("{0}-{1}.png" -f $i, $k)))
            $enc.Save($fs); $fs.Close()
        }
        $window.Close()
    })
}

[void]$window.ShowDialog()
$timer.Stop()
