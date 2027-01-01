<div align="center">

<img src="docs/images/logo.png" alt="kpx-sshveil" width="440">

**Akses SSH untuk AI agent, didukung KeePassXC. Password Anda tetap tersembunyi.**

[English](README.md) | **Bahasa Indonesia**

[![Lisensi: MIT](https://img.shields.io/badge/lisensi-MIT-3ddc91?style=flat-square&labelColor=0b241c)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/platform-Windows-3ddc91?style=flat-square&labelColor=0b241c)
![PowerShell 5.1](https://img.shields.io/badge/PowerShell-5.1-3ddc91?style=flat-square&labelColor=0b241c)
[![Versi: 0.1.1](https://img.shields.io/badge/versi-0.1.1-3ddc91?style=flat-square&labelColor=0b241c)](CHANGELOG.md)

[Mulai cepat](#mulai-cepat) · [Panduan pengguna](docs/user-guide.id.md) · [Penggunaan](#penggunaan) · [Model keamanan](#model-keamanan) · [Tanya jawab](#tanya-jawab) · [Changelog](CHANGELOG.md)

<img src="docs/images/hero.id.png" alt="Banner: agent mengirim perintah ke ssh-bridge, yang mengambil password dari KeePassXC, menjalankan perintah di server lewat OpenSSH, dan hanya mengembalikan output" width="100%">

</div>

---

AI agent bisa diandalkan untuk mengelola server, tetapi memberikan password SSH kepadanya berarti password itu ikut tercatat di riwayat chat. `kpx-sshveil` menjadi perantara: agent meminta sebuah perintah dijalankan di host tertentu, tool ini mengambil kredensialnya dari database KeePassXC Anda, dan agent hanya menerima hasil perintahnya.

## Fitur

- **Password tidak masuk ke chat.** Kredensial diteruskan dari KeePassXC ke OpenSSH tanpa melewati perintah atau output agent.
- **Bisa dipakai agent apa pun yang dapat menjalankan perintah shell**, seperti Claude Code, OpenCode, dan OpenBot.
- **Banyak vault, satu yang aktif.** Semua file `.kdbx` di `vault\` terdeteksi otomatis. Membuka satu vault akan mengunci vault lainnya.
- **Anda yang menyetujui `sudo`.** Jendela persetujuan muncul saat agent pertama kali meminta `sudo` di tiap host dalam satu sesi.
- **Sesi punya batas waktu.** Akses berakhir setelah 8 jam secara bawaan, atau saat itu juga lewat `lock.cmd`.
- **Penyensoran output dan log audit lokal** untuk perintah yang dijalankan.
- **Portabel.** Tanpa installer, service, atau runtime tambahan. Pindahkan foldernya dan tool tetap berfungsi.

## Kebutuhan

| Kebutuhan | Keterangan |
|---|---|
| Windows dengan Windows PowerShell 5.1 | Linux dan macOS belum didukung |
| [KeePassXC](https://keepassxc.org/) | Menyediakan `keepassxc-cli.exe` |
| OpenSSH client | Fitur opsional Windows |
| Server SSH dengan login password | Autentikasi SSH key belum didukung |

## Mulai cepat

Baru pertama kali? [Panduan pengguna](docs/user-guide.id.md) menjelaskan setiap langkah dengan gambar, daftar istilah, dan solusi masalah yang umum.

<img src="docs/diagrams/getting-started.id.svg" alt="Siapkan sekali: pasang KeePassXC, ambil kpx-sshveil, buat vault, tambahkan server, hubungkan AI agent. Setiap kali dipakai: buka kunci, minta ke agent, kunci lagi" width="100%">

### Siapkan sekali saja

**1. Pasang KeePassXC.** Unduh installer Windows dari [keepassxc.org/download](https://keepassxc.org/download/), lalu jalankan.

**2. Ambil kpx-sshveil.** Klik **Code > Download ZIP** di halaman ini, lalu ekstrak ke folder tetap, misalnya `C:\Tools\kpx-sshveil`. Bisa juga dengan Git:

```powershell
git clone https://github.com/readsevenone/kpx-sshveil.git C:\Tools\kpx-sshveil
```

**3. Buat vault.** Di KeePassXC, buat database baru yang hanya dilindungi Master Password. Simpan di folder `vault\` milik kpx-sshveil, misalnya dengan nama `Homelab1.kdbx`.

**4. Tambahkan server.** Tekan **Ctrl+N**, isi kolom berikut, klik **OK**, lalu tekan **Ctrl+S**. Buat satu entri untuk tiap server.

| Kolom | Contoh |
|---|---|
| Title | `web-server` |
| Username | `admin` |
| Password | *password SSH Anda* |
| URL | `ssh://192.0.2.10:22` |

Hanya entri dengan URL SSH (atau `host:port` biasa) yang terlihat oleh agent. Entri dengan `http`, `https`, atau tanpa URL akan diabaikan.

**5. Hubungkan AI agent.** Tambahkan baris ini ke `AGENTS.md` atau `CLAUDE.md` milik agent, atau tempel di awal chat. Sesuaikan foldernya:

```markdown
- Akses SSH: gunakan tool di `C:\Tools\kpx-sshveil`. Baca dan patuhi `AGENT.md` di folder itu lebih dulu.
```

### Setiap kali dipakai

**6. Buka kunci.** Klik dua kali `unlock.cmd`, pilih vault, lalu masukkan Master Password-nya.

**7. Minta ke agent.** Misalnya: *"Cek uptime web-server."* Kalau perintahnya butuh `sudo`, muncul jendela yang meminta izin Anda lebih dulu.

**8. Kunci lagi.** Klik dua kali `lock.cmd` setelah selesai. Kalau tidak, akses berakhir sendiri setelah 8 jam.

## Cara kerja

Agent hanya berhubungan dengan `ssh-bridge.cmd`. Tool ini membaca password dari vault yang aktif, meneruskannya ke OpenSSH, lalu menyensor password yang dikenali sebelum mengembalikan output.

<img src="docs/diagrams/architecture.id.svg" alt="Arsitektur: agent mengirim perintah ke ssh-bridge.cmd, yang mengecek sesi, mengambil password lewat keepassxc-cli, dan menjalankan perintah dengan OpenSSH" width="100%">

### Menjalankan perintah

<img src="docs/diagrams/run-sequence.id.svg" alt="Urutan: pemilik membuka vault, lalu agent menjalankan perintah dan menerima output yang sudah disensor" width="100%">

### Pemeriksaan dan izin `sudo`

Setiap perintah melewati pemeriksaan sesi dan target. `sudo` pertama di tiap host juga memerlukan izin Anda.

<img src="docs/diagrams/sudo-approval.id.svg" alt="Alur: cek sesi, cek target, izin sudo, cek ulang sesi, lalu perintah SSH. Pemeriksaan yang gagal menghentikan perintah" width="100%">

Untuk versi interaktif, clone proyek ini lalu buka file `.html` di `docs\diagrams` dengan browser. Klik **Live** untuk memutar animasinya. Pilih file berakhiran `.id.html` untuk bahasa Indonesia.

## Penggunaan

### Untuk Anda

| Tindakan | Cara |
|---|---|
| Memulai atau mengganti sesi | Klik dua kali `unlock.cmd` |
| Mengakhiri sesi dan mencabut izin `sudo` | Klik dua kali `lock.cmd` |

### Untuk agent

```powershell
.\ssh-bridge.cmd status
.\ssh-bridge.cmd list
.\ssh-bridge.cmd run  Homelab1:web-server "uptime"
.\ssh-bridge.cmd sudo Homelab1:web-server "ufw status"
```

| Perintah | Hasil |
|---|---|
| `status` | Status sesi dan vault yang aktif. Exit code `0` saat terbuka, `1` saat terkunci |
| `list` | Vault, nama, host, port, username, dan path entri. Password tidak pernah ditampilkan |
| `run` | Menjalankan perintah, lalu mengembalikan output dan exit code-nya |
| `sudo` | Sama seperti `run`, tetapi sebagai root setelah Anda setujui. Khusus host Linux |

Target ditulis sebagai `<vault>:<nama-host>`. Nama vault wajib disertakan kalau `vault\` berisi lebih dari satu database, supaya perintah tidak salah masuk ke host bernama sama di lingkungan lain.

Perintah berjalan tanpa interaksi dan dihentikan setelah 5 menit. Aturan lengkap untuk agent ada di [AGENT.md](AGENT.md).

## Konfigurasi

`config.json` dibuat otomatis saat pertama kali digunakan. Lihat [config.example.json](config.example.json).

| Pengaturan | Bawaan | Keterangan |
|---|---|---|
| `keepassxcCliPath` | `auto` | Path ke `keepassxc-cli.exe`, atau `auto` untuk mencari di lokasi umum |
| `sessionHours` | `8` | Berapa jam vault tetap terbuka |
| `sshConnectTimeoutSeconds` | `10` | Batas waktu koneksi SSH dalam detik |

## Model keamanan

**Tidak terlihat oleh agent dalam pemakaian normal**

- Master Password, password SSH, dan password `sudo`.
- Entri vault tanpa URL SSH, dan semua vault yang tidak aktif.

**Terlihat oleh agent, sehingga juga sampai ke penyedia modelnya**

- Nama host, alamat IP, port, dan username.
- Semua yang dicetak oleh perintah di server. Penyensoran hanya mencakup password SSH yang sedang dipakai dan Master Password, **bukan** rahasia lain seperti isi file `.env`.

**Pahami batasannya**

- Tool ini mengurangi kebocoran yang tidak disengaja, tetapi **bukan sandbox**. Selama vault terbuka, proses berbahaya yang berjalan sebagai user Windows Anda bisa saja memulihkan sesi tersebut.
- `run` tidak disaring. Agent bisa melakukan apa pun yang boleh dilakukan user SSH tersebut tanpa `sudo`.
- Satu persetujuan `sudo` berlaku untuk semua perintah `sudo` berikutnya di host itu sampai sesi berakhir.
- Host key SSH yang baru dipercaya saat koneksi pertama. Host key yang berubah akan ditolak.
- Log audit menyimpan isi perintah, jadi jangan pernah menulis rahasia di dalam perintah.

Gunakan akun SSH dengan hak akses minimal, Master Password yang berbeda untuk tiap vault, dan kunci sesi setelah selesai. Untuk melaporkan celah keamanan, lihat [SECURITY.md](SECURITY.md).

<details>
<summary><strong>Lokasi penyimpanan data</strong></summary>

| Data | Lokasi |
|---|---|
| Database | `vault\` (diabaikan Git) |
| Sesi terenkripsi, known hosts, log audit | `%LOCALAPPDATA%\kpx-sshveil` |
| Entropi tambahan untuk sesi | `HKCU:\Software\kpx-sshveil` |

Sesi dienkripsi dengan Windows DPAPI untuk user Windows yang sedang aktif.

</details>

## Struktur proyek

```text
kpx-sshveil\
├── lib\                  Mesin PowerShell
├── vault\                File .kdbx Anda (diabaikan Git)
├── docs\user-guide.id.md Panduan langkah demi langkah dengan gambar
├── docs\images\          Gambar dokumentasi
├── docs\diagrams\        Diagram: SVG, HTML interaktif, dan sumber JSON
├── AGENT.md              Aturan untuk AI agent
├── config.example.json   Contoh konfigurasi
├── ssh-bridge.cmd        Pintu masuk perintah untuk agent
├── unlock.cmd            Memulai atau mengganti sesi
└── lock.cmd              Mengakhiri sesi
```

## Tanya jawab

<details>
<summary><strong>Agent melaporkan <code>STATUS: LOCKED</code></strong></summary>

Sesi belum dimulai, sudah habis waktunya, atau sudah dikunci. Jalankan `unlock.cmd`.
</details>

<details>
<summary><strong>Server saya tidak muncul di daftar</strong></summary>

Pastikan entrinya punya URL SSH, database sudah disimpan dengan **Ctrl+S**, dan vault yang aktif sudah benar.
</details>

<details>
<summary><strong>Gagal membuka vault padahal password benar</strong></summary>

Database yang juga membutuhkan key file atau hardware key belum didukung.
</details>

<details>
<summary><strong>Bisakah dua vault aktif bersamaan?</strong></summary>

Tidak. Ini disengaja: agent yang bekerja di satu lingkungan tidak bisa menjangkau lingkungan lain.
</details>

## Rencana pengembangan

- [ ] Pengujian otomatis
- [ ] Autentikasi SSH key
- [ ] Dukungan Linux dan macOS

## Kontribusi

Issue dan pull request sangat diterima. Baca [CONTRIBUTING.md](CONTRIBUTING.md) lebih dulu.

## Lisensi

Dirilis dengan [Lisensi MIT](LICENSE). Anda bebas memakai, mengubah, dan membagikannya, asalkan keterangan lisensinya tetap disertakan.

Beberapa diagram di `docs\diagrams` memuat komponen dari Archify dan dua font yang mengikuti lisensinya masing-masing. Lihat [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

`kpx-sshveil` adalah proyek independen. Proyek ini tidak berafiliasi dengan atau didukung secara resmi oleh tim KeePassXC.
