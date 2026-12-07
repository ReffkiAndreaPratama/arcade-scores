# Arcade Scores

Server papan skor kecil untuk game arcade di jaringan rumah. Perangkat mana pun
(HP, PC, game di mesin lain) bisa mengirim skor lewat HTTP, dan semua orang
melihat papan top-10 yang sama di browser.

![Platform: Windows](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)
![Dependencies: none](https://img.shields.io/badge/dependencies-none-success)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

English: [README.md](README.md)

## Pemakaian

```powershell
.\Start-Scores.bat                # atau: powershell -ExecutionPolicy Bypass -File .\Start-Scores.ps1
.\Start-Scores.ps1 -Port 9000      # port lain
.\Start-Scores.ps1 -NoBrowser      # server saja (untuk tes / CI)
.\Start-Scores.ps1 -FirewallRule   # tambah aturan firewall masuk (jalankan sebagai Admin)
```

Buka `http://IP-PC:8765/` dari HP atau PC lain di Wi-Fi yang sama. Jika perangkat
lain tidak bisa terhubung, jalankan opsi `-FirewallRule` sekali sebagai Admin.

## API

| Endpoint | Method | Body / query | Kegunaan |
| --- | --- | --- | --- |
| `/api/info` | GET | - | IP, port, hostname |
| `/api/scores?game=<id>` | GET | - | Top 10 sebuah game |
| `/api/scores` | POST | `{"game": "...", "name": "...", "score": 123}` | Kirim skor |

Server menyimpan 20 entri terbaik per game (10 yang ditampilkan). Skor disimpan
di `data/scores.json` (dibuat otomatis, tidak pernah di-commit).

### Dari sebuah game

```powershell
Invoke-RestMethod http://192.168.1.36:8765/api/scores -Method Post -Body '{"game":"lari-kucing","name":"Reffki","score":42}' -ContentType application/json
```

## Kebutuhan

- PowerShell 5.1+ (sudah ada di Windows 10/11)
- Tanpa dependensi eksternal

## Tes

```powershell
powershell -ExecutionPolicy Bypass -File .\Test-Scores.ps1
```

Tes mandiri menjalankan server di port bebas dalam folder sementara lalu memeriksa
API (kirim skor, peringkat, validasi) dan halaman statis.

## Lisensi

[MIT](LICENSE) © Reffki Andrea Pratama
