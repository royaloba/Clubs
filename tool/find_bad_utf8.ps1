$root = 'C:\Users\ZEFA\3D Objects\clubes'
$utf8Strict = New-Object System.Text.UTF8Encoding($false, $true)
$files = Get-ChildItem -Path $root -Recurse -File -Include *.dart,*.yaml,*.json,*.md,*.sql,*.xml,*.kts,*.properties
foreach ($f in $files) {
    if ($f.FullName -match '\\build\\') { continue }
    $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
    if ($bytes.Length -eq 0) { continue }
    try {
        $null = $utf8Strict.GetString($bytes)
    } catch {
        Write-Output "INVALID UTF8: $($f.FullName)  ($($bytes.Length) bytes)"
    }
}
Write-Output 'scan complete'
