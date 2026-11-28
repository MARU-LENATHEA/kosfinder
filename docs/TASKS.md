# Daftar Task: KosFinder (v1)

Disusun berdasarkan [PRD.md](./PRD.md) dan [ARCHITECTURE.md](./ARCHITECTURE.md) dalam urutan *vertical slice*. Setiap selesai satu slice, aplikasi harus tetap dapat dikompilasi dan dijalankan.

## Slice 1: Daftar dan Detail Kos
| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T01 | Setup `SupabaseConfig` (`--dart-define`), `main.dart` dasar, package `provider` & `supabase_flutter`, serta `AboutScreen` (`2415051046 - I Kadek Dimas Pradana`). | `US01` (fondasi), `AGENTS.md` | `pubspec.yaml`, `lib/config/supabase_config.dart`, `lib/screens/about_screen.dart`, `lib/main.dart`, `test/about_screen_test.dart` | `flutter analyze`, `flutter test`, jalankan app & buka `AboutScreen`. | SELESAI |
| T02 | Buat model `Kos`, `KosRepository` (fetch Supabase + cache `shared_preferences`), dan `KosProvider`. | `US01` (`US01-AC1`, `US01-AC2`, `US01-AC3`) | `pubspec.yaml`, `lib/models/kos.dart`, `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `test/kos_provider_test.dart` | `flutter analyze` dan `flutter test test/kos_provider_test.dart` (data normal, kosong, & cache offline). | SELESAI |
| T03 | Buat `HomeScreen` daftar kos (label `Penuh` jika kamar `0`, status kosong, penanda offline & coba lagi) dan hubungkan ke `main.dart`. | `US01` (`US01-AC1`, `US01-AC2`, `US01-AC3`) | `lib/screens/home_screen.dart`, `lib/main.dart`, `test/home_screen_test.dart` | `flutter analyze`, `flutter test`, jalankan app di device & cek daftar/kosong/offline. | SELESAI |
| T04 | Buat `KosDetailScreen` (foto, detail kos, status `Penuh`, link Google Maps, & tombol **Buka WhatsApp** via `url_launcher`). | `US03` (`US03-AC1`, `US03-AC2`) | `pubspec.yaml`, `lib/screens/kos_detail_screen.dart`, `lib/screens/home_screen.dart`, `test/kos_detail_screen_test.dart` | `flutter analyze`, `flutter test`, jalankan app, ketuk kos & uji tombol Google Maps / Buka WhatsApp. | SELESAI |

## Slice 2: Pencarian dan Filter
| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T05 | Tambah state & logika filter di `KosProvider` (pencarian area, rentang harga per bulan, kategori Putra/Putri/Campur, fasilitas, & reset). | `US02` (`US02-AC1`, `US02-AC2`) | `lib/providers/kos_provider.dart`, `test/kos_filter_test.dart` | `flutter analyze` dan `flutter test test/kos_filter_test.dart` (filter cocok & hasil kosong). | SELESAI |
| T06 | Tambah UI kolom cari area, kontrol filter, tampilan `"Kos tidak ditemukan"`, dan tombol reset filter di `HomeScreen`. | `US02` (`US02-AC1`, `US02-AC2`) | `lib/screens/home_screen.dart`, `test/home_filter_widget_test.dart` | `flutter analyze`, `flutter test`, jalankan app & uji pencarian, filter, serta reset. | SELESAI |

## Slice 3: Login Pemilik
| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T07 | Buat model `UserProfile`, `AuthRepository` (`signUp`, `signIn`, `signOut`, baca `profiles.role`), dan `AuthProvider`. | `US04`, `US07` (`US04-AC1`, `US04-AC2`) | `lib/models/user_profile.dart`, `lib/repositories/auth_repository.dart`, `lib/providers/auth_provider.dart`, `test/auth_provider_test.dart` | `flutter analyze` dan `flutter test test/auth_provider_test.dart` (login/daftar valid & error koneksi). | SELESAI |
| T08 | Buat `LoginScreen`, `RegisterScreen`, dan tombol Masuk/Kelola di `HomeScreen` (arahkan sesi `owner`/`admin`). | `US04` (`US04-AC1`, `US04-AC2`) | `lib/screens/login_screen.dart`, `lib/screens/register_screen.dart`, `lib/screens/home_screen.dart`, `lib/main.dart`, `test/auth_screens_test.dart` | `flutter analyze`, `flutter test`, jalankan app & uji daftar/login serta pesan koneksi gagal. | SELESAI |

## Slice 4: Tambah, Ubah, Hapus Kos Milik Sendiri
| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T09 | Tambah upload foto ke bucket `kos-photos`, insert, update, dan delete kos di `KosRepository` & `KosProvider`. | `US05`, `US06`, `US07` (`US05-AC1`, `US05-AC2`, `US06-AC1`, `US06-AC3`, `US07-AC1`, `US07-AC2`) | `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `test/kos_crud_test.dart` | `flutter analyze`, `flutter test`, dan uji RLS menolak ubah/hapus kos milik pemilik lain. | SELESAI |
| T10 | Buat `OwnerDashboardScreen` (daftar kos milik sendiri, status kosong, & konfirmasi hapus) dan hubungkan dari `LoginScreen`. | `US06` (`US06-AC1`, `US06-AC2`, `US06-AC3`) | `lib/screens/owner_dashboard_screen.dart`, `lib/screens/login_screen.dart`, `test/owner_dashboard_test.dart` | `flutter analyze`, `flutter test`, login sebagai Pemilik di app & cek daftar milik/kosong/hapus. | SELESAI |
| T11 | Buat `KosFormScreen` tambah & ubah kos (kolom wajib, `image_picker` foto, link Google Maps, validasi & error koneksi). | `US05`, `US06` (`US05-AC1`, `US05-AC2`, `US06-AC1`) | `pubspec.yaml`, `lib/screens/kos_form_screen.dart`, `lib/screens/owner_dashboard_screen.dart`, `test/kos_form_test.dart` | `flutter analyze`, `flutter test`, jalankan app & uji tambah/ubah kos beserta upload foto. | SELESAI |
| T12 | Buat `AdminDashboardScreen` untuk moderasi hapus kos bermasalah dan hubungkan navigasi untuk peran `admin`. | `US07` (`US07-AC1`, `US07-AC2`) | `lib/screens/admin_dashboard_screen.dart`, `lib/screens/login_screen.dart`, `test/admin_dashboard_test.dart` | `flutter analyze`, `flutter test`, login sebagai Admin di app & uji hapus kos serta penolakan non-admin. | SELESAI |

## Slice 5 (Bonus): Ketersediaan Kamar
| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T13 | Tambah aksi cepat ubah `available_rooms` (termasuk ke `0` untuk status `Penuh`) di `OwnerDashboardScreen` & sinkronkan ke `HomeScreen`/`KosDetailScreen`. | `US06`, `US03`, `US01` (`US06-AC1`, `US03-AC2`, `US01-AC1`) | `lib/providers/kos_provider.dart`, `lib/screens/owner_dashboard_screen.dart`, `test/room_availability_test.dart` | `flutter analyze`, `flutter test`, ubah kamar ke `0` di app & verifikasi label `Penuh` di daftar/detail. | SELESAI |
