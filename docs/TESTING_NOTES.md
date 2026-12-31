# Catatan Pengujian Asli — Comenly

Dokumen ini mencatat hasil uji coba nyata (*end-to-end*) dengan link YouTube dan API Key asli agar temuan teknis tidak hilang saat melanjutkan ke fase berikutnya.

---

## Uji Coba Fase 5 (Windows — 2026-12-31)

### Skenario yang Berhasil Lancar
Seluruh model Gemini berhasil merangkum dengan rapi pada video uji normal:
- **`gemini-helium`** — 149 komentar (*Relaxing Medieval Fantasy*) → **Berhasil**
- **`gemini-4-hydrogen`** — 195 komentar (*Medieval Traveler's Journey*) → **Berhasil**
- **`gemini-3.5-flash-lite`** — 183 komentar & 34 komentar → **Berhasil**

### Anomali yang Ditemukan
- **Video:** `pwg_tH0cuJA` (~34 komentar bersih)
- **Gejala:**
  - `gemini-helium` dan `gemini-4-hydrogen` gagal di video ini (`jenis=receive`, timeout di `60.1d` maupun `120.1d`, atau muncul pesan *"Gagal memproses permintaan"*).
  - `gemini-3.5-flash-lite` berhasil lancar pada video yang sama.
- **Dugaan Penyebab:**
  - Bukan bug koneksi umum (karena `connect` dan `send` berhasil, dan video dengan 149–195 komentar lancar).
  - Kemungkinan besar dipicu oleh konten/karakter spesifik pada komentar video `pwg_tH0cuJA` atau perilaku *reasoning* / server pada model reasoning di *free tier*.

### Keputusan Teknis yang Diterapkan
1. **`gemini-3.5-flash-lite` dijadikan default Gemini** di `lib/core/constants/ai_models.dart` karena paling cepat, stabil, dan hemat kuota harian.
2. **`gemini-helium` dan `gemini-4-hydrogen` tetap tersedia** di dropdown Setelan dengan `thinking_level: 'low'` dan keterangan bahwa keduanya dapat lebih lambat/antre di *free tier*.
3. **`receiveTimeout` di `GeminiProvider`** dipertahankan di **120 detik** (dengan tombol **Batalkan** aktif kapan saja).
4. **Skema `responseJsonSchema`** disederhanakan (tanpa `minimum`/`maximum` di server); validasi rentang & normalisasi tepat 100% tetap ditangani oleh `SummaryJsonParser`.
5. **Teks diagnosa sementara dihapus** dari pesan error UI agar tampilan kembali bersih dan ramah pengguna.
