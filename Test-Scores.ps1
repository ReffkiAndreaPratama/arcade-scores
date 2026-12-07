$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSCommandPath

$script:Pass = 0
$script:Fail = 0
function Test-Item {
    param([string]$Name, [scriptblock]$Block)
    try {
        & $Block
        Write-Host "  PASS  $Name" -ForegroundColor Green
        $script:Pass++
    } catch {
        Write-Host "  FAIL  $Name" -ForegroundColor Red
        Write-Host "        $($_.Exception.Message)" -ForegroundColor Red
        $script:Fail++
    }
}

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('arcade_scores_test_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
Copy-Item (Join-Path $Root 'Start-Scores.ps1') $tmp
Copy-Item (Join-Path $Root 'server') $tmp -Recurse
Copy-Item (Join-Path $Root 'public') $tmp -Recurse

$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
$listener.Start()
$port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
$listener.Stop()

$base = "http://127.0.0.1:$port"
$proc = $null
try {
    Write-Host ''
    Write-Host '  Arcade Scores - Self Test' -ForegroundColor Cyan
    Write-Host '  -------------------------' -ForegroundColor Cyan
    Write-Host ''

    $proc = Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $tmp 'Start-Scores.ps1'), '-Port', $port, '-NoBrowser' -PassThru -WindowStyle Hidden

    $ready = $false
    for ($i = 0; $i -lt 40; $i++) {
        try { Invoke-WebRequest "$base/api/info" -UseBasicParsing -TimeoutSec 2 | Out-Null; $ready = $true; break } catch { Start-Sleep -Milliseconds 250 }
    }
    if (-not $ready) { throw 'server did not start' }

    Test-Item 'GET /api/info returns the port' {
        $info = Invoke-RestMethod "$base/api/info"
        if ([int]$info.port -ne $port) { throw "expected port $port, got $($info.port)" }
    }

    Test-Item 'GET /api/scores is empty for a new game' {
        $res = Invoke-RestMethod "$base/api/scores?game=test-game"
        if (-not $res.ok) { throw 'ok was false' }
        if (@($res.scores).Count -ne 0) { throw "expected 0 scores, got $(@($res.scores).Count)" }
    }

    Test-Item 'POST /api/scores stores a score' {
        $body = '{"game":"test-game","name":"Alice","score":42}'
        $res = Invoke-RestMethod "$base/api/scores" -Method Post -Body $body -ContentType 'application/json'
        if (-not $res.ok) { throw 'ok was false' }
        if ([int]$res.entry.score -ne 42) { throw "entry score: $($res.entry.score)" }
    }

    Test-Item 'GET /api/scores returns it, sorted by score' {
        Invoke-RestMethod "$base/api/scores" -Method Post -Body '{"game":"test-game","name":"Bob","score":99}' -ContentType 'application/json' | Out-Null
        $res = Invoke-RestMethod "$base/api/scores?game=test-game"
        if (@($res.scores).Count -ne 2) { throw "expected 2 scores, got $(@($res.scores).Count)" }
        if ([int]$res.scores[0].score -ne 99) { throw "first score should be 99, got $($res.scores[0].score)" }
    }

    Test-Item 'only the top 10 are returned' {
        for ($i = 1; $i -le 12; $i++) {
            Invoke-RestMethod "$base/api/scores" -Method Post -Body ('{"game":"many","name":"P' + $i + '","score":' + $i + '}') -ContentType 'application/json' | Out-Null
        }
        $res = Invoke-RestMethod "$base/api/scores?game=many"
        if (@($res.scores).Count -ne 10) { throw "expected 10 scores, got $(@($res.scores).Count)" }
    }

    Test-Item 'negative score is rejected (400)' {
        try {
            Invoke-WebRequest "$base/api/scores" -Method Post -Body '{"game":"test-game","name":"Cheater","score":-5}' -ContentType 'application/json' -UseBasicParsing | Out-Null
            throw 'negative score was accepted'
        } catch {
            $resp = $_.Exception.Response
            if (-not ($resp -and [int]$resp.StatusCode -eq 400)) { throw }
        }
    }

    Test-Item 'invalid JSON is rejected (400)' {
        try {
            Invoke-WebRequest "$base/api/scores" -Method Post -Body 'not json' -ContentType 'application/json' -UseBasicParsing | Out-Null
            throw 'invalid JSON was accepted'
        } catch {
            $resp = $_.Exception.Response
            if (-not ($resp -and [int]$resp.StatusCode -eq 400)) { throw }
        }
    }

    Test-Item 'static page is served' {
        $html = (Invoke-WebRequest "$base/" -UseBasicParsing).Content
        if ($html -notmatch 'Arcade Scores') { throw 'index.html was not served' }
    }
} finally {
    if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host ''
    Write-Host "  Result: $script:Pass passed, $script:Fail failed" -ForegroundColor $(if ($script:Fail -eq 0) { 'Green' } else { 'Red' })
    Write-Host ''
}

if ($script:Fail -gt 0) { exit 1 }
