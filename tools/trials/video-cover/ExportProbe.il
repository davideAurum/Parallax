// Build probe: can this machine produce a DLL with a native export, using only
// what ships with Windows? Hand-written IL, assembled by the inbox ilasm.exe.
// Not a Rainmeter plugin. See Test-ExportProbe.ps1.
.assembly extern mscorlib { .publickeytoken = (B7 7A 5C 56 19 34 E0 89) .ver 4:0:0:0 }
.assembly ExportProbe { }
.module ExportProbe.dll
.corflags 0x00000000          // not IL-only: required for native exports
.vtfixup [1] int64 fromunmanaged at VT_01
.data VT_01 = int64(0)

.method public static int32 ProbeAnswer() cil managed
{
  .vtentry 1 : 1
  .export [1] as ProbeAnswer
  .maxstack 1
  ldc.i4 42
  ret
}
