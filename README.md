# Comenly

**Comenly** adalah aplikasi lintas platform (**Android** & **Windows**) untuk merangkum ratusan komentar YouTube secara cepat dan objektif lengkap dengan **analisis sentimen 2 lapisan** (Polaritas + Nuansa), menggunakan arsitektur **BYOK (*Bring Your Own Key*)** yang aman di perangkat Anda sendiri.

> **Versi Rilis Saat Ini:** `v1.0.0` (Bahasa Indonesia)

<!--
Slot Screenshot: setelah mengambil tangkapan layar dari HP/Windows, simpan ke folder `docs/screenshots/`
lalu aktifkan baris tabel di bawah ini.

| Beranda (Desktop) | Hasil Analisis (Mobile) | Mode Gelap |
| :---: | :---: | :---: |
| ![Beranda Desktop](docs/screenshots/home-desktop.png) | ![Hasil Analisis Mobile](docs/screenshots/result-mobile.png) | ![Mode Gelap](docs/screenshots/dark-mode.png) |
-->

---

## Fitur Utama

- **Rangkuman Komentar YouTube:** Mendukung tautan `youtube.com` (reguler, Shorts, Live, Embed, Mobile, Music) dan `youtu.be` dengan pilihan batas **100**, **200**, atau **300 komentar**.
- **Analisis Sentimen 2 Lapisan:**
  - **Lapisan 1 — Polaritas (Total 100%):** Persentase sentimen `Positif`, `Netral`, dan `Negatif`.
  - **Lapisan 2 — Nuansa Independen:** Mendeteksi kadar `Bercanda`, `Sarkas`, `Kritik & Saran`, serta `Tanya/Info` dengan mempertimbangkan konteks judul video.
- **Tampilan Hasil Ringkas (*Progressive Disclosure*):** Menampilkan ringkasan **TL;DR**, suasana komentar (**Vibe**), bar sentimen, chip nuansa, serta tab terpisah untuk **Pro & Kontra**, **Topik Utama**, dan **Highlight Komentar** lengkap dengan tombol **Salin** dan **Perbarui**.
- **Pembersihan Spam Otomatis:** Menghapus teks kosong, duplikat, tautan promosi berulang, dan karakter banjir (*char-flood*) sebelum dikirim ke AI.
- **BYOK Multi-Provider AI:** Mendukung **Google Gemini** (`gemini-3.5-flash-lite` sebagai default, `gemini-helium`, `gemini-4-hydrogen`) dan **Groq** (`llama-3.3-70b-versatile` sebagai default, `llama-3.1-8b-instant`) lengkap dengan fitur **Tes Koneksi** ringan.
- **Progres Nyata & Dapat Dibatalkan:** Menampilkan tahapan proses secara bertahap (*Ambil metadata* → *Unduh komentar* → *Filter spam* → *Rangkum AI*) dengan tombol **Batalkan**.
- **Riwayat Lokal Offline:** Tersimpan permanen di SQLite perangkat Anda, dapat dicari berdasarkan judul/channel, difilter berdasarkan sentimen dominan, dibuka kembali tanpa internet, serta dihapus per item atau sekaligus.
- **Antarmuka Material 3 Responsif & Nyaman:**
  - Adaptif di HP (`NavigationBar`), Tablet (`NavigationRail`), dan Desktop (Sidebar yang dapat dilipat).
  - Pilihan tema **Sistem / Light / Dark**, skala teks **85%–130%** (termasuk pintasan desktop `Ctrl +`, `Ctrl -`, `Ctrl 0`, dan `Ctrl + Scroll`), serta menghormati preferensi *Reduced Motion* sistem operasi.
  - Dilengkapi **Onboarding 3 slide**, **Soft Gate** ramah saat API key belum diisi, dan halaman **Panduan** langsung di dalam aplikasi.

---

## Keamanan & Privasi

- **Enkripsi API Key Lokal:** Seluruh API key BYOK disimpan terenkripsi menggunakan **Android Keystore** (Android) dan **Windows Credential Manager** (Windows) via `flutter_secure_storage` — tidak pernah disimpan di `SharedPreferences` atau file teks biasa.
- **Tanpa Server Perantara (Mode BYOK):** Permintaan API dikirim langsung dari perangkat Anda ke Google/YouTube atau Groq melalui **HTTPS** menggunakan *header* autentikasi (bukan *query string*).
- **Privasi Riwayat AI:** Panggilan Gemini Interactions API menggunakan `store: false` sehingga data analisis tidak disimpan di sisi server Google.
- **Anti *Prompt Injection*:** Instruksi sistem dipisahkan secara tegas dari data komentar mentah menggunakan delimiter khusus dan sanitasi baris baru.
- **Hardening Platform:** Android dikonfigurasi dengan `allowBackup="false"` dan `usesCleartextTraffic="false"`. Pesan error di UI selalu ramah dan tidak pernah menampilkan API key, URL mentah, atau *stack trace*.

---

## Cara Instalasi (Pengguna Akhir)

Unduh paket rilis resmi dari halaman **GitHub Releases**:

### Android (HP & Tablet)
1. Unduh file `comenly-v1.0.0-android.apk`.
2. Buka file `.apk` di perangkat Android Anda (izinkan instalasi dari sumber tidak dikenal jika diminta).
3. Buka **Comenly** dan ikuti panduan singkat untuk memasukkan API Key.

### Windows (64-bit)
1. Unduh file `comenly-v1.0.0-windows-x64.zip`.
2. Ekstrak seluruh isi arsip ke satu folder (pastikan semua file `.dll` dan folder `data/` tetap berdampingan dengan `comenly.exe`).
3. Jalankan `comenly.exe`.

### Verifikasi Integritas File (SHA-256)
Untuk memastikan file yang diunduh utuh dan tidak dimodifikasi, cocokkan hash dengan `SHA256SUMS.txt` di halaman Releases menggunakan PowerShell:

```powershell
Get-FileHash .\comenly-v1.0.0-android.apk -Algorithm SHA256
Get-FileHash .\comenly-v1.0.0-windows-x64.zip -Algorithm SHA256
```

---

## Panduan Singkat Setup API Key (BYOK)

Comenly memerlukan **2 API Key gratis** milik Anda sendiri (panduan langkah demi langkah juga tersedia di tab **Panduan** di dalam aplikasi):

1. **YouTube Data API v3 Key** — buat proyek di [Google Cloud Console](https://console.cloud.google.com/), aktifkan **YouTube Data API v3**, lalu buat kredensial API Key.
2. **AI Provider API Key** *(pilih salah satu)*:
   - **Google Gemini (Disarankan):** buat API Key di [Google AI Studio](https://aistudio.google.com/apikey).
   - **Groq (Alternatif Cepat):** buat API Key di [Groq Console](https://console.groq.com/keys).
3. Buka menu **Setelan** di Comenly → tempel kedua key → klik **Simpan** → jalankan **Tes Koneksi**.

---

## Teknologi

| Kategori | Teknologi |
| :--- | :--- |
| **Framework & Bahasa** | Flutter (`3.50+`), Dart (`^3.14.4`), Material 3 (`material_ui`) |
| **State Management** | `flutter_riverpod` (`^3.5.0`) |
| **Networking** | `dio` (`^5.12.0`) — HTTPS dengan timeout eksplisit & `CancelToken` |
| **Penyimpanan Aman** | `flutter_secure_storage` (`^11.2.0`) |
| **Database & Preferensi** | `sqflite`, `sqflite_common_ffi`, `shared_preferences`, `path` |
| **Utilitas & Tipografi** | `url_launcher`, `package_info_plus`, font lokal `Inter` |

---

## Struktur Proyek

```text
comenly_app/
├── android/                  # Konfigurasi Android, manifest, splash screen, & signing opsional
├── windows/                  # Runner Win32 C++ (min window size & ikon desktop)
├── assets/fonts/             # Font lokal Inter (Regular, Medium, SemiBold, Bold)
├── docs/                     # Dokumen PRD, PLAN, catatan pengujian, dan wireframe
├── lib/
│   ├── core/
│   │   ├── constants/        # Katalog model AI, motion token, dan spasi responsif
│   │   ├── errors/           # Hierarki AppException & pemetaan error Dio aman
│   │   ├── theme/            # Palet Sky Coastal, warna netral Light/Dark, & AppTheme
│   │   └── utils/            # Validator URL YouTube & helper format
│   ├── data/
│   │   ├── adapters/         # CommentSourceAdapter & implementasi YouTubeAdapter
│   │   ├── llm/              # LlmProvider, GeminiProvider, & GroqProvider
│   │   ├── local/            # HistoryDatabase (SQLite), SecureStorageService, PreferencesService
│   │   └── models/           # Model SummaryResult, VideoMetadata, CommentItem, ByokConfig
│   ├── domain/
│   │   └── services/         # CommentPreprocessor, PromptBuilder, JsonValidator, Orchestrator, ConnectionTester
│   ├── presentation/
│   │   ├── layout/           # ResponsiveShell (Mobile/Tablet/Desktop + transisi tab)
│   │   ├── providers/        # State Riverpod (tema, teks, BYOK, pipeline, riwayat, versi)
│   │   ├── screens/          # Home, Result, History, Guide, Settings, & Onboarding
│   │   └── widgets/          # Kartu progres loading, soft gate, & komponen UI reusable
│   └── main.dart             # Entry point aplikasi & inisialisasi SQLite FFI desktop
├── test/                     # 72 unit & widget test otomatis
└── pubspec.yaml              # Metadata aplikasi & daftar dependensi
```

---

## Cara Menjalankan & Build dari Source

### Prasyarat
- **Flutter SDK** (Dart `^3.14.4`)
- Untuk target **Android:** Android SDK + JDK 17+ (otomatis tersedia bersama Android Studio)
- Untuk target **Windows:** Visual Studio / Build Tools dengan beban kerja *Desktop development with C++*

### Menjalankan di Mode Pengembangan

```powershell
git clone https://github.com/PutraParlindungan/comenly_app.git
cd comenly_app
flutter pub get
flutter analyze
flutter test
```

Jalankan aplikasi di Windows atau perangkat/emulator Android:

```powershell
flutter run -d windows
# atau untuk Android:
flutter run -d android
```

### Build Rilis Produksi

#### Windows (`.exe`)
```powershell
flutter build windows --release
```
Hasil build tersedia di `build/windows/x64/runner/Release/`.

#### Android (`.apk`)
Secara bawaan, `android/app/build.gradle.kts` mendukung penandatanganan rilis melalui file lokal `android/key.properties` (diabaikan oleh `.gitignore`). Jika file tersebut tidak ada, Gradle otomatis memakai kunci debug sebagai *fallback* lokal.

Untuk menandatangani `.apk` rilis dengan *keystore* milik Anda sendiri, buat file `android/key.properties` dengan struktur berikut (isi dengan kredensial lokal Anda — jangan pernah di-commit):

```properties
storePassword=<password_keystore_anda>
keyPassword=<password_key_anda>
keyAlias=<alias_key_anda>
storeFile=<path_absolut_ke_file_jks_anda>
```

Lalu jalankan:

```powershell
flutter build apk --release
```
Hasil build tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Roadmap

### `v1.1.0`
- **Dukungan Multi-Bahasa (ID / EN):** Pilihan bahasa antarmuka dan bahasa hasil rangkuman antara **Bahasa Indonesia** dan **English**.

### Rencana Mendatang
- **Sumber Komentar Tambahan:** Menambahkan implementasi `CommentSourceAdapter` baru untuk platform lain (misalnya Reddit, TikTok, atau tempel daftar komentar manual).
- **Mode Langsung Pakai (Opsional):** Koneksi ke backend FastAPI bagi pengguna yang ingin langsung memakai Comenly tanpa perlu menyiapkan API Key sendiri.
- **Ekspor Hasil:** Ekspor ringkasan ke Markdown / teks terformat untuk dokumentasi riset atau kreator konten.
