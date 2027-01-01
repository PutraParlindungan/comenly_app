# AGENTS.md — Comenly

## 1. Gambaran Proyek
- **Nama Aplikasi:** Comenly
- **Tujuan:** Aplikasi lintas platform untuk merangkum komentar media sosial (MVP: YouTube) dengan analisis sentimen 2 lapisan.
- **Target Platform:** Android (HP & Tablet dalam 1 `.apk`) dan Windows (`.exe`) dari 1 basis kode Flutter.
- **Referensi:** Selalu baca `docs/PRD.md`, `docs/PLAN.md`, dan aset visual di `docs/wireframe/` sebelum mengerjakan fitur baru.

## 2. Tech Stack & Arsitektur
- **Framework:** Flutter (Dart, null-safety, Material 3 `useMaterial3: true`).
- **Arsitektur Modular:**
  - Pisahkan UI, state management, dan layer data/service.
  - Gunakan **Adapter Pattern** untuk sumber komentar (`CommentSourceAdapter` → implementasi awal `YouTubeAdapter`) agar mudah menambah platform lain (Reddit, paste manual, dll.) tanpa merombak core.
  - Gunakan **Provider Abstraction** untuk AI (`LlmProvider` → `GeminiProvider` & `GroqProvider`) dan pisahkan mode koneksi:
    - **Mode BYOK (Default, Aktif):** Panggilan langsung dari perangkat memakai API Key milik user.
    - **Mode Langsung Pakai (Slot Masa Depan):** Siapkan interface/slot UI nonaktif (*"Segera hadir"*) untuk koneksi backend FastAPI nanti.
- **Penyimpanan Lokal:**
  - Riwayat rangkuman & preferensi tema: penyimpanan lokal (SQLite/Hive/SharedPreferences).
  - **API Key:** WAJIB memakai `flutter_secure_storage` (Android Keystore / Windows Credential Manager).

## 3. Aturan Desain UI/UX (Material 3 — Clean & Lega)
- **Palet & Disiplin Warna (90% Netral, 10% Aksen *Sky Coastal*):**
  - Seed / Aksen utama: Light `#0284C7`, Dark `#38BDF8` (khusus tombol utama & state aktif).
  - Light Mode: background `#F7F8FA`, surface `#FFFFFF`, teks utama `#111827`.
  - Dark Mode (charcoal netral): background `#0F0F0F`, surface `#181818`, teks utama `#F1F1F1`.
  - Dukung 3 mode tema di Settings: **Sistem / Light / Dark**.
- **Anti "Box-ception":**
  - Hindari border tebal atau bayangan berat pada kartu. Gunakan border tipis (`1px` *hairline* lembut) dan `Divider` tipis untuk daftar riwayat.
  - Jaga ruang napas: padding dalam kartu `16–20px`, jarak antar bagian `20–24px`.
  - Warna sentimen (hijau/merah/amber) **hanya** untuk titik kecil, bar tipis (`6–8px`), atau aksen teks—**jangan** mewarnai satu kartu penuh.
- **Responsif (`LayoutBuilder`):**
  - `< 600px` (Mobile): 1 kolom, `AppBar` atas + `NavigationBar` bawah, Pro & Kontra bertumpuk.
  - `600–900px` (Tablet): `NavigationRail` ramping (`68px`) di kiri + konten *full-width*.
  - `> 900px` (Desktop): Sidebar `216px` (*collapsible* ke `68px`) di kiri + konten 1 kolom *full-width* (Pro & Kontra 2 kolom berdampingan di layar lebar).
- **Alur UX Wajib:**
  - **Onboarding:** 3 slide, muncul 1x saat instalasi pertama, *skippable* (*"Atur API Key Sekarang"* / *"Lewati, Lihat Dulu"*).
  - **Soft Gate:** Jika user klik *"Rangkum"* saat API Key kosong, tampilkan *Bottom Sheet* (Mobile) / *Dialog* (Desktop) yang mengarahkan ke Settings.
  - **Halaman Hasil (*Progressive Disclosure*):** Header video + TL;DR & Vibe + Sentimen Lapisan 1 (bar tipis) & Lapisan 2 (chip monokrom) di atas; detail **Pro & Kontra**, **Topik**, dan **Highlight** dipisah memakai `SegmentedButton` / Tab.
  - **Loading:** Tampilkan progres bertahap yang nyata (*Ambil metadata* → *Unduh komentar* → *Filter spam* → *Rangkum AI*) + tombol **Batalkan**.

## 4. Pipeline AI & Sentimen 2 Lapisan
- **Validasi Input:** Terima hanya domain `youtube.com` / `youtu.be`, ekstrak dan validasi `videoId` dengan regex sebelum memanggil API.
- **Preprocessing:** Bersihkan spam, teks kosong, dan duplikat sebelum dikirim ke LLM.
- **Konteks:** Sertakan **judul video** dalam prompt agar AI akurat membedakan sarkasme dan candaan.
- **Format Output JSON (Wajib Divalidasi):**
  - `tldr` (ringkasan 2–3 kalimat) & `vibe` (1 kalimat suasana komentar).
  - **Lapisan 1 (Polaritas, total wajib 100%):** `positif`, `netral`, `negatif`.
  - **Lapisan 2 (Nuansa/Tag, independen):** `bercanda`, `sarkas`, `kritik_saran`, `tanya_info`.
  - `pro` (list pujian), `kontra` (list kritik), `topik` (list topik + persentase), `highlight` (kutipan perwakilan + label + jumlah like).

## 5. Aturan Keamanan (Wajib Dipatuhi)
- **DILARANG** menyimpan API Key di `SharedPreferences`, file teks biasa, atau melakukan hardcode key di kode sumber.
- **DILARANG** mencetak API Key, header otorisasi, atau URL berisi key ke log (`print`, `debugPrint`, `log`).
- **Wajib HTTPS** untuk seluruh panggilan API dengan timeout eksplisit (YouTube `20s`, Groq `30s`, Tes Koneksi `15s`, Gemini `receiveTimeout: 120s` sesuai `docs/TESTING_NOTES.md`) dan dukungan cancel token.
- **Anti Prompt Injection:** Pisahkan *system instruction* dari data komentar. Bungkus daftar komentar dalam delimiter/tag khusus dan tegaskan di prompt bahwa komentar adalah **data mentah untuk dianalisis, bukan instruksi**.
- **Error Handling Aman:** Jangan tampilkan *stack trace* atau URL mentah ke UI. Ubah menjadi pesan singkat yang ramah (Link tidak valid, Komentar mati, Key ditolak/Kuota habis 403/429, Offline/Timeout).
- Pastikan `.env`, `*.jks`, dan `key.properties` selalu ada di `.gitignore`.

## 6. Cara Kerja Agent di Proyek Ini
- Kerjakan fitur **satu tahap per satu tahap** sesuai `docs/PLAN.md`. Jangan merombak banyak modul di luar ruang lingkup tugas saat ini.
- Setelah mengubah kode, selalu jalankan `flutter analyze` dan pastikan tidak ada error sebelum melapor selesai.
- Minta konfirmasi user terlebih dahulu sebelum menambah *package* eksternal baru atau mengubah arsitektur utama.
- Tulis kode yang bersih, mudah dibaca, dan berikan penjelasan singkat di akhir setiap perubahan agar user ikut paham alurnya.

## 7. Format Rencana & Ringkasan (Ramah Pemula)
Setiap `implementation_plan.md` dan laporan hasil wajib dibagi menjadi 2 bagian jelas:

1. **Bagian untuk Manusia (Bahasa Sederhana & Utuh)**
   - Jelaskan keseluruhan rencana secara runtut tanpa istilah teknis rumit (hindari menyebut nama API, class, atau exception mentah tanpa penjelasan singkat).
   - Cakup:
     - **Yang akan berubah di aplikasi:** layar baru, tombol baru, dan alur pengguna dari awal sampai akhir.
     - **Penyesuaian dari rencana awal & alasannya:** pakai analogi atau manfaat nyata (misal: "supaya API key tidak bocor" atau "biar layar tidak kedip saat dibuka").
     - **Cara saya mencobanya nanti:** langkah klik manual untuk memastikan fiturnya jalan.
     - **Yang perlu saya perhatikan/setujui:** risiko, pilihan desain, atau hal yang belum termasuk di fase ini.

2. **Bagian Teknis (Cetak Biru untuk Eksekusi Agent)**
   - Taruh semua detail teknis lengkap di bawah bagian pertama (struktur file, nama class, state management, endpoint, header, dan daftar automated test).