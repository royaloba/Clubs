$root = 'C:\Users\ZEFA\3D Objects\clubes\lib'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$files = Get-ChildItem -Path $root -Recurse -Filter *.dart
foreach ($f in $files) {
    $t = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    $o = $t
    $t = $t -replace "\u00C2\u00A6", ([string][char]0x2026)
    $t = $t -replace "\u00C2\u00B7", ([string][char]0x00B7)
    $t = $t -replace "\u00E2\u0080\u0093", ([string][char]0x2013)
    $t = $t -replace "\u00E2\u0080\u0094", ([string][char]0x2014)
    $t = $t -replace "\u00E2\u0080\u0099", ([string][char]0x2019)
    $t = $t -replace "\u00E2\u0080\u009C", ([string][char]0x201C)
    $t = $t -replace "\u00E2\u0080\u009D", ([string][char]0x201D)
    if ($t -ne $o) {
        [System.IO.File]::WriteAllText($f.FullName, $t, $utf8)
        Write-Output "enc fixed: $($f.Name)"
    }
}
Write-Output '--- remaining mojibake scan ---'
foreach ($f in $files) {
    $t = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    if ($t -match ([string][char]0xFFFD)) { Write-Output "BAD: $($f.FullName)" }
}
Write-Output 'scan done'
