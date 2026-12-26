# THRIFTLY

![Dashboard THRIFTLY](dashboard.jpeg)

THRIFTLY adalah aplikasi mobile *e-commerce* berbasis Flutter untuk jual beli pakaian *preloved* yang telah dikurasi secara manual. Aplikasi ini dirancang untuk memberikan rasa aman dan transparan saat *thrifting* online melalui standar penilaian kondisi barang, pembayaran QRIS, dan jaminan retur 48 jam.

## Daftar Isi

- [Fitur dan Peran Pengguna](#fitur-dan-peran-pengguna)
- [Teknologi](#teknologi)
- [Arsitektur](#arsitektur)
- [Skema Database dan RPC](#skema-database-dan-rpc)
- [Akun Demo](#akun-demo)
- [Cara Menjalankan](#cara-menjalankan)
- [Anggota Kelompok](#anggota-kelompok)
- [Lampiran Tugas](#lampiran-tugas).

## Fitur dan Peran Pengguna

| Peran | Fitur |
|---|---|
| **Pembeli** | Melihat katalog produk preloved, melihat detail produk (kondisi, ukuran, harga, penjual), checkout dengan pembayaran QRIS, mengunggah bukti pembayaran, memantau status pesanan, mengonfirmasi barang diterima |
| **Penjual** | Menjual barang preloved (nama, brand, kota, harga, ukuran, kondisi, kategori, deskripsi), mengunggah hingga 5 foto produk, melihat pesanan masuk, mengirim barang, melihat saldo penjualan |
| **Admin** | Kurasi produk (publish/tolak produk yang diajukan penjual), verifikasi pembayaran (konfirmasi/tolak bukti pembayaran), mengelola kategori, mengatur banner/hero image |

## Teknologi

- **Flutter (Dart)** — aplikasi Android
- **Supabase** — backend cloud: PostgreSQL (database), Auth (login/registrasi), Storage (foto produk dan bukti pembayaran)
- **Paket Flutter:**
  - `supabase_flutter` — koneksi database, auth, storage, dan RPC
  - `flutter_dotenv` — membaca konfigurasi dari file `.env`
  - `qr_flutter` — menampilkan kode QRIS untuk pembayaran
  - `image_picker` — memilih foto dari galeri

## Arsitektur

Aplikasi Flutter terhubung langsung ke **Supabase cloud**, tanpa server lokal (tidak memerlukan Laragon maupun IP LAN).

```
Aplikasi Android (Flutter)
        │  supabase_flutter (HTTPS)
        ▼
Supabase Cloud
 ├── PostgreSQL (tabel + RLS + RPC)
 ├── Auth (email + password)
 └── Storage (bucket products, proofs, categories, banners)
```

Struktur kode di folder `lib/`:

| File | Isi |
|---|---|
| `main.dart` | Inisialisasi aplikasi: memuat `.env`, inisialisasi Supabase, dan memulai state aplikasi |
| `api.dart` | Lapisan API — semua akses ke Supabase (query, insert, update, storage, RPC) |
| `data.dart` | Model data (`User`, `Product`, `Order`, dll.) dan state aplikasi (`Store`) |
| `screens.dart` | Halaman-halaman utama aplikasi (beranda, katalog, detail, checkout, profil, dll.) |
| `login.dart` | Halaman login dan registrasi |
| `seller.dart` | Fitur penjual dan admin (jual barang, pesanan, kurasi, verifikasi pembayaran) |
| `pick.dart` | Utilitas memilih foto dari galeri |

## Skema Database dan RPC

Database Supabase berisi tabel:

- `profiles` — data pengguna (role, kota, saldo), terhubung 1-1 dengan `auth.users`
- `categories` — kategori produk (Kaos, Kemeja, Jaket, Celana, Hoodie, Lainnya)
- `settings` — pengaturan aplikasi (hero image/banner)
- `products` — produk preloved yang dijual
- `product_images` — foto produk
- `orders` — pesanan
- `payments` — pembayaran
- `wishlists` — wishlist pengguna

Keamanan data memakai **Row Level Security (RLS)** yang aktif di semua tabel, dengan helper `public.is_admin()`.

Operasi penting dijalankan lewat fungsi **RPC** (security definer):

| RPC | Fungsi |
|---|---|
| `rpc_checkout(p_product_id, p_method)` | Membuat pesanan + pembayaran, mengunci produk (`reserved`), total = harga + biaya layanan Rp8.000 |
| `rpc_payment_proof(p_order_id, p_path)` | Mengunggah bukti pembayaran |
| `rpc_ship(p_order_id)` | Penjual mengirim barang |
| `rpc_received(p_order_id)` | Pembeli mengonfirmasi barang diterima, saldo penjual bertambah |
| `rpc_admin_confirm_payment` / `rpc_admin_reject_payment` | Admin memverifikasi atau menolak pembayaran |
| `rpc_admin_publish_product` | Admin mempublikasikan produk hasil kurasi |

Detail lengkap skema, RLS, RPC, dan alur pengujian ada di **[SUPABASE.md](SUPABASE.md)**.

## Akun Demo

| Peran | Email | Password |
|---|---|---|
| Admin | `admin@thriftly.test` | `password123` |
| Penjual | `dimas@thriftly.test` | `password123` |
| Pembeli | `pembeli@thriftly.test` | `password123` |

Admin tidak dapat dibuat dari aplikasi — perlu diubah lewat SQL (`profiles.role = 'admin'`).

## Cara Menjalankan

1. Salin `.env.example` menjadi `.env`, lalu isi URL dan publishable key Supabase:
   ```
   SUPABASE_URL=https://<project-ref>.supabase.co
   SUPABASE_ANON_KEY=<publishable key dari dashboard Supabase>
   ```
2. Jalankan di folder project:
   ```bash
   flutter pub get
   flutter run
   ```
3. Build APK release:
   ```bash
   flutter build apk --release
   # hasil: build/app/outputs/flutter-apk/app-release.apk
   ```

APK release dapat di-install langsung di HP Android dan terhubung ke Supabase selama ada koneksi internet — tidak perlu menyalakan server lokal.

## Anggota Kelompok

| Nama (GitHub) | Peran |
|---|---|
| [@reza-ade-firmansyah](https://github.com/reza-ade-firmansyah) | — |
| [@iqbalhidayat264-afk](https://github.com/iqbalhidayat264-afk) | — |
| [@Devinda-27](https://github.com/Devinda-27) | — |
| [@qiiuzu](https://github.com/qiiuzu) | — |

## Lampiran Tugas
1. Link Prototype Figma https://www.figma.com/design/uP27GYkoBpgfzhKyyjMkFX/DesignWeb--Trifthing?node-id=1-1315&t=TNQWXLNktD1iyHQW-1
