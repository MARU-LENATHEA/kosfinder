# Arsitektur Aplikasi: KosFinder (v1)

Dokumen ini mengacu pada [PRD.md](./PRD.md) (`US01`–`US07`) dan aturan kerja di [AGENTS.md](../AGENTS.md) dengan solusi paling sederhana.

---

## 1. Komponen Aplikasi (Pola Screen – Provider – Repository – Supabase)

| Lapisan | Komponen | Tugas Utama | Story Terkait |
| :--- | :--- | :--- | :--- |
| **Screen** | `HomeScreen` | Daftar kos, pencarian area, filter harga/kategori/fasilitas, status kosong & penanda offline. | `US01`, `US02` |
| **Screen** | `KosDetailScreen` | Detail kos, foto, status `Penuh` saat kamar `0`, link Google Maps, tombol **Buka WhatsApp**. | `US03` |
| **Screen** | `LoginScreen` & `RegisterScreen` | Autentikasi masuk dan daftar Pemilik/Admin, validasi input, dan pesan error koneksi. | `US04`, `US07` |
| **Screen** | `OwnerDashboardScreen` & `KosFormScreen` | Daftar kos milik Pemilik login; form tambah, ubah detail/kamar, upload foto, link Google Maps, dan konfirmasi hapus. | `US05`, `US06` |
| **Screen** | `AdminDashboardScreen` | Daftar seluruh kos dan aksi hapus kos yang melanggar/tidak valid. | `US07` |
| **Screen** | `AboutScreen` | Menampilkan informasi aplikasi dan identitas `2415051046 - I Kadek Dimas Pradana`. | Aturan `AGENTS.md` |
| **Provider** | `KosProvider` | State daftar kos, status loading/error/offline, filter lokal, serta operasi tambah/ubah/hapus kos. | `US01`–`US03`, `US05`–`US07` |
| **Provider** | `AuthProvider` | State sesi pengguna aktif, login, register, logout, dan peran (`owner` / `admin`). | `US04`–`US07` |
| **Repository** | `KosRepository` | Query data `kos` ke Supabase, upload foto ke bucket `kos-photos`, serta simpan/baca cache JSON lokal. | `US01`–`US03`, `US05`–`US07` |
| **Repository** | `AuthRepository` | Panggilan Supabase Auth (`signUp`, `signInWithPassword`, `signOut`) dan ambil profil peran dari `profiles`. | `US04`, `US07` |
| **Model & Config** | `Kos`, `UserProfile`, `SupabaseConfig` | Model data + serialisasi JSON serta pembacaan konfigurasi dari `--dart-define`. | `US01`–`US07` |

---

## 2. Daftar Layar dan Alur Navigasi
Navigasi menggunakan `Navigator` bawaan Flutter tanpa package routing tambahan:
1. **`HomeScreen`** *(halaman awal, tanpa login)*:
   - Ketuk kartu kos → **`KosDetailScreen`** → ketuk **Link Google Maps** / **Buka WhatsApp** (membuka aplikasi eksternal).
   - Ketuk tombol **About** → **`AboutScreen`**.
   - Ketuk tombol **Kelola Kos / Masuk**:
     - Jika belum login → **`LoginScreen`** ↔ **`RegisterScreen`**.
     - Setelah login sebagai `owner` → **`OwnerDashboardScreen`** → ketuk Tambah/Edit → **`KosFormScreen`**.
     - Setelah login sebagai `admin` → **`AdminDashboardScreen`**.

---

## 3. Rencana Database & Aturan Akses (Supabase)
Skema lengkap didefinisikan di [001_init.sql](../supabase/migrations/001_init.sql).

### Tabel & Relasi
1. **`public.profiles`** *(relasi 1:1 ke `auth.users.id`)*
   - Kolom: `id` (`uuid`, PK/FK → `auth.users`), `name` (`text`), `whatsapp_number` (`text`), `role` (`text`: `'owner' | 'admin'`, default `'owner'`), `created_at` (`timestamptz`).
2. **`public.kos`** *(relasi N:1 ke `profiles.id` melalui `owner_id`)*
   - Kolom: `id` (`uuid`, PK), `owner_id` (`uuid`, FK → `profiles.id`, default `auth.uid()`), `name` (`text`), `area` (`text`), `address` (`text`), `category` (`text`: `'Putra' | 'Putri' | 'Campur'`), `price_per_month` (`integer`, `> 0`), `available_rooms` (`integer`, `>= 0`), `facilities` (`text[]`), `description` (`text`), `whatsapp_number` (`text`), `gmaps_url` (`text`), `photo_url` (`text`), `created_at` (`timestamptz`), `updated_at` (`timestamptz`).
3. **Storage Bucket `kos-photos`**: Menyimpan foto kos per folder `owner_id`.

### Aturan Akses (Row Level Security)
- **`profiles`**: Lihat oleh pemilik profil sendiri atau `admin`; Tambah hanya saat daftar dengan `id = auth.uid()` dan `role = 'owner'`; Ubah hanya oleh pemilik profil sendiri tanpa mengubah `role`.
- **`kos`**:
  - **Melihat:** Semua pengguna termasuk tanpa login (`US01`, `US02`, `US03`).
  - **Menambah:** Pengguna login dengan `owner_id = auth.uid()` (`US05`).
  - **Mengubah:** Hanya pemilik sah (`owner_id = auth.uid()`) (`US06`).
  - **Menghapus:** Pemilik sah (`owner_id = auth.uid()`) (`US06`) **atau** `admin` (`US07`).
- **`kos-photos` (Storage)**: Lihat publik; unggah/ubah/hapus oleh pemilik folder (`auth.uid()`) atau hapus oleh `admin`.

---

## 4. Konfigurasi Lingkungan (`--dart-define`)
URL dan `anon` key tidak boleh ditulis langsung di kode maupun di-commit di `.env`. Keduanya dibaca saat compile/run melalui:
- `String.fromEnvironment('SUPABASE_URL')`
- `String.fromEnvironment('SUPABASE_ANON_KEY')`

Contoh menjalankan aplikasi secara lokal:
```bash
flutter run --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co --dart-define=SUPABASE_ANON_KEY=<anon-key>
```
`service_role` key dilarang keras digunakan di aplikasi klien maupun dimasukkan ke `--dart-define`.

---

## 5. Cara Rilis (Build APK & GitHub Release)
1. Pastikan `flutter analyze` bersih dan `flutter test` lulus.
2. Bangun APK rilis Android:
   ```bash
   flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
   ```
3. Ambil berkas hasil build di `build/app/outputs/flutter-apk/app-release.apk`.
4. Buat tag versi (contoh `v1.0.0`), push tag ke GitHub, lalu buat **GitHub Release** pada repositori `MARU-LENATHEA/kosfinder` dan lampirkan `app-release.apk`.

---

## 6. Package yang Dibutuhkan
*(Penambahan ke `pubspec.yaml` tetap menunggu persetujuan pengguna saat masuk tahap implementasi sesuai `AGENTS.md`.)*

| Package | Alasan Pemilihan | Story Terkait |
| :--- | :--- | :--- |
| `provider` | State management sederhana sesuai aturan pola `Screen - Provider - Repository`. | `US01`–`US07` |
| `supabase_flutter` | Klien resmi untuk Supabase Auth, query Postgres/RLS, dan upload ke Storage. | `US01`–`US07` |
| `shared_preferences` | Menyimpan cache JSON daftar kos terakhir secara ringan untuk mode offline (lebih sederhana daripada SQLite). | `US01` |
| `image_picker` | Memilih foto kos dari galeri atau kamera Android sebelum diunggah ke Supabase Storage. | `US05`, `US06` |
| `url_launcher` | Membuka aplikasi WhatsApp dan tautan Google Maps dari halaman detail kos. | `US03` |
