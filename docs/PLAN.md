# Execution Plan (PLAN.md) — Comenly

Dokumen ini adalah peta kerja bertahap untuk membangun **Comenly** (v1.0 MVP) di **Google Antigravity**.

> **Aturan Eksekusi untuk Agent:**
> 1. Kerjakan **satu fase saja** dalam satu sesi/perintah. Jangan melompat ke fase berikutnya sebelum semua *Definition of Done* (DoD) di fase aktif terpenuhi.
> 2. Selalu rujuk `AGENTS.md`, `docs/PRD.md`, dan referensi visual di `docs/wireframe/`.
> 3. Jalankan perintah verifikasi (`flutter analyze` / `flutter test`) di akhir setiap fase dan pastikan nol error sebelum melapor selesai.

---

## Fase 0: Inisialisasi Proyek & Struktur Folder
**Tujuan:** Menyiapkan proyek Flutter yang bersih, aman untuk GitHub, dan memiliki arsitektur modular sejak awal.

### Tugas
1. Inisialisasi proyek Flutter untuk target **Android** dan **Windows** (`flutter create --platforms=android,windows .`).
2. Perbarui `.gitignore` agar mencakup `.env`, `*.jks`, `key.properties`, serta file build/cache lokal.
3. Pasang *dependency* inti di `pubspec.yaml` (minta konfirmasi user jika menambah paket di luar daftar ini):
   - `flutter_secure_storage` (penyimpanan API Key terenkripsi)
   - `dio` atau `http` (HTTP client dengan dukungan *timeout* & *cancel token*)
   - `shared_preferences` (preferensi tema & status onboarding)
   - `sqflite` / `hive` (riwayat rangkuman lokal)
   - State management pilihan (misal `flutter_riverpod` atau `provider`)
   - `url_launcher` (membuka tautan panduan pembuatan API Key)
4. Buat kerangka struktur folder `lib/`:
   ```text
   lib/
   ├── core/
   │   ├── constants/      # Warna, breakpoint, konstanta teks
   │   ├── errors/         # Custom exception & pemetaan pesan ramah
   │   ├── theme/          # Material 3 Light & Dark ThemeData
   │   └── utils/          # Validator URL YouTube, formatter salin teks
   ├── data/
   │   ├── adapters/       # CommentSourceAdapter & YouTubeAdapter
   │   ├── llm/            # LlmProvider, GeminiProvider, GroqProvider
   │   ├── local/          # SecureStorageService & HistoryDatabase
   │   └── models/         # VideoMetadata, CommentItem, SummaryResult
   ├── domain/
   │   └── services/       # CommentPreprocessor, SummarizerOrchestrator
   ├── presentation/
   │   ├── layout/         # ResponsiveShell (Mobile/Tablet/Desktop)
   │   ├── screens/        # onboarding, home, result, history, settings, guide
   │   └── widgets/        # Komponen reusable (SentimentBar, SoftGate, dll.)
   └── main.dart
   ```

### Definition of Done (DoD)
- `flutter pub get` dan `flutter analyze` berjalan tanpa error.
- Struktur folder `lib/` terbentuk rapi dan `.gitignore` sudah melindungi file sensitif.

---

## Fase 1: Fondasi UI Material 3, Tema & Navigasi Responsif
**Tujuan:** Membangun kerangka tampilan **Comenly** yang bersih (90% netral, 10% aksen `#2563EB`) dan otomatis beradaptasi di HP, Tablet, dan Windows.

### Tugas
1. Implementasikan `AppTheme` (`lib/core/theme/app_theme.dart`) dengan `useMaterial3: true`:
   - **Light Mode:** Background `#F7F8FA`, Surface `#FFFFFF`, Teks `#111827`, Aksen `#2563EB`.
   - **Dark Mode:** Background `#0E1116`, Surface `#161B22`, Teks `#E6EDF3`, Aksen `#3B82F6`.
   - Tanpa border keras pada kartu; gunakan perbedaan warna surface halus dan `Divider` tipis.
2. Buat state management untuk **ThemeMode** (*Sistem / Light / Dark*) yang tersimpan di `SharedPreferences`.
3. Bangun `ResponsiveShell` menggunakan `LayoutBuilder`:
   - `< 600px` (Mobile): AppBar atas minimalis + konten 1 kolom.
   - `600–900px` (Tablet): `NavigationRail` ramping (`68px`) di kiri + area konten responsif.
   - `> 900px` (Desktop): Sidebar penuh (`184px`) di kiri + konten terpusat (`max-width: 780px`).
4. Siapkan halaman *placeholder* untuk navigasi: **Home**, **Riwayat**, **Settings**, dan **Panduan (`?`)**.

### Definition of Done (DoD)
- Aplikasi bisa dijalankan di Windows (`flutter run -d windows`).
- Resize jendela Windows secara dinamis memicu perpindahan mulus antara layout Mobile → Tablet → Desktop.
- `flutter analyze` lolos tanpa peringatan kritis.

---

## Fase 2: Onboarding (3 Slide), Settings BYOK & Secure Storage
**Tujuan:** Menyelesaikan pengalaman pengguna baru (*first-run experience*), penyimpanan API Key yang aman, dan fitur *Soft Gate*.

### Tugas
1. Bangun `SecureStorageService` memakai `flutter_secure_storage` untuk membaca, menyimpan, dan menghapus:
   - `youtube_api_key`
   - `ai_provider` (`gemini` / `groq`)
   - `ai_api_key`
2. Bangun layar **Onboarding (3 Slide)** yang muncul 1x saat instalasi pertama (status disimpan di `SharedPreferences`):
   - Slide 1: Fungsi utama Comenly.
   - Slide 2: Penjelasan sistem BYOK + info slot Mode Langsung Pakai.
   - Slide 3: Tombol **"Atur API Key Sekarang"** (ke Settings) dan **"Lewati, Lihat Dulu"** (ke Home).
3. Bangun layar **Settings**:
   - Segmented control mode API: **BYOK (Aktif)** vs **Mode Langsung Pakai (Nonaktif — Segera hadir)**.
   - Form input YouTube Key, dropdown Gemini/Groq, input AI Key (dengan *toggle obscureText*).
   - Tombol **"Tes Koneksi"** (memanggil endpoint ringan untuk validasi key tanpa memboroskan kuota) dan tombol **"Simpan"**.
   - Tautan panduan bikin key gratis (`url_launcher`), pilihan Tema (Sistem/Light/Dark), tombol **Buka Ulang Panduan Awal**, dan **Hapus Semua Riwayat**.
4. Bangun komponen **Soft Gate** (*Bottom Sheet* di Mobile, *Dialog* di Desktop) yang muncul jika user menekan *"Rangkum"* saat API Key belum diatur.

### Definition of Done (DoD)
- API Key tersimpan terenkripsi dan tetap ada setelah aplikasi di-*restart*.
- Tidak ada log `print()` / `debugPrint()` yang mencetak isi API Key.
- Onboarding muncul hanya 1x dan bisa diputar ulang dari Settings/Panduan.
- `flutter analyze` lolos bersih.

---

## Fase 3: Data Layer — YouTube Adapter & Preprocessing
**Tujuan:** Mengambil metadata & komentar YouTube secara aman, bersih dari spam, dan siap ekspansi ke platform lain.

### Tugas
1. Buat `YoutubeUrlValidator` (`lib/core/utils/`):
   - Validasi domain hanya `youtube.com` / `youtu.be`.
   - Ekstrak dan validasi `videoId` (11 karakter alfanumerik/`-`/`_`) menggunakan regex.
2. Buat abstraksi `CommentSourceAdapter` dan implementasi `YouTubeAdapter`:
   - Ambil metadata video (judul, channel, thumbnail) dan komentar teratas sesuai limit (`100` / `200` / `300`) via HTTPS YouTube Data API v3.
   - Pasang *timeout* (`15–30 detik`) dan dukungan *cancel token*.
   - Deteksi kondisi komentar dinonaktifkan (`commentsDisabled`) atau kosong, lalu lempar *custom exception* khusus agar tidak memanggil LLM.
3. Buat `CommentPreprocessor`:
   - Hapus komentar kosong, teks sangat pendek tanpa makna, link spam berulang, dan duplikat persis.
   - Kembalikan daftar komentar bersih beserta jumlah `filteredSpamCount`.
4. Petakan error HTTP (403, 429, 404, offline/timeout) ke kelas `AppException` dengan pesan ramah pengguna.

### Definition of Done (DoD)
- Unit test lolos untuk `YoutubeUrlValidator` (URL valid, short link, URL tidak valid/berbahaya) dan `CommentPreprocessor` (filter duplikat & spam).
- `flutter analyze` dan `flutter test` lolos tanpa error.

---

## Fase 4: AI Engine — Prompting Aman, Gemini/Groq & Validasi JSON
**Tujuan:** Menghubungkan aplikasi ke Gemini dan Groq dengan proteksi *prompt injection* dan keluaran JSON sentimen 2 lapisan yang konsisten.

### Tugas
1. Buat model `SummaryResult` (sesuai skema JSON di `docs/PRD.md`):
   - `tldr`, `vibe`, `sentiment` (`positif`, `netral`, `negatif`), `nuance` (`bercanda`, `sarkas`, `kritik_saran`, `tanya_info`), `pro`, `kontra`, `topik`, dan `highlight`.
2. Buat *Prompt Builder* yang aman:
   - Sertakan **judul video** sebagai konteks.
   - Pisahkan *system instruction* dari data komentar mentah (bungkus komentar dalam tag `<comments_data>...</comments_data>`).
   - Tegaskan instruksi anti-*prompt injection* bahwa isi komentar adalah data untuk dianalisis, bukan perintah.
   - Minta output ketat dalam format JSON (*JSON mode* / `responseMimeType: application/json`).
3. Buat abstraksi `LlmProvider` dan implementasi `GeminiProvider` serta `GroqProvider` (HTTPS, *timeout*, *cancel token*, tanpa log key).
4. Buat parser & validator JSON:
   - Normalisasi ringan jika total `positif + netral + negatif` meleset 1–2% agar selalu tepat `100%`.
   - Tangani error jika respons AI tidak valid (lempar `InvalidAiResponseException` untuk memicu tombol *Coba Lagi*).
5. Buat `SummarizerOrchestrator` yang menyatukan Fase 3 + Fase 4 dan memancarkan *stream/callback* progres 4 tahap nyata.

### Definition of Done (DoD)
- Unit test lolos untuk parsing JSON valid, normalisasi sentimen 100%, dan penanganan JSON rusak.
- `flutter analyze` dan `flutter test` lolos tanpa error.

---

## Fase 5: Layar Utama — Home, Loading Bertahap & Halaman Hasil
**Tujuan:** Menghubungkan seluruh pipeline ke UI utama sesuai wireframe v3.

### Tugas
1. Bangun layar **Home**:
   - Header status koneksi (titik hijau *BYOK* / amber *Belum ada key*) + ikon `?` dan `⚙`.
   - Kartu input lega: kolom URL YouTube + tombol **Paste** di dalam kolom + pemilih limit (`100` / `200` / `300`) + tombol utama **"Rangkum"**.
   - Daftar **Riwayat Terakhir** datar dengan `Divider` tipis + *Empty State* bersih.
2. Bangun tampilan **Loading Bertahap**:
   - Progress bar + 4 status nyata (*Metadata* → *Unduh komentar* → *Filter spam* → *Rangkum AI*).
   - Tombol **"Batalkan"** yang benar-benar membatalkan request HTTP aktif.
3. Bangun layar **Hasil Rangkuman**:
   - Header video (thumbnail, judul, channel, jumlah komentar & spam difilter) + tombol **Salin** (format teks rapi ke clipboard) dan **Refresh**.
   - Blok **Ringkasan & Vibe** (tanpa kotak berlapis).
   - Kartu **Sentimen & Nuansa**: bar horizontal tipis (`7px`) untuk Lapisan 1 + baris *chip* monokrom untuk Lapisan 2.
   - `SegmentedButton` / Tab untuk detail:
     - **Pro & Kontra** (2 kolom di Tablet/Desktop, bertumpuk di Mobile).
     - **Topik** (daftar topik + persentase).
     - **Highlight** (kutipan komentar dengan garis aksen tipis, label, dan jumlah *likes*).
4. Implementasikan tampilan error tenang (kartu netral + garis aksen tipis / *Snackbar*) untuk 4 skenario error utama.

### Definition of Done (DoD)
- Alur *end-to-end* berhasil: Paste link YouTube → Loading bertahap → Hasil tampil lengkap & responsif → Salin ke clipboard berfungsi.
- Pembatalan saat loading berfungsi bersih tanpa *crash* atau *memory leak*.
- `flutter analyze` lolos tanpa error.

---

## Fase 6: Riwayat Lokal, Panduan (`?`) & Polishing UX
**Tujuan:** Melengkapi fitur pendukung agar aplikasi terasa matang dan siap dipakai harian.

### Tugas
1. Implementasikan `HistoryDatabase` lokal untuk menyimpan setiap hasil rangkuman secara otomatis.
2. Bangun layar **Riwayat Lengkap**:
   - Kolom pencarian berdasarkan judul video/channel.
   - Filter berdasarkan sentimen dominan (*Semua / Positif / Netral / Negatif*).
   - Buka ulang hasil rangkuman secara instan (offline, tanpa panggil API) + hapus per item.
3. Bangun layar **Panduan (`?`)**:
   - Langkah singkat membuat YouTube Data API Key & Gemini/Groq API Key.
   - Penjelasan singkat arti Sentimen 2 Lapisan.
   - Transparansi privasi (data & key hanya disimpan lokal) + tombol **Putar Ulang Onboarding**.
4. Poles transisi, *loading skeleton* ringan, dan konsistensi *spacing* di Light & Dark Mode.

### Definition of Done (DoD)
- Riwayat bertahan setelah aplikasi ditutup & dibuka kembali; pencarian dan filter bekerja akurat.
- Seluruh layar terlihat rapi di Light Mode dan Dark Mode (Mobile, Tablet, Desktop).
- `flutter analyze` lolos tanpa error.

---

## Fase 7: Pengujian, Audit Keamanan & Build Rilis GitHub
**Tujuan:** Memastikan aplikasi stabil, aman, dan siap dibagikan di GitHub Releases.

### Tugas
1. Jalankan seluruh unit test & widget test (`flutter test`).
2. **Audit Keamanan Final:**
   - Pastikan tidak ada API Key yang ter-*hardcode* atau tersimpan di `SharedPreferences`.
   - Pastikan tidak ada `print()` / `debugPrint()` yang membocorkan key atau header.
   - Pastikan `.gitignore` sudah mengecualikan file rahasia.
3. Perbarui `README.md` (deskripsi Comenly, fitur, *screenshot*, cara install dari GitHub Releases, dan panduan BYOK).
4. Build artefak rilis:
   - **Android (HP & Tablet):** `flutter build apk --release`
   - **Windows:** `flutter build windows --release` (kemas folder `Release` menjadi `.zip`)
5. Buat checksum **SHA-256** untuk file `.apk` dan `.zip` guna dilampirkan di halaman GitHub Releases.

### Definition of Done (DoD)
- `flutter analyze` dan `flutter test` 100% hijau.
- File `.apk` terpasang & berjalan normal di perangkat Android, dan `.exe` berjalan normal di Windows tanpa error.