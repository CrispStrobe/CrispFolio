# What the two objects offer to the linker, and which functions use zmm registers.
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -find 'VC\Tools\MSVC\*\bin\Hostx64\x64\dumpbin.exe' | Select-Object -Last 1
foreach ($v in 'avx512vnni', 'avxvnni') {
  $o = Get-ChildItem -Recurse build -Filter "repack-$v.obj" | Select-Object -First 1
  Write-Output "== $($o.FullName)"
  $sections = & $vs /headers $o.FullName | Select-String 'COMDAT; sym='
  Write-Output "COMDAT sections: $($sections.Count)"; $sections | ForEach-Object { $_.Line.Trim() } | Sort-Object | Get-Unique | Select-Object -First 60
  Write-Output '-- external definitions without the suffix'
  & $vs /symbols $o.FullName | Select-String ' External ' | Select-String -NotMatch 'UNDEF' | ForEach-Object { $_.Line } | Where-Object { $_ -notmatch "_$v" }
  Write-Output '-- initializers'
  & $vs /headers $o.FullName | Select-String '\.CRT\$X' | ForEach-Object { $_.Line }
  Write-Output '-- functions with zmm, k or ymm16-31 registers'
  $f = ''; $h = @{}
  foreach ($l in (& $vs /disasm:nobytes $o.FullName)) {
    if ($l -match '^(\S.*):$') { $f = $Matches[1] } elseif ($l -match 'zmm|\bk[1-7]\b|[xy]mm(1[6-9]|2\d|3[01])') { $h[$f]++ }
  }
  $h.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Value) $($_.Name)" }
}
