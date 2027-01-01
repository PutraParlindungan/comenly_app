# Product Requirements Document (PRD) — Comenly

- **Nama Produk:** Comenly
- **Versi:** 1.0 (MVP)
- **Status:** Siap Pengembangan
- **Platform Target:** Android (HP & Tablet — 1 file `.apk`) dan Windows (`.zip` / `.exe`)
- **Tech Stack Utama:** Flutter (Material 3), YouTube Data API v3, Gemini API / Groq API

---

## 1. Ringkasan Eksekutif
**Comenly** adalah aplikasi lintas platform yang merangkum ratusan komentar media sosial menjadi intisari yang cepat dibaca dalam hitungan detik. Berbeda dari perangkum teks biasa, Comenly menggunakan **analisis sentimen 2 lapisan** (Polaritas + Nuansa) agar komentar netizen yang bernada bercanda atau sarkas tidak salah diklasifikasikan.

Untuk rilis awal (MVP), Comenly berfokus pada **YouTube** dengan model **BYOK (Bring Your Own Key)** yang gratis dan privat, sambil menyiapkan arsitektur modular (*Adapter Pattern* & slot backend) untuk ekspansi ke platform media sosial lain dan mode server di versi mendatang.

---

## 2. Target Pengguna & Masalah Utama
- **Penonton Umum:** Ingin menangkap opini mayoritas, pro-kontra, dan *vibe* kolom komentar tanpa harus membaca ratusan komentar satu per satu.
- **Kreator Konten / Riset:** Ingin cepat menyaring pujian, kritik membangun, dan pertanyaan penonton dari sebuah video.
- **Pengguna Non-Teknis:** Membutuhkan aplikasi siap pasang (`.apk` / `.exe` dari GitHub Releases) dengan pengaturan API Key langsung di dalam UI tanpa menyentuh kode.

---

## 3. Ruang Lingkup Produk

### In-Scope (MVP v1.0)
- Pengambilan komentar **YouTube** via YouTube Data API v3 (opsi limit: `100`, `200`, atau `300` komentar teratas).
- Mode koneksi **BYOK (Aktif)** untuk YouTube API Key dan pilihan provider AI (**Gemini** atau **Groq**).
- Slot UI nonaktif (*"Segera hadir"*) untuk **Mode Langsung Pakai** (backend FastAPI masa depan).
- **Onboarding 3 slide** (*skippable*, tampil 1x saat instalasi pertama) + **Soft Gate** jika API Key belum diatur.
- Pipeline preprocessing (filter spam, teks kosong, duplikat) + analisis LLM **sentimen 2 lapisan**.
- Halaman Hasil dengan *progressive disclosure* (Tab: **Pro & Kontra**, **Topik**, **Highlight**), tombol **Salin Ringkasan**, dan **Refresh**.
- Penyimpanan **Riwayat Lokal** lengkap dengan pencarian, filter sentimen, dan hapus data.
- Halaman **Panduan (`?`)** berisi cara membuat API Key gratis, arti sentimen 2 lapisan, dan info privasi.
- Dukungan tema **Sistem / Light / Dark** serta tampilan responsif (Mobile, Tablet, Desktop).

### Out-of-Scope (Roadmap Versi Berikutnya)
- Login akun pengguna & sinkronisasi cloud antar perangkat.
- Backend server aktif (FastAPI) dan manajemen kuota berbayar.
- Adapter platform tambahan (Reddit, TikTok, Instagram, X, atau mode *paste manual*).
- Build resmi iOS/iPadOS/macOS (membutuhkan perangkat macOS/Xcode) dan Linux.

---

## 4. Kebutuhan Fungsional

### 4.1 Onboarding & Soft Gate
- **Onboarding (3 Slide):**
  1. Penjelasan fungsi utama Comenly.
  2. Penjelasan sistem BYOK (gratis, aman lokal) + info slot Mode Langsung Pakai.
  3. Pilihan aksi: **"Atur API Key Sekarang"** (ke Settings) atau **"Lewati, Lihat Dulu"** (ke Home).
- **Soft Gate:** Jika pengguna melewati onboarding dan menekan **"Rangkum"** di Home saat API Key masih kosong, tampilkan *Bottom Sheet* (Mobile) atau *Dialog* (Desktop) yang menjelaskan kebutuhan BYOK dan tombol cepat menuju Settings.

### 4.2 Home / Dashboard
- Indikator status koneksi kecil (*BYOK aktif* / *Belum ada key*), ikon Panduan (`?`), dan ikon Settings (`⚙`).
- Kolom input URL YouTube dengan tombol cepat **Paste Clipboard**.
- Pemilih batas komentar: `100` / `200` (default) / `300`.
- Tombol utama **"Rangkum"**.
- Daftar **Riwayat Terakhir** (maks. 4–5 item terbaru) dengan tautan **"Lihat Semua"** dan *Empty State* ramah jika belum ada riwayat.

### 4.3 Proses Loading & Pembatalan
- Tampilkan progress bar dan tahapan nyata secara berurutan:
  1. Mengambil judul & metadata video.
  2. Mengunduh komentar YouTube.
  3. Membersihkan spam & duplikat.
  4. Merangkum & menganalisis sentimen 2 lapisan.
- Menyediakan tombol **"Batalkan"** untuk menghentikan proses HTTP yang sedang berjalan.

### 4.4 Halaman Hasil Rangkuman
- **Header Video:** Thumbnail, judul video, nama channel, jumlah komentar dianalisis, jumlah spam yang difilter, tombol **Salin** (format teks rapi siap *share*), dan **Refresh**.
- **Ringkasan & Vibe:** Paragraf TL;DR (2–3 kalimat) diikuti 1 kalimat ringkas suasana (*vibe*) kolom komentar.
- **Sentimen & Nuansa (2 Lapisan):**
  - **Lapisan 1 (Polaritas — Total 100%):** Bar horizontal tipis (`6–8px`) + persentase **Positif**, **Netral**, **Negatif**.
  - **Lapisan 2 (Nuansa/Tag — Independen):** Baris *chip* monokrom untuk **Bercanda/Humor**, **Sarkas/Sindiran**, **Kritik & Saran**, dan **Tanya/Info**.
- **Detail Berbasis Tab (`SegmentedButton` / `TabBar`):**
  - **Pro & Kontra:** Poin pujian utama vs kritik utama (2 kolom berdampingan di Tablet/Desktop, bertumpuk di Mobile).
  - **Topik:** Daftar topik yang paling sering dibahas beserta persentasenya.
  - **Highlight:** 3–5 kutipan komentar perwakilan beserta label sentimen/nuansa dan jumlah *likes*.

### 4.5 Riwayat Lengkap
- Kolom pencarian berdasarkan judul video atau channel.
- Filter berdasarkan sentimen dominan (*Semua / Positif / Netral / Negatif*).
- Aksi buka kembali hasil rangkuman tanpa memanggil API ulang, serta hapus per item.

### 4.6 Settings & Panduan
- **Mode Koneksi API:** Toggle/tab antara **BYOK (Aktif)** dan **Mode Langsung Pakai (Nonaktif — Segera hadir)**.
- **Konfigurasi BYOK:** Input YouTube Data API Key, dropdown provider AI (`Gemini` / `Groq`), input AI API Key, toggle sembunyikan/lihat key, tombol **Tes Koneksi**, tombol **Simpan**, dan tautan panduan pembuatan key gratis.
- **Tampilan & Data:** Pilihan tema (**Sistem / Light / Dark**), info platform aktif (*YouTube*), tombol **Buka Ulang Panduan Awal**, dan **Hapus Semua Riwayat**.

---

## 5. Spesifikasi Pipeline AI & Skema Output JSON

### 5.1 Alur Pipeline Data
1. **Validasi URL:** Cek domain (`youtube.com` / `youtu.be`), ekstrak dan validasi `videoId` via regex.
2. **Fetch Data (`YouTubeAdapter`):** Ambil metadata video (judul, channel, thumbnail) dan komentar teratas sesuai limit. Jika komentar dimatikan atau kosong, hentikan proses tanpa memanggil LLM.
3. **Preprocessing:** Hapus teks kosong, link spam berulang, komentar terlalu pendek tanpa makna, dan duplikat persis; catat jumlah komentar yang difilter.
4. **Prompting Aman:** Kirim **judul video** sebagai konteks bersama daftar komentar yang dibungkus delimiter khusus, disertai instruksi anti-*prompt injection*.
5. **Validasi Output:** Parse dan validasi struktur JSON sebelum ditampilkan ke UI dan disimpan ke riwayat lokal.

### 5.2 Skema JSON Output LLM
```json
{
  "tldr": "Ringkasan 2-3 kalimat mengenai inti diskusi penonton.",
  "vibe": "1 kalimat singkat yang menggambarkan suasana kolom komentar.",
  "sentiment": {
    "positif": 60,
    "netral": 25,
    "negatif": 15
  },
  "nuance": {
    "bercanda": 40,
    "sarkas": 12,
    "kritik_saran": 28,
    "tanya_info": 20
  },
  "pro": [
    "Poin pujian utama 1",
    "Poin pujian utama 2"
  ],
  "kontra": [
    "Poin kritik utama 1",
    "Poin kritik utama 2"
  ],
  "topik": [
    { "nama": "Performa RAM 8GB", "persen": 34 },
    { "nama": "Kualitas audio", "persen": 24 }
  ],
  "highlight": [
    {
      "teks": "Kutipan komentar perwakilan.",
      "polaritas": "Positif",
      "nuansa": "Bercanda",
      "likes": 142
    }
  ]
}
```