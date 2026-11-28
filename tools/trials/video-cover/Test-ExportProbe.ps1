# Assembles ExportProbe.il with the inbox ilasm.exe, loads the DLL natively and
# calls its export. Opens no window, installs nothing; the DLL goes to -OutDir.
param([string]$OutDir = (Join-Path ([IO.Path]::GetTempPath()) 'parallax-video-cover'))
$ErrorActionPreference = 'Stop'
$ilasm = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\ilasm.exe'
New-Item -ItemType Directory -Force $OutDir | Out-Null
$dll = Join-Path $OutDir "ExportProbe-$PID.dll"
$log = & $ilasm /nologo /quiet /dll /x64 "/output=$dll" (Join-Path $PSScriptRoot 'ExportProbe.il')
if ($LASTEXITCODE) { $log; throw "ilasm failed ($LASTEXITCODE)" }

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class ProbeLoader {
  [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr LoadLibrary(string path);
  [DllImport("kernel32", CharSet = CharSet.Ansi, SetLastError = true)] static extern IntPtr GetProcAddress(IntPtr module, string name);
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate int Answer();
  public static int Call(string path) {
    IntPtr module = LoadLibrary(path);
    if (module == IntPtr.Zero) throw new Exception("LoadLibrary failed " + Marshal.GetLastWin32Error());
    IntPtr proc = GetProcAddress(module, "ProbeAnswer");
    if (proc == IntPtr.Zero) throw new Exception("export not found");
    return ((Answer)Marshal.GetDelegateForFunctionPointer(proc, typeof(Answer)))();
  }
}
'@
# Windows PowerShell hosts the same CLR 4 that Rainmeter would load.
"ProbeAnswer returned $([ProbeLoader]::Call($dll))"
