# KosFinder

**KosFinder** adalah aplikasi mobile Android berbasis Flutter dan Supabase untuk membantu mahasiswa maupun masyarakat mencari informasi kos di sekitar kampus, serta membantu pemilik kos memperbarui data dan ketersediaan kamar secara terpusat.

## Fitur (Rencana & Cakupan Versi 1)

- **Pencari Kos (tanpa login):**
  - Melihat daftar kos (termasuk penyimpanan cache lokal agar tetap terbaca saat offline).
  - Mencari kos berdasarkan area dan menyaring berdasarkan harga per bulan, kategori (`Putra` / `Putri` / `Campur`), dan fasilitas.
  - Melihat detail kos (foto, harga, fasilitas, status `Penuh` bila kamar tersedia `0`, tautan Google Maps) dan menghubungi pemilik melalui tombol **Buka WhatsApp**.
- **Pemilik Kos (wajib login):**
  - Mendaftar dan masuk ke akun pemilik.
  - Menambah kos baru (termasuk upload foto dan tautan Google Maps), mengubah data/ketersediaan kamar, dan menghapus kos miliknya sendiri.
- **Admin (wajib login):**
  - Memoderasi dan menghapus listing kos yang bermasalah atau tidak valid.
- **Halaman About:**
  - Menampilkan informasi aplikasi dan identitas pengembang (`2415051046 - I Kadek Dimas Pradana`).

> **Catatan status `v0.1.0`:** Tahap ini mencakup fondasi proyek, skema database & policy RLS Supabase (`supabase/migrations/001_init.sql`), dokumentasi (`docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TASKS.md`, `docs/test-plan.md`), konfigurasi `--dart-define`, dan `AboutScreen`. Implementasi fitur lanjutan dikerjakan bertahap sesuai `docs/TASKS.md`.

## Cara menjalankan

Konfigurasi Supabase (`SUPABASE_URL` dan `SUPABASE_ANON_KEY`) dibaca melalui `--dart-define`, tidak disimpan di dalam kode sumber maupun di-commit ke repository. Ganti nilai contoh palsu di bawah dengan kredensial proyek Supabase Anda:

```bash
flutter run --dart-define=SUPABASE_URL=https://contoh-proyek.supabase.co --dart-define=SUPABASE_ANON_KEY=contoh-anon-key-palsu
```

Untuk membangun APK rilis:

```bash
flutter build apk --release --dart-define=SUPABASE_URL=https://contoh-proyek.supabase.co --dart-define=SUPABASE_ANON_KEY=contoh-anon-key-palsu
```

> Jangan pernah memasukkan `service_role` key ke dalam `--dart-define` maupun kode aplikasi.

## Batasan Versi 1

Versi pertama **tidak** mencakup:
- Pembayaran online di dalam aplikasi.
- Fitur chat di dalam aplikasi (kontak diarahkan ke WhatsApp).
- Ulasan dan rating kos.
- Rekomendasi berbasis AI.
- Verifikasi identitas pemilik (KTP/dokumen).
- Peta interaktif di dalam aplikasi (digantikan tautan Google Maps).
