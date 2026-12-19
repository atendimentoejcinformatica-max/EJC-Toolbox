# EJC Toolbox - teste automático (precisa de administrador)
# Para cada tweak: anota os valores, aplica, confere, desfaz e confere se voltou EXATAMENTE ao que era.
# Uso: powershell -ExecutionPolicy Bypass -File .\testes\Testar-Tudo.ps1 -Saida C:\pasta [-Partes Tweaks,WU,Apps,Programas,Ponto]
param(
    [Parameter(Mandatory)][string]$Saida,
    [string[]]$Partes = @('Tweaks', 'WU', 'Apps', 'Programas', 'Ponto'),
    [string[]]$SoTweaks = @()
)
$ErrorActionPreference = 'Continue'
$raiz = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
New-Item -ItemType Directory -Path $Saida -Force | Out-Null
$global:EJCArquivoLog = Join-Path $Saida 'ejc-toolbox.log'
foreach ($m in 'Base', 'Catalogo', 'Tweaks', 'WindowsUpdate', 'Apps', 'CriadorISO') { . (Join-Path $raiz "modulos\$m.ps1") }
$rel = Join-Path $Saida 'relatorio.txt'
function Out-Rel([string]$t) { Add-Content -LiteralPath $rel -Value $t -Encoding UTF8; Write-Host $t }
$falhas = 0
function Test-Ok([bool]$cond, [string]$txt) { if ($cond) { Out-Rel "  OK    $txt" } else { $script:falhas++; Out-Rel "  FALHA $txt" } }

Out-Rel ("Teste EJC Toolbox - {0:dd/MM/yyyy HH:mm} - {1}" -f (Get-Date), (Get-InfoWindows | ForEach-Object { "$($_.Nome) $($_.Edicao) $($_.Versao) build $($_.Build)" }))

# ---------- Cópia de segurança do registro antes de qualquer teste ----------
$bk = Join-Path $Saida 'backup-registro'
New-Item -ItemType Directory -Path $bk -Force | Out-Null
$i = 0
foreach ($k in 'HKCU\Software\Policies', 'HKLM\SOFTWARE\Policies', 'HKCU\Control Panel', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer',
               'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings',
               'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize', 'HKCU\System\GameConfigStore',
               'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location',
               'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power', 'HKU\.DEFAULT\Control Panel\Keyboard') {
    $i++; & reg.exe export $k (Join-Path $bk ("{0:D2}.reg" -f $i)) /y 2>&1 | Out-Null
}
& powercfg.exe /getactivescheme > (Join-Path $bk 'energia.txt')
Get-Service DiagTrack, wuauserv, UsoSvc, WaaSMedicSvc -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType | Out-File (Join-Path $bk 'servicos.txt')
Out-Rel "Cópia de segurança do registro em $bk"
$backupInicial = (Get-Backup).Count
Out-Rel "Entradas no arquivo de valores originais antes do teste: $backupInicial"

# Fotografia de tudo o que um tweak toca
function Get-Foto($t) {
    $f = [ordered]@{}
    foreach ($r in $t.Reg) {
        $v = Get-RegValor $r.C $r.N
        $f["$($r.C)\$($r.N)"] = if ($null -eq $v) { '(não existe)' } elseif ($v.Valor -is [byte[]]) { 'bin:' + (($v.Valor | ForEach-Object { '{0:X2}' -f $_ }) -join ' ') + " [$($v.Tipo)]" } else { "$($v.Valor) [$($v.Tipo)]" }
    }
    foreach ($s in $t.Svc) { $x = Get-InicioServico $s.N; $f["svc:$($s.N)"] = if ($x) { "$($x.Start)/$($x.Atrasado)" } else { '(não existe)' } }
    switch ($t.Id) {
        'menuclassico' { $f['chave'] = Test-Path -LiteralPath 'Registry::HKEY_CURRENT_USER\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}' }
        'energia'      { $f['plano'] = ((powercfg.exe /getactivescheme) -join ' ') }
        'hibernacao'   { $f['hib'] = (Get-RegValor 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled').Valor }
        'onedrive'     { $f['instalado'] = [bool](Get-CaminhoOneDrive) }
    }
    return $f
}
function Compare-Foto($a, $b) {
    $dif = @()
    foreach ($k in $a.Keys) { if ([string]$a[$k] -ne [string]$b[$k]) { $dif += "$k : antes='$($a[$k])' depois='$($b[$k])'" } }
    return $dif
}

# ================= TWEAKS =================
if ($Partes -contains 'Tweaks') {
    Out-Rel "`n===== TWEAKS ====="
    foreach ($t in Get-TweaksDisponiveis) {
        if ($SoTweaks.Count -and $SoTweaks -notcontains $t.Id) { continue }
        Out-Rel "[$($t.Id)] $($t.Nome)"
        if ($t.Acao) {
            # A limpeza roda numa pasta de teste, para não apagar temporários de verdade
            $tmp = Join-Path $Saida 'temp-falso'
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            1..5 | ForEach-Object { Set-Content -LiteralPath (Join-Path $tmp "lixo$_.tmp") -Value ('x' * 100000) }
            $velho = $env:TEMP; $env:TEMP = $tmp
            $sysTemp = Join-Path $env:SystemRoot 'Temp'
            try {
                # Troca temporariamente o Windows\Temp por uma pasta falsa também
                $codigo = $t.Aplicar.ToString() -replace [regex]::Escape("(Join-Path `$env:SystemRoot 'Temp')"), "'$tmp'"
                if ($codigo -match 'SystemRoot') { Out-Rel '  (não consegui isolar a pasta Windows\Temp: teste da limpeza pulado)'; continue }
                & ([scriptblock]::Create($codigo))
            } finally { $env:TEMP = $velho }
            Test-Ok (@(Get-ChildItem -LiteralPath $tmp -Force).Count -eq 0) 'limpeza apagou os arquivos da pasta de teste'
            continue
        }
        $s0 = Get-TweakStatus $t
        $f0 = Get-Foto $t
        try { Invoke-Tweak $t 'Aplicar'; $okA = $true } catch { $okA = $false; Out-Rel "  erro ao aplicar: $($_.Exception.Message)"; Out-Rel ("        em: " + $_.InvocationInfo.PositionMessage) }
        Test-Ok $okA 'aplicou sem erro'
        Test-Ok ((Get-TweakStatus $t) -eq $true) 'ficou ATIVO depois de aplicar'
        try { Invoke-Tweak $t 'Desfazer'; $okD = $true } catch { $okD = $false; Out-Rel "  erro ao desfazer: $($_.Exception.Message)" }
        Test-Ok $okD 'desfez sem erro'
        $f1 = Get-Foto $t
        $dif = @(Compare-Foto $f0 $f1)
        Test-Ok ($dif.Count -eq 0) 'voltou exatamente ao valor original'
        foreach ($d in $dif) { Out-Rel "        $d" }
        Test-Ok ((Get-TweakStatus $t) -eq $s0) "situação voltou a '$s0'"
    }
}

# ================= WINDOWS UPDATE =================
if ($Partes -contains 'WU') {
    Out-Rel "`n===== WINDOWS UPDATE ====="
    $fake = [pscustomobject]@{ Id = 'wu'; Reg = @(
            $script:WUValoresPolitica | ForEach-Object { @{ C = $_[0]; N = $_[1] } }
            $script:WUValoresPausa | ForEach-Object { @{ C = $script:WUUX; N = $_ } })
        Svc = @($script:WUServicos | ForEach-Object { @{ N = $_[0] } }) }
    $f0 = Get-Foto $fake
    $m0 = (Get-ModoWindowsUpdate).Modo
    Out-Rel "Modo inicial: $m0"
    foreach ($modo in 'Seguranca', 'Pausar', 'Desativar', 'Seguranca', 'Padrao') {
        $r = Set-ModoWindowsUpdate -Modo $modo -Semanas 2
        Test-Ok ($r.Modo -eq $modo) "modo $modo ficou ativo ($($r.Texto))"
        if ($modo -eq 'Desativar') {
            $wu = Get-InicioServico 'wuauserv'; $uso = Get-InicioServico 'UsoSvc'; $med = Get-InicioServico 'WaaSMedicSvc'
            Out-Rel "        serviços: wuauserv=$($wu.Start) UsoSvc=$($uso.Start) WaaSMedicSvc=$($med.Start) (4 = desativado)"
            Test-Ok ($wu.Start -eq 4) 'serviço wuauserv desativado'
        }
    }
    $f1 = Get-Foto $fake
    $dif = @(Compare-Foto $f0 $f1)
    Test-Ok ($dif.Count -eq 0) 'Padrão devolveu exatamente os valores originais'
    foreach ($d in $dif) { Out-Rel "        $d" }
    Test-Ok ((Get-Service wuauserv).Status -ne $null) 'serviço wuauserv existe e responde'
}

# ================= APPS =================
if ($Partes -contains 'Apps') {
    Out-Rel "`n===== REMOVER APPS (Paciência, depois reinstala pela Store) ====="
    $antes = @(Get-AppxPackage -Name 'Microsoft.MicrosoftSolitaireCollection')
    if (-not $antes.Count) { Out-Rel '  (Paciência não está instalada: teste pulado)' }
    else {
        $e = Remove-AppsFabrica -Padroes @('Microsoft.MicrosoftSolitaireCollection') -TodosUsuarios $false -PontoRestauracao $false
        Test-Ok ($e -eq 0) 'removeu sem erro'
        Test-Ok (@(Get-AppxPackage -Name 'Microsoft.MicrosoftSolitaireCollection').Count -eq 0) 'app sumiu do PC'
        # Reinstala a partir da cópia que o Windows guarda para novos usuários; se não houver, tenta pela Store
        $prov = Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq 'Microsoft.MicrosoftSolitaireCollection' } | Select-Object -First 1
        if ($prov) {
            $manifesto = [Environment]::ExpandEnvironmentVariables($prov.InstallLocation)
            try { Add-AppxPackage -Register $manifesto -DisableDevelopmentMode -ErrorAction Stop } catch { Out-Rel "        $($_.Exception.Message)" }
        } else {
            [void](Invoke-Comando winget.exe @('install', '--id', '9WZDNCRFHWD2', '--source', 'msstore', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity'))
        }
        Start-Sleep -Seconds 3
        $voltou = @(Get-AppxPackage -Name 'Microsoft.MicrosoftSolitaireCollection').Count -gt 0
        Test-Ok $voltou 'app voltou (reinstalado)'
        if (-not $voltou) { Out-Rel '        Abra a Microsoft Store, procure "Microsoft Solitaire Collection" e clique em Obter.' }
    }
}

# ================= PROGRAMAS =================
if ($Partes -contains 'Programas') {
    Out-Rel "`n===== INSTALAR / DESINSTALAR (SumatraPDF) ====="
    $p = $script:Catalogo | Where-Object { $_.Id -eq 'SumatraPDF.SumatraPDF' }
    $jaTinha = (Get-IdsInstalados).Contains($p.Id)
    if ($jaTinha) { Out-Rel '  (SumatraPDF já estava instalado: teste pulado para não remover)' }
    else {
        $e = @(Install-Programas @($p))
        Test-Ok ($e.Count -eq 0) 'instalou sem erro'
        Test-Ok ((Get-IdsInstalados).Contains($p.Id)) 'aparece como instalado'
        $e = @(Uninstall-Programas @($p))
        Test-Ok ($e.Count -eq 0) 'desinstalou sem erro'
        Test-Ok (-not (Get-IdsInstalados).Contains($p.Id)) 'sumiu da lista de instalados'
    }
}

# ================= PONTO DE RESTAURAÇÃO =================
if ($Partes -contains 'Ponto') {
    Out-Rel "`n===== PONTO DE RESTAURAÇÃO ====="
    $antes = @(Get-ComputerRestorePoint -ErrorAction SilentlyContinue).Count
    $ok = New-PontoRestauracao 'EJC Toolbox - teste'
    $depois = @(Get-ComputerRestorePoint -ErrorAction SilentlyContinue).Count
    Test-Ok ($ok -and $depois -gt $antes) "criou ponto de restauração ($antes -> $depois)"
}

Out-Rel ("`nEntradas no arquivo de valores originais depois do teste: {0} (antes: {1})" -f (Get-Backup).Count, $backupInicial)
Out-Rel "TOTAL DE FALHAS: $falhas"
