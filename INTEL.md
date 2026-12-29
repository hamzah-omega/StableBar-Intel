# StableBar untuk Mac Intel

Versi Intel (x86_64) dari [StableBar](https://github.com/stablebox/StableBar) v0.25.0, dengan lisensi MIT yang sama. Ini build tidak resmi.

Syarat: Mac Intel dengan macOS 14 (Sonoma) atau lebih baru.

## Yang berbeda dari versi asli

- Brightness monitor eksternal memakai bus I2C grafis Intel (`IntelI2C.swift`), karena jalur aslinya hanya ada di Apple silicon.
- Pemakaian GPU juga dibaca dari kartu AMD yang hanya melaporkan `GPU Activity(%)`.
- Tidak ada update otomatis, supaya rilis resmi untuk Apple silicon tidak menimpa versi ini.
- Apple Intelligence di widget Later dan OmniWM tidak tersedia, karena keduanya butuh Apple silicon.

## Pasang

1. Buka `StableBar-Intel.dmg`, lalu seret StableBar ke Applications.
2. Buka aplikasinya. macOS akan menolak karena aplikasi ini tidak dinotarisasi Apple.
3. Buka System Settings › Privacy & Security, lalu klik **Open Anyway**.

## Build

Workflow `.github/workflows/intel.yml` membuat DMG di Mac Intel milik GitHub Actions. Di Mac Intel sendiri, dengan Xcode 26.6:

```bash
./scripts/build.sh
```

Hasilnya ada di `dist/StableBar.app`.
