# JadwalKu

Aplikasi Flutter untuk mengelola jadwal sekolah/kuliah, pengingat kelas, kalender,
dan asisten AI JadwalKu.

## Menjalankan aplikasi

1. Pastikan backend Laravel di `C:\laragon\www\jadwalku-backend` berjalan dan
   alamat `ApiService.baseUrl` di `lib/services/api_service.dart` sesuai dengan
   perangkat yang digunakan.
2. Buat OAuth client ID tipe **Web application** di Google Cloud Console.
   Tambahkan origin aplikasi web (misalnya `http://localhost:5000`) ke
   **Authorized JavaScript origins**.
3. Isi meta tag `google-signin-client_id` di `web/index.html` dengan client ID
   web tersebut. Set nilai yang sama di backend `.env`:
   `GOOGLE_WEB_CLIENT_ID=...`.
4. Jalankan Flutter dengan client ID yang sama:

   ```powershell
   flutter run -d chrome --dart-define=GOOGLE_WEB_CLIENT_ID=...apps.googleusercontent.com
   ```

   Untuk Android, daftarkan OAuth client bertipe Android dengan application ID
   dan SHA-1 signing certificate aplikasi, lalu tetap berikan client ID web
   melalui `--dart-define=GOOGLE_WEB_CLIENT_ID=...`. Untuk iOS, berikan juga
   client ID iOS melalui `--dart-define=GOOGLE_IOS_CLIENT_ID=...` dan
   konfigurasikan URL scheme callback sesuai client ID tersebut.

Google Sign-In membuat akun JadwalKu secara otomatis untuk email Google
terverifikasi yang belum terdaftar. Profil awalnya memakai Mahasiswa / Semester 1
dan bisa diubah dari menu Profil. Akun dengan email yang sudah ada akan masuk ke
akun tersebut.

## Pemeriksaan

```powershell
flutter analyze
flutter test
```
