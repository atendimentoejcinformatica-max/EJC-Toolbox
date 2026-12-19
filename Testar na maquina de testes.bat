@echo off
rem EJC Toolbox - teste automatico. USE SO NA MAQUINA DE TESTES (maquina virtual).
rem Aplica e desfaz cada tweak, testa o Windows Update, remove e reinstala a Paciencia,
rem instala e desinstala o SumatraPDF e cria um ponto de restauracao.
rem O relatorio fica na Area de Trabalho, na pasta "Teste EJC Toolbox".
echo.
echo  ATENCAO: este teste MUDA configuracoes do Windows (e desfaz em seguida).
echo  Use so na maquina de testes, nunca no seu PC de uso.
echo.
choice /C SN /M "Esta e a maquina de testes? (S = sim, N = nao)"
if errorlevel 2 exit /b
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -Verb RunAs -Wait -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File \"%~dp0testes\Testar-Tudo.ps1\" -Saida \"%USERPROFILE%\Desktop\Teste EJC Toolbox\"'"
start "" notepad.exe "%USERPROFILE%\Desktop\Teste EJC Toolbox\relatorio.txt"
