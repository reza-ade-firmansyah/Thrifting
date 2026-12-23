# THRIFTLY

THRIFTLY adalah aplikasi mobile *e-commerce* berbasis Flutter untuk jual beli pakaian *preloved* yang telah dikurasi secara manual. Aplikasi ini dirancang untuk memberikan rasa aman dan transparan saat *thrifting* online melalui standar penilaian kondisi barang, pembayaran QRIS, dan jaminan retur 48 jam.

## Fitur dan Peran Pengguna

Aplikasi memiliki tiga peran pengguna:

| Peran | Fitur |
|---|---|
| **Pembeli** | Melihat katalog produk preloved, melihat detail produk (kondisi, ukuran, harga, penjual), checkout dengan pembayaran QRIS, mengunggah bukti pembayaran, memantau status pesanan, mengonfirmasi barang diterima |
| **Penjual** | Menjual barang preloved (nama, brand, kota, harga, ukuran, kondisi, kategori, deskripsi), mengunggah hingga 5 foto produk, melihat pesanan masuk, mengirim barang (mengubah status pesanan menjadi dikirim), melihat saldo penjualan |
| **Admin** | Kurasi produk (publish/tolak produk yang diajukan penjual), verifikasi pembayaran (konfirmasi/tolak bukti pembayaran), mengelola kategori, mengatur banner/hero image |

## Teknologi

- **Flutter (Dart)** — aplikasi Android
- **Supabase** — backend cloud: PostgreSQL (database), Auth (login/registrasi), Storage (foto produk & bukti pembayaran)
- **Paket Flutter:**
  - `supabase_flutter` — koneksi database, auth, storage, dan RPC
  - `flutter_dotenv` — membaca konfigurasi dari file `.env`
  - `qr_flutter` — menampilkan kode QRIS untuk pembayaran
  - `image_picker` — memilih foto dari galeri
