# EJC Toolbox - funções básicas (log, registro do Windows, serviços e cópia de segurança)
# Este arquivo é carregado pela janela principal e também pelas tarefas que rodam em segundo plano.

$script:PastaDados = Join-Path $env:ProgramData 'EJC-Toolbox'
$script:ArquivoBackup = Join-Path $script:PastaDados 'valores-originais.json'
if (-not $global:EJCArquivoLog) {
    $global:EJCArquivoLog = Join-Path $env:TEMP ('EJC-Toolbox_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
}

# ---------------- Log ----------------
# As mensagens vão para o arquivo de log e, se a janela estiver aberta, para o painel de registro.
function Write-Log {
    param([string]$Texto)
    $linha = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $Texto
    try { Add-Content -LiteralPath $global:EJCArquivoLog -Value $linha -Encoding UTF8 } catch { }
    if ($global:EJCSync -and $global:EJCSync.Fila) { $global:EJCSync.Fila.Enqueue($linha) }
    elseif (-not $global:EJCSync) { Write-Host $linha }
}

function Set-Progresso {
    param([string]$Texto, [int]$Porcento = -1)
    if ($global:EJCSync) { $global:EJCSync.Progresso = $Texto; $global:EJCSync.Porcento = $Porcento }
}

# ---------------- Caminhos do registro ----------------
# Aceita 'HKLM:\...', 'HKCU:\...' ou 'Registry::HKEY_USERS\...' e devolve um caminho que o PowerShell entende.
function ConvertTo-CaminhoReg {
    param([string]$Caminho)
    if ($Caminho -match '^Registry::') { return $Caminho }
    $Caminho = $Caminho -replace '^HKLM:\\', 'Registry::HKEY_LOCAL_MACHINE\' `
                        -replace '^HKCU:\\', 'Registry::HKEY_CURRENT_USER\' `
                        -replace '^HKU:\\',  'Registry::HKEY_USERS\'
    return $Caminho
}

# Lê um valor. Devolve $null se não existir. '(Default)' lê o valor padrão da chave.
function Get-RegValor {
    param([string]$Caminho, [string]$Nome)
    $c = ConvertTo-CaminhoReg $Caminho
    if (-not (Test-Path -LiteralPath $c)) { return $null }
    try {
        $chave = Get-Item -LiteralPath $c -ErrorAction Stop
        $n = if ($Nome -eq '(Default)') { '' } else { $Nome }
        if ($chave.GetValueNames() -notcontains $n) { return $null }
        return [pscustomobject]@{
            Valor = $chave.GetValue($n, $null, 'DoNotExpandEnvironmentNames')
            Tipo  = [string]$chave.GetValueKind($n)
        }
    } catch { return $null }
}

function Set-RegValor {
    param([string]$Caminho, [string]$Nome, $Valor, [string]$Tipo = 'DWord')
    $c = ConvertTo-CaminhoReg $Caminho
    if (-not (Test-Path -LiteralPath $c)) { New-Item -Path $c -Force -ErrorAction Stop | Out-Null }
    if ($Tipo -eq 'Binary' -and $Valor -is [string]) {
        $Valor = [byte[]]($Valor -split '[ ,]+' | Where-Object { $_ } | ForEach-Object { [Convert]::ToByte($_, 16) })
    }
    if ($Nome -eq '(Default)') {
        Set-Item -LiteralPath $c -Value $Valor -Force -ErrorAction Stop
        return
    }
    try {
        New-ItemProperty -LiteralPath $c -Name $Nome -Value $Valor -PropertyType $Tipo -Force -ErrorAction Stop | Out-Null
    } catch [System.UnauthorizedAccessException], [System.Security.SecurityException] {
        # Segundo caminho: o reg.exe às vezes consegue gravar onde o PowerShell é barrado
        $chave = $c -replace '^Registry::', ''
        $t = switch ($Tipo) { 'String' { 'REG_SZ' } 'ExpandString' { 'REG_EXPAND_SZ' } 'Binary' { 'REG_BINARY' } 'QWord' { 'REG_QWORD' } default { 'REG_DWORD' } }
        $d = if ($Valor -is [byte[]]) { ($Valor | ForEach-Object { '{0:X2}' -f $_ }) -join '' } else { [string]$Valor }
        & reg.exe add $chave /v $Nome /t $t /d $d /f 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "O Windows não deixou gravar $chave\$Nome (área protegida)." }
    }
}

function Remove-RegValor {
    param([string]$Caminho, [string]$Nome)
    $c = ConvertTo-CaminhoReg $Caminho
    if (Test-Path -LiteralPath $c) {
        Remove-ItemProperty -LiteralPath $c -Name $Nome -Force -ErrorAction SilentlyContinue
    }
}

# Compara dois valores do registro (números, textos ou binários).
function Test-ValorIgual {
    param($A, $B)
    if ($null -eq $A -or $null -eq $B) { return ($null -eq $A -and $null -eq $B) }
    if ($A -is [array] -or $B -is [array]) {
        # Binário: aceita lista de bytes ou texto em hexadecimal ("90 12 03 80")
        $a1 = if ($A -is [string]) { @($A -split '[ ,]+' | Where-Object { $_ } | ForEach-Object { [Convert]::ToInt32($_, 16) }) } else { @($A | ForEach-Object { [int]$_ }) }
        $b1 = if ($B -is [string]) { @($B -split '[ ,]+' | Where-Object { $_ } | ForEach-Object { [Convert]::ToInt32($_, 16) }) } else { @($B | ForEach-Object { [int]$_ }) }
        return (($a1 -join ',') -eq ($b1 -join ','))
    }
    return ([string]$A -eq [string]$B)
}

# ---------------- Cópia de segurança dos valores originais ----------------
# Antes de mudar um valor, o programa guarda como ele estava. O "Desfazer" devolve exatamente isso.
function Get-Backup {
    if (Test-Path -LiteralPath $script:ArquivoBackup) {
        try {
            $obj = Get-Content -LiteralPath $script:ArquivoBackup -Raw -Encoding UTF8 | ConvertFrom-Json
            $h = @{}
            foreach ($p in $obj.PSObject.Properties) { $h[$p.Name] = $p.Value }
            return $h
        } catch { }
    }
    return @{}
}

function Save-Backup {
    param([hashtable]$Dados)
    if (-not (Test-Path -LiteralPath $script:PastaDados)) { New-Item -ItemType Directory -Path $script:PastaDados -Force | Out-Null }
    $Dados | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:ArquivoBackup -Encoding UTF8
}

function Get-ChaveBackup { param([string]$Caminho, [string]$Nome) ('reg|{0}|{1}' -f (ConvertTo-CaminhoReg $Caminho), $Nome) }

# Guarda o valor atual (só da primeira vez; assim o original nunca se perde).
function Backup-RegValor {
    param([string]$Caminho, [string]$Nome)
    $b = Get-Backup
    $k = Get-ChaveBackup $Caminho $Nome
    if ($b.ContainsKey($k)) { return }
    $atual = Get-RegValor $Caminho $Nome
    if ($null -eq $atual) {
        $b[$k] = @{ Existia = $false }
    } else {
        $v = $atual.Valor
        if ($v -is [byte[]]) { $v = ($v | ForEach-Object { '{0:X2}' -f $_ }) -join ' ' }
        $b[$k] = @{ Existia = $true; Valor = $v; Tipo = $atual.Tipo }
    }
    Save-Backup $b
}

# Devolve o valor guardado. Se não houver cópia, usa o padrão do Windows ($Padrao = $null quer dizer "apagar").
function Restore-RegValor {
    param([string]$Caminho, [string]$Nome, $Padrao, [string]$Tipo = 'DWord')
    $b = Get-Backup
    $k = Get-ChaveBackup $Caminho $Nome
    if ($b.ContainsKey($k)) {
        $o = $b[$k]
        if ($o.Existia) {
            $tipoOriginal = switch ($o.Tipo) { 'ExpandString' { 'ExpandString' } 'String' { 'String' } 'Binary' { 'Binary' } 'QWord' { 'QWord' } 'MultiString' { 'MultiString' } default { 'DWord' } }
            Set-RegValor $Caminho $Nome $o.Valor $tipoOriginal
        } else {
            Remove-RegValor $Caminho $Nome
        }
        $b.Remove($k); Save-Backup $b
    } elseif ($null -eq $Padrao) {
        Remove-RegValor $Caminho $Nome
    } else {
        Set-RegValor $Caminho $Nome $Padrao $Tipo
    }
}

# Mesma ideia para serviços: guarda o tipo de inicialização original.
function Get-InicioServico {
    param([string]$Nome)
    $v = Get-RegValor "HKLM:\SYSTEM\CurrentControlSet\Services\$Nome" 'Start'
    if ($null -eq $v) { return $null }
    $atraso = Get-RegValor "HKLM:\SYSTEM\CurrentControlSet\Services\$Nome" 'DelayedAutostart'
    return [pscustomobject]@{ Start = [int]$v.Valor; Atrasado = ($atraso -and [int]$atraso.Valor -eq 1) }
}

function Backup-Servico {
    param([string]$Nome)
    $b = Get-Backup
    $k = "svc|$Nome"
    if ($b.ContainsKey($k)) { return }
    $i = Get-InicioServico $Nome
    if ($null -eq $i) { return }
    $b[$k] = @{ Start = $i.Start; Atrasado = $i.Atrasado }
    Save-Backup $b
}

# Inicio: 'Automatic', 'Manual' ou 'Disabled'.
function Set-InicioServico {
    param([string]$Nome, [string]$Inicio)
    if (-not (Get-Service -Name $Nome -ErrorAction SilentlyContinue)) { Write-Log "    (serviço $Nome não existe neste Windows)"; return }
    if ($Inicio -eq 'Disabled') { Stop-Service -Name $Nome -Force -ErrorAction SilentlyContinue }
    try {
        Set-Service -Name $Nome -StartupType $Inicio -ErrorAction Stop
    } catch {
        # Alguns serviços protegidos só aceitam a mudança direto no registro
        $n = switch ($Inicio) { 'Automatic' { 2 } 'Manual' { 3 } default { 4 } }
        Set-RegValor "HKLM:\SYSTEM\CurrentControlSet\Services\$Nome" 'Start' $n
    }
}

function Restore-Servico {
    param([string]$Nome, [string]$Padrao)
    if (-not (Get-Service -Name $Nome -ErrorAction SilentlyContinue)) { return }
    $b = Get-Backup
    $k = "svc|$Nome"
    if ($b.ContainsKey($k)) {
        $o = $b[$k]
        $inicio = switch ([int]$o.Start) { 2 { 'Automatic' } 3 { 'Manual' } 4 { 'Disabled' } default { $null } }
        if ($inicio) { Set-InicioServico $Nome $inicio }
        else { Set-RegValor "HKLM:\SYSTEM\CurrentControlSet\Services\$Nome" 'Start' ([int]$o.Start) }
        if ($o.Atrasado) { & sc.exe config $Nome start= delayed-auto | Out-Null }
        $b.Remove($k); Save-Backup $b
    } elseif ($Padrao) {
        Set-InicioServico $Nome $Padrao
    }
    $i = Get-InicioServico $Nome
    if ($i -and $i.Start -eq 2) { Start-Service -Name $Nome -ErrorAction SilentlyContinue }
}

# Guarda/lê um valor qualquer (por exemplo o plano de energia que estava ativo).
function Set-BackupLivre { param([string]$Chave, $Valor) $b = Get-Backup; if (-not $b.ContainsKey("livre|$Chave")) { $b["livre|$Chave"] = $Valor; Save-Backup $b } }
function Get-BackupLivre { param([string]$Chave) $b = Get-Backup; if ($b.ContainsKey("livre|$Chave")) { $b["livre|$Chave"] } else { $null } }
function Clear-BackupLivre { param([string]$Chave) $b = Get-Backup; if ($b.ContainsKey("livre|$Chave")) { $b.Remove("livre|$Chave"); Save-Backup $b } }

# ---------------- Outros ----------------
function Restart-Explorer {
    Write-Log 'Reiniciando o Explorador do Windows (a barra de tarefas pisca um instante)...'
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
}

function New-PontoRestauracao {
    param([string]$Motivo = 'EJC Toolbox')
    Write-Log 'Criando ponto de restauração do Windows (pode levar até 1 minuto)...'
    try {
        $sr = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
        Set-RegValor $sr 'SystemRestorePointCreationFrequency' 0
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description ('{0} {1}' -f $Motivo, (Get-Date -Format 'dd/MM/yyyy HH:mm')) -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        Write-Log '    Ponto de restauração criado.'
        return $true
    } catch {
        Write-Log "    Não foi possível criar o ponto de restauração: $($_.Exception.Message)"
        return $false
    }
}

# Roda um programa de linha de comando e manda cada linha da saída para o log.
function Invoke-Comando {
    param([string]$Arquivo, [string[]]$Argumentos, [switch]$Silencioso)
    $saida = & $Arquivo @Argumentos 2>&1
    $codigo = $LASTEXITCODE
    if (-not $Silencioso) {
        foreach ($l in $saida) {
            $t = ([string]$l).Trim()
            # A saída do winget e do DISM traz barras de progresso: mostra só as linhas com texto
            if ($t -and $t -notmatch '^[\s\-\\|/█▒░■=\.\d%]*$') { Write-Log "    $t" }
        }
    }
    return $codigo
}

function Get-InfoWindows {
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = [int]$cv.CurrentBuild
    $nome = if ($build -ge 22000) { 'Windows 11' } else { 'Windows 10' }
    $ed = switch ($cv.EditionID) { 'Professional' { 'Pro' } 'Core' { 'Home' } 'CoreSingleLanguage' { 'Home Single Language' } 'Enterprise' { 'Enterprise' } 'Education' { 'Education' } default { $cv.EditionID } }
    $ver = if ($cv.DisplayVersion) { $cv.DisplayVersion } else { $cv.ReleaseId }
    [pscustomobject]@{ Nome = $nome; Edicao = $ed; EditionID = $cv.EditionID; Versao = $ver; Build = $build; EhWin11 = ($build -ge 22000) }
}
