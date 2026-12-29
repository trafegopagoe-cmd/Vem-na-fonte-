# Servidor local so para testes. Nao precisa ir para a hospedagem.
$raiz = Split-Path $PSScriptRoot -Parent
$tipos = @{ '.html'='text/html; charset=utf-8'; '.css'='text/css; charset=utf-8'; '.png'='image/png'; '.webp'='image/webp'; '.woff2'='font/woff2' }
$cab = Get-Content "$raiz\_headers" | Where-Object { $_ -match '^\s+[\w-]+:' } | ForEach-Object { ,($_.Trim() -split ':\s*', 2) }
$l = New-Object Net.HttpListener
$l.Prefixes.Add('http://localhost:8123/')
$l.Start()
Write-Host 'http://localhost:8123/'
while ($l.IsListening) {
  $c = $l.GetContext(); $r = $c.Response
  try {
    $u = [Uri]::UnescapeDataString($c.Request.Url.AbsolutePath); if ($u -eq '/') { $u = '/index.html' }
    $f = [IO.Path]::GetFullPath((Join-Path $raiz $u.TrimStart('/')))
    $t = $tipos[[IO.Path]::GetExtension($f)]
    foreach ($h in $cab) { if ($h[0] -ne 'Strict-Transport-Security') { $r.Headers[$h[0]] = $h[1] } }
    $r.Headers['Cache-Control'] = 'no-store'
    if ($t -and $f.StartsWith("$raiz\") -and (Test-Path $f -PathType Leaf)) {
      $b = [IO.File]::ReadAllBytes($f); $r.ContentType = $t; $r.ContentLength64 = $b.Length
      $r.OutputStream.Write($b, 0, $b.Length)
    } else { $r.StatusCode = 404 }
  } catch {} finally { try { $r.Close() } catch {} }
}
