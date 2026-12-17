$ErrorActionPreference = "Stop"

$AppDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$WinDir = Split-Path -Parent $AppDir
$RepoDir = Split-Path -Parent $WinDir
$WebDir = if (Test-Path (Join-Path $AppDir "index.html")) { $AppDir } else { Join-Path $RepoDir "web" }

$DataDir = Join-Path $WinDir "Veriler"
$BackupDir = Join-Path $DataDir "Yedekler"
$DataFile = Join-Path $DataDir "veriler.json"

if (-not (Test-Path $DataDir)) { New-Item -ItemType Directory -Path $DataDir -Force | Out-Null }
if (-not (Test-Path $BackupDir)) { New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null }

$tcp = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
$tcp.Start()
$port = $tcp.LocalEndpoint.Port
$tcp.Stop()

$prefix = "http://127.0.0.1:$port/"
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($prefix)
$listener.Start()

function Open-AppWindow($url) {
    $candidates = @(
        "$env:ProgramFiles (x86)\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "$env:ProgramFiles (x86)\Google\Chrome\Application\chrome.exe",
        "$env:LocalAppData\Google\Chrome\Application\chrome.exe"
    )
    foreach ($exe in $candidates) {
        if ($exe -and (Test-Path $exe)) {
            Start-Process -FilePath $exe -ArgumentList "--app=$url --window-size=1340,860"
            return
        }
    }
    Start-Process $url
}

Open-AppWindow $prefix

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$lastActivity = Get-Date
$shutdownRequestedAt = $null

function Send-Bytes($response, [byte[]]$bytes, [string]$contentType, [int]$statusCode = 200) {
    $response.StatusCode = $statusCode
    $response.ContentType = $contentType
    $response.Headers["Cache-Control"] = "no-store"
    $response.ContentLength64 = $bytes.Length
    $response.OutputStream.Write($bytes, 0, $bytes.Length)
    $response.OutputStream.Close()
}

try {
    $pendingTask = $listener.GetContextAsync()

    while ($listener.IsListening) {
        if ($pendingTask.Wait(500)) {
            $context = $pendingTask.Result
            $pendingTask = $listener.GetContextAsync()

            $req = $context.Request
            $res = $context.Response
            $path = $req.Url.AbsolutePath

            try {
                if ($req.HttpMethod -eq "GET" -and ($path -eq "/" -or $path -eq "/index.html")) {
                    $lastActivity = Get-Date
                    $shutdownRequestedAt = $null
                    $fileBytes = [System.IO.File]::ReadAllBytes((Join-Path $WebDir "index.html"))
                    Send-Bytes $res $fileBytes "text/html; charset=utf-8" 200
                }
                elseif ($req.HttpMethod -eq "GET" -and $path -match '^/[a-zA-Z0-9._-]+\.(js|png|svg)$') {
                    $lastActivity = Get-Date
                    $assetName = $path.TrimStart('/')
                    $assetFull = Join-Path $WebDir $assetName
                    if (Test-Path $assetFull) {
                        $fileBytes = [System.IO.File]::ReadAllBytes($assetFull)
                        $mime = if ($assetName.EndsWith(".svg")) { "image/svg+xml" } elseif ($assetName.EndsWith(".png")) { "image/png" } else { "application/javascript; charset=utf-8" }
                        Send-Bytes $res $fileBytes $mime 200
                    } else {
                        Send-Bytes $res ($utf8NoBom.GetBytes("Not Found")) "text/plain; charset=utf-8" 404
                    }
                }
                elseif ($req.HttpMethod -eq "GET" -and $path -eq "/api/data") {
                    $lastActivity = Get-Date
                    if (Test-Path $DataFile) {
                        $text = [System.IO.File]::ReadAllText($DataFile, $utf8NoBom)
                        if ([string]::IsNullOrWhiteSpace($text)) { $text = "[]" }
                    } else {
                        $text = "[]"
                    }
                    Send-Bytes $res ($utf8NoBom.GetBytes($text)) "application/json; charset=utf-8" 200
                }
                elseif ($req.HttpMethod -eq "POST" -and $path -eq "/api/data") {
                    $lastActivity = Get-Date
                    $reader = New-Object System.IO.StreamReader($req.InputStream, $utf8NoBom)
                    $body = $reader.ReadToEnd()
                    $reader.Close()

                    [System.IO.File]::WriteAllText($DataFile, $body, $utf8NoBom)

                    $todayStr = (Get-Date).ToString("yyyy-MM-dd")
                    $backupFile = Join-Path $BackupDir ("yedek_" + $todayStr + ".json")
                    [System.IO.File]::WriteAllText($backupFile, $body, $utf8NoBom)

                    Send-Bytes $res ($utf8NoBom.GetBytes('{"ok":true}')) "application/json; charset=utf-8" 200
                }
                elseif ($req.HttpMethod -eq "POST" -and $path -eq "/api/ping") {
                    $lastActivity = Get-Date
                    $shutdownRequestedAt = $null
                    Send-Bytes $res ($utf8NoBom.GetBytes('{"ok":true}')) "application/json; charset=utf-8" 200
                }
                elseif ($req.HttpMethod -eq "POST" -and $path -eq "/api/shutdown") {
                    $shutdownRequestedAt = Get-Date
                    Send-Bytes $res ($utf8NoBom.GetBytes('{"ok":true}')) "application/json; charset=utf-8" 200
                }
                else {
                    Send-Bytes $res ($utf8NoBom.GetBytes("Not Found")) "text/plain; charset=utf-8" 404
                }
            } catch {
                try {
                    Send-Bytes $res ($utf8NoBom.GetBytes("Server Error")) "text/plain; charset=utf-8" 500
                } catch {}
            }
        }

        $now = Get-Date
        if ($shutdownRequestedAt -ne $null -and (($now - $shutdownRequestedAt).TotalSeconds -ge 2.5)) {
            break
        }
        if (($now - $lastActivity).TotalSeconds -ge 30) {
            break
        }
    }
}
finally {
    try { $listener.Stop() } catch {}
    try { $listener.Close() } catch {}
}
