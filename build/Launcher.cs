// EJC Toolbox - lançador .exe
// Leva os scripts do EJC Toolbox embutidos, salva numa pasta temporária e abre com o Windows PowerShell.
// O app.manifest faz o Windows pedir permissão de administrador ao abrir.
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Text;
using System.Windows.Forms;

[assembly: AssemblyTitle("EJC Toolbox")]
[assembly: AssemblyDescription("Caixa de ferramentas para Windows 10 e Windows 11")]
[assembly: AssemblyCompany("EJC INFORMÁTICA")]
[assembly: AssemblyProduct("EJC Toolbox")]
[assembly: AssemblyCopyright("Copyright (c) 2026 EJC INFORMÁTICA")]
[assembly: AssemblyVersion("1.1.0.0")]
[assembly: AssemblyFileVersion("1.1.0.0")]

static class Program
{
    [STAThread]
    static int Main(string[] args)
    {
        try
        {
            string pasta = Path.Combine(Path.GetTempPath(), "EJC-Toolbox-1.1");
            Assembly asm = Assembly.GetExecutingAssembly();
            foreach (string nome in asm.GetManifestResourceNames())
            {
                // Recursos com nome "arquivo:modulos/Base.ps1"
                if (!nome.StartsWith("arquivo:")) continue;
                string relativo = nome.Substring(8).Replace('/', Path.DirectorySeparatorChar);
                string destino = Path.Combine(pasta, relativo);
                Directory.CreateDirectory(Path.GetDirectoryName(destino));
                using (Stream s = asm.GetManifestResourceStream(nome))
                using (StreamReader r = new StreamReader(s, Encoding.UTF8))
                {
                    File.WriteAllText(destino, r.ReadToEnd(), new UTF8Encoding(true));
                }
            }

            StringBuilder extra = new StringBuilder();
            foreach (string a in args) { extra.Append(" \"").Append(a.Replace("\"", "")).Append("\""); }

            string powershell = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System),
                                             @"WindowsPowerShell\v1.0\powershell.exe");
            ProcessStartInfo psi = new ProcessStartInfo(powershell,
                "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" +
                Path.Combine(pasta, "EJC-Toolbox.ps1") + "\"" + extra);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            Process.Start(psi);
            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show("Não foi possível abrir o EJC Toolbox:\n\n" + ex.Message,
                            "EJC Toolbox", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
