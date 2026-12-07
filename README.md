# Arcade Scores

Papan skor bersama untuk game di jaringan rumah - game dari perangkat mana pun
(Godot, web, ESP32) bisa mengirim dan membaca skor lewat HTTP.

## Jalankan

```powershell
.\Start-Scores.bat
# atau: powershell -ExecutionPolicy Bypass -File .\Start-Scores.ps1
```

Buka `http://PC-IP:8765/` untuk melihat papan skor.
Jika perangkat lain tidak bisa terhubung: `.\Start-Scores.ps1 -FirewallRule` sebagai Admin.

## API

| Endpoint | Method | Body / Query |
| --- | --- | --- |
| `/api/scores?game=lari-kucing` | GET | top 10 skor game itu |
| `/api/scores` | POST | `{"game":"lari-kucing","name":"Ani","score":120}` |
| `/api/info` | GET | IP & port |

Contoh:

```powershell
Invoke-RestMethod http://192.168.1.36:8765/api/scores -Method Post -Body '{"game":"lari-kucing","name":"Ani","score":120}' -ContentType application/json
```

## Integrasi Godot (Lari Kucing)

Di `godot-mini-game/game.gd` ubah konstanta:

```gdscript
const SCORE_SERVER := "http://192.168.1.36:8765"   # kosongkan "" untuk offline
```

Game otomatis mengirim skor saat game over dan menampilkan **ONLINE TOP 5** di menu
(bila server terjangkau).

## Penyimpanan

`data/scores.json` - maksimal 20 skor disimpan per game, 10 teratas ditampilkan.

## Sudah diuji

- Kirim 3 skor untuk `lari-kucing` dan 1 untuk `game-lain` - papan per game terpisah,
  urut dari tertinggi (340, 230, 120).
- Skor negatif dan request tanpa `game` ditolak 400.
- Data tersimpan ke file dan terbaca lagi.
