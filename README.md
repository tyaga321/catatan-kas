# Catatan Kas

Aplikasi Android (Flutter) untuk mencatat pemasukan dan pengeluaran.

## Fitur
- Catat pemasukan/pengeluaran: jumlah (format ribuan otomatis), kategori, tanggal, catatan
- Ringkasan per bulan: saldo, total pemasukan, total pengeluaran; geser bulan dengan panah
- Daftar dikelompokkan per hari, filter Semua/Pengeluaran/Pemasukan
- Ketuk untuk edit, geser ke kiri untuk hapus (bisa diurungkan)
- Kelola kategori sendiri (nama, ikon, warna); kategori yang masih dipakai tidak bisa dihapus
- Export CSV (bulan ini / semua) lalu bagikan ke Drive, WhatsApp, dll.
- Backup ke file .json dan pulihkan kembali (misalnya saat ganti HP)
- Data disimpan offline di HP (SQLite), mendukung tema gelap

## Cara menjalankan
Butuh Flutter 3.22 atau lebih baru dan Android SDK.

```bash
# 1. Buat kerangka project Android
flutter create --org com.lendi --platforms android catatan_kas

# 2. Salin isi zip ini ke folder catatan_kas (timpa pubspec.yaml, lib/, test/)

# 3. Ambil dependency dan jalankan di HP (USB debugging aktif)
cd catatan_kas
flutter pub get
flutter run

# 4. Build APK
flutter build apk --release
# hasil: build/app/outputs/flutter-apk/app-release.apk
```

Untuk mengganti nama aplikasi di launcher, ubah `android:label` di
`android/app/src/main/AndroidManifest.xml` menjadi `Catatan Kas`.

## Struktur
```
lib/
  main.dart                      tema, locale Indonesia
  data/models.dart               model Kategori & Transaksi, daftar ikon & warna
  data/database.dart             SQLite: CRUD, kategori awal, backup/restore
  utils/format.dart              format Rupiah, tanggal, input ribuan
  screens/home_screen.dart       ringkasan bulanan + daftar transaksi
  screens/form_transaksi_screen.dart
  screens/kategori_screen.dart
  screens/backup_screen.dart     export CSV, backup & restore JSON
```
