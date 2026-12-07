# Arcade Scores

A tiny shared leaderboard server for arcade games on your home network. Any
device - a Godot or web game, an ESP32, a phone - can post and read scores over
HTTP, and everyone sees the same top-10 board in the browser.

![Platform: Windows](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)
![Dependencies: none](https://img.shields.io/badge/dependencies-none-success)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

Bahasa Indonesia: [README.id.md](README.id.md)

## Usage

```powershell
.\Start-Scores.bat                 # or: powershell -ExecutionPolicy Bypass -File .\Start-Scores.ps1
.\Start-Scores.ps1 -Port 9000      # custom port
.\Start-Scores.ps1 -NoBrowser      # server only (for tests / CI)
.\Start-Scores.ps1 -FirewallRule   # add an inbound firewall rule (run as Admin)
```

Open `http://<PC-IP>:8765/` from a phone or another PC on the same Wi-Fi. If
another device cannot connect, run the `-FirewallRule` option once as Admin.

## API

| Endpoint | Method | Body / query | Purpose |
| --- | --- | --- | --- |
| `/api/info` | GET | - | IP, port, hostname |
| `/api/scores?game=<id>` | GET | - | Top 10 for a game |
| `/api/scores` | POST | `{"game": "...", "name": "...", "score": 123}` | Submit a score |

The server keeps the best 20 entries per game (10 are shown). Scores are stored
in `data/scores.json` (created automatically, never committed).

### From a game

```powershell
Invoke-RestMethod http://192.168.1.36:8765/api/scores -Method Post -Body '{"game":"lari-kucing","name":"Reffki","score":42}' -ContentType application/json
```

## Requirements

- PowerShell 5.1+ (built into Windows 10/11)
- No external dependencies

## Tests

```powershell
powershell -ExecutionPolicy Bypass -File .\Test-Scores.ps1
```

The self test starts the server on a free port in a temporary folder and checks
the API (submit, ranking, validation) and the static page.

## License

[MIT](LICENSE) © Reffki Andrea Pratama
