# EJC Toolbox - aba Windows Update
# Modos: Padrao, Seguranca (só correções), Pausar (1 a 5 semanas) e Desativar.
# Só apaga os valores que o próprio EJC Toolbox grava; políticas de empresa (outros valores) ficam intactas.

$script:WUPol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$script:WUAU  = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
$script:WUUX  = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'

$script:WUValoresPolitica = @(
    @($script:WUPol, 'DeferFeatureUpdates'), @($script:WUPol, 'DeferFeatureUpdatesPeriodInDays'),
    @($script:WUPol, 'DeferQualityUpdates'), @($script:WUPol, 'DeferQualityUpdatesPeriodInDays'),
    @($script:WUPol, 'TargetReleaseVersion'), @($script:WUPol, 'TargetReleaseVersionInfo'), @($script:WUPol, 'ProductVersion'),
    @($script:WUAU, 'NoAutoUpdate'), @($script:WUAU, 'AUOptions')
)
$script:WUValoresPausa = 'PauseUpdatesExpiryTime', 'PauseUpdatesStartTime',
                         'PauseFeatureUpdatesStartTime', 'PauseFeatureUpdatesEndTime',
                         'PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime'
# Serviço, tipo de início padrão do Windows (usado se não houver cópia do original)
$script:WUServicos = @( @('wuauserv', 'Manual'), @('UsoSvc', 'Automatic'), @('WaaSMedicSvc', 'Manual') )

function Get-ModoWindowsUpdate {
    $noAuto = Get-RegValor $script:WUAU 'NoAutoUpdate'
    $svc = Get-InicioServico 'wuauserv'
    if (($noAuto -and [int]$noAuto.Valor -eq 1) -or ($svc -and $svc.Start -eq 4)) {
        return [pscustomobject]@{ Modo = 'Desativar'; Texto = 'Desativado: o Windows não procura nem instala atualizações.' }
    }
    $fim = Get-RegValor $script:WUUX 'PauseUpdatesExpiryTime'
    if ($fim) {
        try {
            $data = [datetime]::Parse($fim.Valor, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal -bor [Globalization.DateTimeStyles]::AssumeUniversal)
            if ($data -gt (Get-Date).ToUniversalTime()) {
                return [pscustomobject]@{ Modo = 'Pausar'; Texto = ('Pausado até {0:dd/MM/yyyy}.' -f $data.ToLocalTime()) }
            }
        } catch { }
    }
    $trv = Get-RegValor $script:WUPol 'TargetReleaseVersion'
    $def = Get-RegValor $script:WUPol 'DeferFeatureUpdates'
    if (($trv -and [int]$trv.Valor -eq 1) -or ($def -and [int]$def.Valor -eq 1)) {
        $info = Get-RegValor $script:WUPol 'TargetReleaseVersionInfo'
        $v = if ($info) { " (fica na versão $($info.Valor))" } else { '' }
        return [pscustomobject]@{ Modo = 'Seguranca'; Texto = "Só segurança${v}: recebe correções, sem trocar de versão." }
    }
    return [pscustomobject]@{ Modo = 'Padrao'; Texto = 'Padrão do Windows: atualiza normalmente.' }
}

# Limpa tudo o que o EJC Toolbox pode ter gravado e devolve os serviços ao original
function Reset-WindowsUpdateEJC {
    $b = Get-Backup
    # Só mexe no que tem cópia guardada, ou seja, no que o próprio EJC Toolbox mudou
    foreach ($v in $script:WUValoresPolitica) { if ($b.ContainsKey((Get-ChaveBackup $v[0] $v[1]))) { Restore-RegValor $v[0] $v[1] $null } }
    foreach ($v in $script:WUValoresPausa) { if ($b.ContainsKey((Get-ChaveBackup $script:WUUX $v))) { Restore-RegValor $script:WUUX $v $null } }
    # Serviços: volta o original; se algum estiver desativado sem cópia, volta ao padrão do Windows
    foreach ($s in $script:WUServicos) {
        $i = Get-InicioServico $s[0]
        if ($b.ContainsKey("svc|$($s[0])") -or ($i -and $i.Start -eq 4)) {
            try { Restore-Servico $s[0] $s[1] } catch { Write-Log "    O Windows não deixou mudar o serviço $($s[0]) (protegido)." }
        }
    }
    Start-Service -Name wuauserv -ErrorAction SilentlyContinue
}

function Set-ModoWindowsUpdate {
    param([ValidateSet('Padrao', 'Seguranca', 'Pausar', 'Desativar')][string]$Modo, [int]$Semanas = 1)
    Write-Log "---------- WINDOWS UPDATE: $Modo ----------"
    Reset-WindowsUpdateEJC
    switch ($Modo) {
        'Padrao' {
            Write-Log 'Windows Update voltou ao padrão do Windows.'
        }
        'Seguranca' {
            $info = Get-InfoWindows
            $produto = $info.Nome
            # Fica na versão atual (funciona no Home e no Pro) e adia as correções 4 dias (só Pro e superiores usam o adiamento)
            foreach ($p in @(
                @($script:WUPol, 'TargetReleaseVersion', 1, 'DWord'),
                @($script:WUPol, 'ProductVersion', $produto, 'String'),
                @($script:WUPol, 'TargetReleaseVersionInfo', $info.Versao, 'String'),
                @($script:WUPol, 'DeferFeatureUpdates', 1, 'DWord'),
                @($script:WUPol, 'DeferFeatureUpdatesPeriodInDays', 365, 'DWord'),
                @($script:WUPol, 'DeferQualityUpdates', 1, 'DWord'),
                @($script:WUPol, 'DeferQualityUpdatesPeriodInDays', 4, 'DWord'))) {
                Backup-RegValor $p[0] $p[1]; Set-RegValor $p[0] $p[1] $p[2] $p[3]
            }
            Write-Log "O PC fica no $produto $($info.Versao) e continua recebendo as correções de segurança."
        }
        'Pausar' {
            if ($Semanas -lt 1) { $Semanas = 1 }; if ($Semanas -gt 5) { $Semanas = 5 }
            $agora = (Get-Date).ToUniversalTime()
            $fim = $agora.AddDays(7 * $Semanas)
            $fmt = 'yyyy-MM-ddTHH:mm:ssZ'
            $ini = $agora.ToString($fmt, [Globalization.CultureInfo]::InvariantCulture)
            $ate = $fim.ToString($fmt, [Globalization.CultureInfo]::InvariantCulture)
            foreach ($p in @(@('PauseUpdatesStartTime', $ini), @('PauseUpdatesExpiryTime', $ate),
                             @('PauseFeatureUpdatesStartTime', $ini), @('PauseFeatureUpdatesEndTime', $ate),
                             @('PauseQualityUpdatesStartTime', $ini), @('PauseQualityUpdatesEndTime', $ate))) {
                Backup-RegValor $script:WUUX $p[0]; Set-RegValor $script:WUUX $p[0] $p[1] 'String'
            }
            Write-Log ('Atualizações pausadas até {0:dd/MM/yyyy}.' -f $fim.ToLocalTime())
        }
        'Desativar' {
            Backup-RegValor $script:WUAU 'NoAutoUpdate'; Set-RegValor $script:WUAU 'NoAutoUpdate' 1
            Backup-RegValor $script:WUAU 'AUOptions';    Set-RegValor $script:WUAU 'AUOptions' 1
            foreach ($s in $script:WUServicos) {
                Backup-Servico $s[0]
                try { Set-InicioServico $s[0] 'Disabled' }
                catch { Write-Log "    O Windows não deixou mudar o serviço $($s[0]) (protegido)." }
            }
            Write-Log 'Windows Update desativado. Lembre de voltar ao padrão de vez em quando para receber as correções de segurança.'
        }
    }
    $m = Get-ModoWindowsUpdate
    Write-Log "Situação agora: $($m.Texto)"
    return $m
}
