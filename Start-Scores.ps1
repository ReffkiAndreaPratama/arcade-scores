param(
    [int]$Port = 8765,
    [switch]$NoBrowser,
    [switch]$FirewallRule
)

# Server skor arcade kecil - leaderboard bersama untuk game di jaringan rumah.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $Root 'server\HttpServer.ps1')

$scoresFile = Join-Path $Root 'data\scores.json'

function Initialize-Scores {
    $dir = Split-Path -Parent $scoresFile
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    if (-not (Test-Path -LiteralPath $scoresFile)) {
        [System.IO.File]::WriteAllText($scoresFile, '{}', (New-Object System.Text.UTF8Encoding($false)))
    }
}

function Get-AllScores {
    try { return (Get-Content -LiteralPath $scoresFile -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return [pscustomobject]@{} }
}

function Save-AllScores {
    param($Data)
    $json = $Data | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText($scoresFile, $json, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-GameScores {
    param([string]$Game)
    $all = Get-AllScores
    if (-not $all.PSObject.Properties[$Game]) { return @() }
    return @($all.$Game | Sort-Object { [int]$_.score } -Descending | Select-Object -First 10)
}

function Add-GameScore {
    param([string]$Game, [string]$Name, [int]$Score)
    if (-not $Game) { throw 'Field "game" wajib diisi' }
    if ($Score -lt 0) { throw 'Skor tidak boleh negatif' }
    if (-not $Name) { $Name = 'Pemain' }
    $all = Get-AllScores
    $list = @()
    if ($all.PSObject.Properties[$Game]) { $list = @($all.$Game) }
    $list += [pscustomobject]@{
        name  = $Name
        score = $Score
        time  = (Get-Date).ToString('yyyy-MM-dd HH:mm')
    }
    $list = @($list | Sort-Object { [int]$_.score } -Descending | Select-Object -First 20)
    $all | Add-Member -NotePropertyName $Game -NotePropertyValue $list -Force
    Save-AllScores -Data $all
    return $list[0]
}

function Get-LanIpAddress {
    try {
        $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1
        if ($route) {
            $addr = Get-NetIPAddress -InterfaceIndex $route.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($addr -and $addr.IPAddress) { return $addr.IPAddress }
        }
    } catch { }
    return '127.0.0.1'
}

Initialize-Scores

if ($FirewallRule) {
    $ruleName = "Arcade Scores $Port"
    try {
        if (-not (Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue)) {
            New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Action Allow -Protocol TCP -LocalPort $Port | Out-Null
        }
        Write-Host "  Aturan firewall '$ruleName' siap." -ForegroundColor Green
    } catch {
        Write-Host "  Gagal membuat aturan firewall (jalankan sebagai Admin): $($_.Exception.Message)" -ForegroundColor Red
    }
}

$ip = Get-LanIpAddress
Write-Host ''
Write-Host '  Arcade Scores' -ForegroundColor Cyan
Write-Host '  -------------' -ForegroundColor Cyan
Write-Host "  HP : http://${ip}:$Port/" -ForegroundColor Yellow
Write-Host "  PC : http://localhost:$Port/" -ForegroundColor Yellow
Write-Host ''
Write-Host '  Tekan Ctrl+C untuk berhenti.' -ForegroundColor DarkGray
Write-Host ''

if (-not $NoBrowser) { Start-Process "http://localhost:$Port/" }

Start-ScoresServer -Port $Port -Handler {
    param($req, $stream)
    try {
        if ($req.Path -eq '/api/info') {
            Send-JsonResponse -Stream $stream -Data @{ ip = (Get-LanIpAddress); port = $Port; hostname = $env:COMPUTERNAME }
            return
        }
        if ($req.Path -eq '/api/scores') {
            if ($req.Method -eq 'GET') {
                $game = ''
                if ($req.Query.ContainsKey('game')) { $game = [string]$req.Query['game'] }
                Send-JsonResponse -Stream $stream -Data @{ ok = $true; game = $game; scores = @(Get-GameScores -Game $game) }
                return
            }
            if ($req.Method -eq 'POST') {
                $text = Read-BodyText -Request $req
                try { $payload = $text | ConvertFrom-Json } catch {
                    Send-JsonResponse -Stream $stream -StatusCode 400 -Data @{ ok = $false; message = 'Body bukan JSON valid' }
                    return
                }
                try {
                    $entry = Add-GameScore -Game ([string]$payload.game) -Name ([string]$payload.name) -Score ([int]$payload.score)
                    Send-JsonResponse -Stream $stream -Data @{ ok = $true; entry = $entry }
                } catch {
                    Send-JsonResponse -Stream $stream -StatusCode 400 -Data @{ ok = $false; message = $_.Exception.Message }
                }
                return
            }
            Send-JsonResponse -Stream $stream -StatusCode 405 -Data @{ ok = $false; message = 'Method tidak didukung' }
            return
        }

        # ---------- static ----------
        $path = $req.Path
        if ($path -eq '/') { $path = '/index.html' }
        if ($path -match '\.\.') {
            Send-JsonResponse -Stream $stream -StatusCode 400 -Data @{ ok = $false; message = 'Path tidak valid' }
            return
        }
        $rel = $path.TrimStart('/') -replace '/', [System.IO.Path]::DirectorySeparatorChar
        $full = Join-Path (Join-Path $Root 'public') $rel
        if (Test-Path -LiteralPath $full -PathType Leaf) {
            $ext = [System.IO.Path]::GetExtension($full).ToLowerInvariant()
            $mime = 'application/octet-stream'
            if ($script:MimeTypes.ContainsKey($ext)) { $mime = $script:MimeTypes[$ext] }
            Send-HttpResponse -Stream $stream -StatusCode 200 -ContentType $mime -Body ([System.IO.File]::ReadAllBytes($full))
            return
        }
        Send-HttpResponse -Stream $stream -StatusCode 404 -ContentType 'text/plain' -Body ([System.Text.Encoding]::UTF8.GetBytes('Not found'))
    } catch {
        try { Send-JsonResponse -Stream $stream -StatusCode 500 -Data @{ ok = $false; message = $_.Exception.Message } } catch { }
    }
}

