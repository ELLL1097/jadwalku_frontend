# JadwalKu

Aplikasi Flutter untuk mengelola jadwal sekolah/kuliah, pengingat kelas, kalender,
dan asisten AI JadwalKu.

## Menjalankan aplikasi

1. Pastikan backend Laravel di `C:\laragon\www\jadwalku-backend` berjalan dan
   alamat `ApiService.baseUrl` di `lib/services/api_service.dart` sesuai dengan
   perangkat yang digunakan.
2. Jalankan Flutter untuk web (Chrome):

   ```powershell
   flutter run -d chrome
   ```

   Untuk build production web:

   ```powershell
   flutter build web --dart-define=API_BASE_URL=https://api-jadwalku.inusia.tech/api
   ```

> Catatan: Fitur Login & Daftar dengan Google (Google OAuth / Google Sign-In)
> dinonaktifkan sementara. Autentikasi saat ini menggunakan Email & Password
> (termasuk Lupa Password OTP dan sesi persisten Laravel Sanctum).

## Pemeriksaan

```powershell
flutter analyze
flutter test
```
