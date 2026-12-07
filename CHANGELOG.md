# Changelog

All notable changes to Arcade Scores are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project uses [Semantic Versioning](https://semver.org/).

## 1.0.0 - 2026-12-06

First public release.

### Added

- Leaderboard HTTP server with a phone-friendly web page.
- `GET /api/scores?game=<id>` (top 10) and `POST /api/scores` (top 20 kept per game).
- Negative scores and invalid JSON are rejected with a 400.
- JSON persistence in `data/scores.json` (runtime data, not committed).
- Self test (`Test-Scores.ps1`) and GitHub Actions CI.
