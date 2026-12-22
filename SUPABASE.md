# THRIFTLY — Backend Supabase (cloud)

Aplikasi Flutter di folder ini sekarang memakai **Supabase** (PostgreSQL + Auth + Storage) sebagai backend.
Tidak perlu Laragon / server lokal / ganti-ganti IP lagi. APK cukup di-install dan terhubung ke internet.

## Project Supabase

| Item | Nilai |
|---|---|
| Project | `thriftly-market` (region `ap-southeast-1`) |
| Ref | `gzzggkczgflhjxisoeup` |
| URL | `https://gzzggkczgflhjxisoeup.supabase.co` |
| Key di app | publishable key (`sb_publishable_...`) di `.env` — aman untuk klien |

`.env` sudah berisi URL + publishable key. File ini di-gitignore, tapi masuk sebagai asset Flutter (dibaca `flutter_dotenv`).
Jangan pernah menaruh `service_role` / `sb_secret_...` di aplikasi.

## Akun demo

| Peran | Email | Password |
|---|---|---|
| Admin | `admin@thriftly.test` | `password123` |
| Penjual | `dimas@thriftly.test` | `password123` |
| Pembeli | `pembeli@thriftly.test` | `password123` |

Semua akun bisa didaftarkan ulang dari layar Daftar di app (email harus unik). Admin dibuat lewat SQL
(`update public.profiles set role='admin' ...`), bukan dari aplikasi.

## Isi database

- `profiles` (1-1 dengan `auth.users`, kolom `role`, `city`, `balance`) — trigger `handle_new_user` mengisi otomatis saat signup.
- `categories` (6 awal: Kaos, Kemeja, Jaket, Celana, Hoodie, Lainnya) + `settings` (`hero_image`).
- `products`, `product_images`, `orders`, `payments`, `wishlists`.
- 9 produk contoh (id 1–9, status `published`, penjual Dimas Anggara).
- RLS aktif di semua tabel; helper `public.is_admin()`.
- RPC (security definer, dipanggil lewat `supabase.rpc`):
  - `rpc_checkout(p_product_id, p_method)` — kunci produk (`reserved`), buat order + payment, total = harga + 8.000.
  - `rpc_payment_proof(p_order_id, p_path)` — pembeli unggah bukti bayar.
  - `rpc_ship(p_order_id)` — penjual kirim barang (status harus `diproses`).
  - `rpc_received(p_order_id)` — pembeli terima barang; saldo penjual bertambah sebesar harga produk.
  - `rpc_admin_confirm_payment` / `rpc_admin_reject_payment` — admin verifikasi pembayaran (status order + produk ikut berubah).
  - `rpc_admin_publish_product` — admin kurasi produk.
- Storage publik (read): bucket `products`, `proofs`, `categories`, `banners`. Upload hanya ke folder `<user_id>/...` milik sendiri.

## Alur yang sudah diuji (REST + RPC)

1. Signup/login (`/auth/v1/signup`, `/auth/v1/token?grant_type=password`) → 200.
2. Produk published bisa dibaca tanpa login (9 produk).
3. Alur beli: `rpc_checkout` → admin `rpc_admin_confirm_payment` → penjual `rpc_ship` → pembeli `rpc_received`, saldo penjual +185000. ✔
4. Negatif: penjual `rpc_ship` sebelum dikonfirmasi → ditolak (`Pesanan belum bisa dikirim`).
5. Negatif: pembeli coba publish produk → ditolak (`Hanya admin`).
6. Negatif RLS: pembeli mengubah produk orang lain → hasil kosong (ditolak); anon tidak bisa baca orders.

## Build APK

```bash
cd C:/Users/reza1/AndroidStudioProjects/thirftly
flutter pub get
flutter build apk --release
# hasil: build/app/outputs/flutter-apk/app-release.apk
```

APK release sudah dibuild dan berisi `.env` (Supabase URL + publishable key) di assets.

## Catatan

- `auth.users` di Supabase memakai email + password; `mailer_autoconfirm=true` supaya signup langsung aktif tanpa verifikasi email.
- Preview foto produk lama (id 1–9) tetap memakai asset lokal `assets/images/produk-*.jpg`; produk baru memakai URL publik Storage.
- `wishlists` tabel sudah ada; wishlist di aplikasi masih disimpan lokal di memori seperti sebelumnya.
- Kode lama Laravel (`D:\laragon\www\thriftly-api`) tidak dipakai lagi oleh aplikasi ini.
