# StableBar untuk Mac Intel

Versi Intel (x86_64) dari [StableBar](https://github.com/stablebox/StableBar) v0.25.0, dengan lisensi MIT yang sama. Ini build tidak resmi.

Syarat: Mac Intel dengan macOS 13 (Ventura) atau lebih baru.

## Yang berbeda dari versi asli

- Brightness monitor eksternal memakai bus I2C grafis Intel (`IntelI2C.swift`), karena jalur aslinya hanya ada di Apple silicon.
- Pemakaian GPU juga dibaca dari kartu AMD yang hanya melaporkan `GPU Activity(%)`.
- Tidak ada update otomatis, supaya rilis resmi untuk Apple silicon tidak menimpa versi ini.
- Apple Intelligence di widget Later dan OmniWM tidak tersedia, karena keduanya butuh Apple silicon.

### Di macOS 13 (Ventura)

StableBar asli butuh macOS 14. Di sini Observation digantikan [swift-perception](Vendor/swift-perception/CHANGES.md), dan pengganti fungsi macOS 14 lainnya ada di `Sources/StableBar/Compatibility`. Akibatnya, di macOS 13:

- Mixer suara per aplikasi tidak tersedia (butuh macOS 14.2).
- Hapus background foto di Drop Zone tidak tersedia (butuh macOS 14).
- Ikon yang baru ada di macOS 14 diganti ikon terdekat.
- Beberapa animasi kecil lebih sederhana, dan halaman pengaturan widget selalu terbuka dari atas.

`STABLEBAR_FORCE_PERCEPTION=1` membuat macOS yang lebih baru memakai jalur macOS 13, untuk pengujian.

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
