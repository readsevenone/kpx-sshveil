# Panduan pengguna

[English](user-guide.md) | **Bahasa Indonesia** | [Kembali ke README](../README.id.md)

Panduan ini menuntun Anda dari nol sampai AI agent bisa bekerja di server Anda tanpa melihat password-nya. Anda tidak perlu bisa pemrograman.

<img src="diagrams/getting-started.id.svg" alt="Siapkan sekali: pasang KeePassXC, ambil kpx-sshveil, buat vault, tambahkan server, hubungkan AI agent. Setiap kali dipakai: buka kunci, minta ke agent, kunci lagi" width="100%">

**Siapkan sekali saja:** [1. Pasang KeePassXC](#1-pasang-keepassxc) · [2. Ambil kpx-sshveil](#2-ambil-kpx-sshveil) · [3. Buat vault](#3-buat-vault) · [4. Tambahkan server](#4-tambahkan-server) · [5. Hubungkan AI agent](#5-hubungkan-ai-agent)

**Setiap kali dipakai:** [6. Buka kunci](#6-buka-kunci) · [7. Minta ke agent](#7-minta-ke-agent) · [8. Kunci lagi](#8-kunci-lagi)

**Bantuan:** [Masalah dan solusinya](#masalah-dan-solusinya) · [Cadangan dan pembaruan](#cadangan-dan-pembaruan)

## Istilah di panduan ini

| Istilah | Arti |
|---|---|
| Server | Komputer yang akan dikerjakan oleh agent |
| SSH | Cara masuk ke server dan menjalankan perintah dari komputer lain |
| KeePassXC | Aplikasi gratis untuk menyimpan password dalam satu file terenkripsi |
| Vault | File terenkripsi itu. Namanya berakhiran `.kdbx` |
| Master Password | Satu password untuk membuka vault |
| AI agent | Asisten AI yang bisa menjalankan perintah di komputer Anda, misalnya Claude Code |
| `sudo` | Menjalankan perintah sebagai administrator server |

## Sebelum mulai

Yang perlu disiapkan:

- Komputer Windows 10 atau 11.
- AI agent yang bisa menjalankan perintah di komputer ini. Situs chat AI biasa tidak bisa memakai tool ini.
- Alamat, username, dan password server Anda. Kalau belum punya, tanyakan ke pengelola server.

Server harus menerima login dengan password. SSH key belum didukung.

## Siapkan sekali saja

### 1. Pasang KeePassXC

1. Buka [keepassxc.org/download](https://keepassxc.org/download/).
2. Di bagian **Windows**, klik **Download for Windows**.
3. Buka file `.msi` hasil unduhan, lalu ikuti petunjuknya. Jangan ubah folder instalasinya, karena `kpx-sshveil` mencari KeePassXC di sana.
4. Buka KeePassXC dari menu Start.

**Berhasil kalau:** jendela KeePassXC terbuka. Kalau tidak, pasang *MSVC Redistributable* dari tautan di bawah tombol unduh, lalu coba lagi.

### 2. Ambil kpx-sshveil

1. Buka [halaman proyek](https://github.com/readsevenone/kpx-sshveil).
2. Klik **Code**, lalu **Download ZIP**.
3. Klik kanan file ZIP hasil unduhan, lalu pilih **Properties**. Kalau ada pilihan **Unblock**, centang lalu klik **OK**. Dengan begitu, Windows tidak memberi peringatan setiap kali tool dibuka.
4. Klik kanan lagi file ZIP itu, lalu pilih **Extract All**.
5. Pindahkan folder hasilnya ke tempat tetap dan ganti namanya, misalnya `C:\Tools\kpx-sshveil`.

**Berhasil kalau:** `unlock.cmd`, `lock.cmd`, dan folder `vault` terlihat langsung di dalam folder itu.

Tidak ada yang perlu diinstal. Kalau Anda memakai Git, `git clone https://github.com/readsevenone/kpx-sshveil.git` hasilnya sama.

### 3. Buat vault

1. Di KeePassXC, klik tombol untuk membuat database baru.
2. Ketik namanya, misalnya `Homelab1`, lalu klik **Continue**.
3. Biarkan pengaturan enkripsinya, lalu klik **Continue**.
4. Ketik Master Password yang panjang sebanyak dua kali. Jangan tambahkan key file atau hardware key, karena belum didukung tool ini.
5. Klik **Done**. Saat diminta memilih lokasi, pilih folder `vault` di dalam `kpx-sshveil` dan beri nama file `Homelab1`.

**Berhasil kalau:** file `Homelab1.kdbx` ada di folder `vault`.

> [!IMPORTANT]
> Master Password yang hilang tidak bisa dipulihkan oleh siapa pun. Simpan di tempat aman, dan jangan pernah mengetiknya di chat agent.

Sudah punya database KeePassXC? Database itu bisa dipakai kalau dibuka hanya dengan Master Password. Sebaiknya gunakan vault terpisah yang berisi server saja.

### 4. Tambahkan server

1. Di KeePassXC, tekan **Ctrl + N** untuk menambah entri.
2. Isi empat kolom di bawah ini.
3. Klik **OK**, lalu tekan **Ctrl + S**.

<img src="images/guide-add-server.id.png" alt="Entri KeePassXC dengan Title web-server, Username admin, Password tersembunyi, dan URL ssh://192.0.2.10:22" width="100%">

*Ilustrasi yang disederhanakan. Jendela aslinya punya kolom lain yang boleh dikosongkan.*

Ganti contohnya dengan data server Anda. `22` adalah port SSH yang umum; ganti hanya kalau server Anda memakai port lain.

Ulangi langkah ini untuk setiap server, dengan **Title** yang berbeda.

**Berhasil kalau:** server muncul di daftar KeePassXC dan sudah tersimpan.

### 5. Hubungkan AI agent

Agent perlu tahu lokasi tool ini. Salin baris berikut, lalu ubah foldernya kalau lokasi Anda berbeda:

```markdown
- Akses SSH: gunakan tool di `C:\Tools\kpx-sshveil`. Baca dan patuhi `AGENT.md` di folder itu lebih dulu.
```

Pilih salah satu:

- **Paling mudah:** tempel di awal chat baru dengan agent.
- **Permanen:** tambahkan ke file instruksi agent, biasanya `AGENTS.md` atau `CLAUDE.md`. Anda tidak perlu mengulanginya lagi.

## Setiap kali dipakai

### 6. Buka kunci

Klik dua kali `unlock.cmd` di folder `kpx-sshveil`.

<img src="images/guide-unlock.id.png" alt="Jendela unlock: pilih vault, ketik Master Password, klik Unlock" width="100%">

*Ilustrasi yang disederhanakan.*

**Berhasil kalau:** muncul pesan **Vault unlocked** beserta jumlah **SSH Hosts**. Jumlahnya harus sama dengan server yang Anda tambahkan.

Kalau jumlahnya `0`, kembali ke [langkah 4](#4-tambahkan-server) dan pastikan **URL** diawali `ssh://`.

### 7. Minta ke agent

Tulis permintaan dengan bahasa biasa dan sebutkan **Title** servernya. Mulai dari yang aman, yaitu yang hanya membaca informasi:

> Cek uptime web-server.

Contoh lain:

- *Berapa sisa ruang disk di web-server?*
- *Layanan apa yang gagal di web-server? Jangan ubah apa pun dulu.*

**Berhasil kalau:** agent membalas dengan hasil dari server Anda.

Kalau perintahnya butuh akses administrator, jendela ini muncul di komputer Anda. Perintah itu tidak berjalan sebelum Anda memilih.

<img src="images/guide-sudo.id.png" alt="Jendela izin sudo: cek nama server, baca perintah, lalu pilih Allow Session atau Deny" width="100%">

*Ilustrasi yang disederhanakan.*

> [!WARNING]
> Perintah biasa berjalan **tanpa** jendela ini. Agent bisa melakukan apa pun yang boleh dilakukan pengguna server tersebut, termasuk mengubah atau menghapus file miliknya. Kalau bisa, gunakan akun server dengan akses terbatas.

### 8. Kunci lagi

Klik dua kali `lock.cmd` setelah selesai. Agent tidak bisa lagi menjangkau server Anda, dan semua izin `sudo` dicabut.

Kalau lupa, akses berakhir sendiri setelah 8 jam.

**Berikutnya, mulai dari langkah 6.**

## Masalah dan solusinya

| Yang muncul | Yang perlu dilakukan |
|---|---|
| **keepassxc-cli.exe was not found** | Pasang KeePassXC seperti di [langkah 1](#1-pasang-keepassxc). Kalau terpasang di tempat lain, pilih `keepassxc-cli.exe` di folder instalasinya saat diminta |
| **No .kdbx found** | Klik **Open folder**, taruh file vault di sana, lalu klik **Refresh** |
| **Failed: wrong Master Password, or the database needs a key file** | Ketik ulang password dan cek Caps Lock. Vault yang memakai key file atau hardware key tidak bisa dipakai |
| **SSH Hosts: 0**, atau ada server yang hilang | Pastikan **URL** diawali `ssh://`, lalu tekan **Ctrl + S** di KeePassXC. Pastikan juga vault yang dibuka sudah benar |
| Agent melaporkan **STATUS: LOCKED** | Sesi sudah berakhir atau belum dimulai. Ulangi [langkah 6](#6-buka-kunci) |
| Agent bilang vault terkunci, padahal sudah dibuka | Vault lain yang sedang aktif. Hanya satu yang bisa terbuka. Buka vault yang dibutuhkan |
| **Permission denied** | Username atau password server di KeePassXC salah, atau server tidak menerima login dengan password |
| **Connection timed out** | Cek alamat dan port server, dan pastikan servernya menyala. Server di jaringan privat mungkin butuh VPN |
| `ssh.exe` tidak ditemukan | Buka Start, ketik **Optional Features**, lalu tambahkan **OpenSSH Client** |
| Agent tidak memakai tool ini | Tempel lagi baris dari [langkah 5](#5-hubungkan-ai-agent) dan cek foldernya |

### Coba tanpa agent

Cara ini menunjukkan apakah masalahnya ada di tool atau di agent.

1. Buka kunci vault Anda.
2. Buka folder `kpx-sshveil`, klik kolom alamat di atas, ketik `powershell`, lalu tekan **Enter**.
3. Jalankan perintah berikut dengan nama vault dan server Anda:

```powershell
.\ssh-bridge.cmd status
.\ssh-bridge.cmd list
.\ssh-bridge.cmd run Homelab1:web-server "uptime"
```

Kalau ketiganya berhasil, tool sudah siap. Berikutnya, periksa instruksi agent.

## Cadangan dan pembaruan

- **Cadangan:** salin file `.kdbx` ke tempat aman. File itu ada di dalam folder `kpx-sshveil`, jadi menghapus folder tersebut juga menghapus vault Anda.
- **Pembaruan:** unduh versi baru ke folder baru, lalu salin file `.kdbx` ke folder `vault` di sana. Salin juga `config.json` kalau pernah Anda ubah. Hapus folder lama hanya setelah yang baru berfungsi.

Untuk mengetahui apa yang bisa dan tidak bisa dilihat agent, baca [model keamanan](../README.id.md#model-keamanan).
