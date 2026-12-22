import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Kesalahan dari Supabase yang siap ditampilkan ke pengguna.
class ApiException implements Exception {
  final String message;
  final bool offline;
  ApiException(this.message, {this.offline = false});
  @override
  String toString() => message;
}

/// File yang akan diunggah (foto produk, bukti bayar, foto kategori, banner).
class Upload {
  final String field, name;
  final Uint8List bytes;
  Upload(this.field, this.name, this.bytes);
}

/// Semua akses data Thriftly lewat Supabase (cloud), jadi APK tidak butuh
/// server lokal/Laragon maupun ganti-ganti alamat IP lagi.
class Api {
  static SupabaseClient get db => Supabase.instance.client;

  static String? get userId => db.auth.currentUser?.id;

  static Never _fail(Object e) {
    throw ApiException(_message(e));
  }

  static String _message(Object e) {
    if (e is PostgrestException) {
      final m = e.message;
      if (m.contains('duplicate key') || m.contains('unique')) return 'Email sudah terdaftar';
      return m.replaceFirst('P0001: ', '');
    }
    if (e is AuthException) return e.message;
    if (e is StorageException) return e.message;
    return 'Tidak bisa terhubung ke server.\nDetail: $e';
  }

  /// Menjalankan fungsi async dan mengubah error menjadi ApiException.
  static Future<T> guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (e) {
      _fail(e);
    }
  }

  // ------------------------- Auth (Supabase Auth) -------------------------

  static Future<Map<String, dynamic>> login(String email, String password) =>
      guard(() async {
        final res = await db.auth.signInWithPassword(email: email, password: password);
        final uid = res.user?.id;
        if (uid == null) throw 'Email atau password salah';
        final profile = await db.from('profiles').select().eq('id', uid).maybeSingle();
        return {
          'token': res.session?.accessToken,
          'user': profile ?? {'id': uid, 'name': email, 'email': email, 'role': 'user', 'balance': 0},
        };
      });

  static Future<Map<String, dynamic>> register(String name, String email, String password, String city) =>
      guard(() async {
        final res = await db.auth.signUp(
          email: email,
          password: password,
          data: {'name': name, if (city.isNotEmpty) 'city': city},
        );
        final uid = res.user?.id;
        if (uid == null) throw 'Pendaftaran gagal';
        final profile = await db.from('profiles').select().eq('id', uid).maybeSingle();
        return {
          'token': res.session?.accessToken,
          'user': profile ?? {'id': uid, 'name': name, 'email': email, 'role': 'user', 'city': city, 'balance': 0},
        };
      });

  static Future<Map<String, dynamic>?> me() => guard(() async {
        final uid = userId;
        if (uid == null) return null;
        return await db.from('profiles').select().eq('id', uid).maybeSingle();
      });

  static Future<void> logout() async {
    try {
      await db.auth.signOut();
    } catch (_) {}
  }

  /// Membuat URL publik file di Storage dari path relatif (products/xxx.jpg).
  static String publicUrl(String bucket, String? path) {
    if (path == null || path.isEmpty) return '';
    return db.storage.from(bucket).getPublicUrl(path);
  }

  /// Mengunggah beberapa file ke folder `uid/` pada bucket, mengembalikan path tersimpan.
  static Future<List<String>> uploadFiles(String bucket, List<Upload> files) => guard(() async {
        final uid = userId;
        if (uid == null) throw 'Harus login dulu';
        final paths = <String>[];
        for (final f in files) {
          final safe = f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
          final path = '$uid/${DateTime.now().microsecondsSinceEpoch}_$safe';
          await db.storage.from(bucket).uploadBinary(
                path,
                f.bytes,
                fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
              );
          paths.add(path);
        }
        return paths;
      });

  // ------------------------- Katalog & meta -------------------------

  static Future<List<Map<String, dynamic>>> products() => guard(() async {
        final rows = await db
            .from('products')
            .select('*, product_images(path), seller:seller_id(name)')
            .eq('status', 'published')
            .order('created_at', ascending: false);
        return (rows as List).map((r) => _withProductUrls(r as Map<String, dynamic>)).toList();
      });

  static Future<List<Map<String, dynamic>>> categories() => guard(() async {
        final rows = await db.from('categories').select().order('sort_order').order('id');
        return (rows as List).map((r) {
          final m = Map<String, dynamic>.from(r as Map);
          m['image_url'] = (m['image_path'] == null || '${m['image_path']}'.isEmpty)
              ? null
              : publicUrl('categories', m['image_path'] as String);
          return m;
        }).toList();
      });

  static Future<String?> heroUrl() => guard(() async {
        final row = await db.from('settings').select('value').eq('name', 'hero_image').maybeSingle();
        final v = row?['value'] as String?;
        return (v == null || v.isEmpty) ? null : publicUrl('banners', v);
      });

  /// Melengkapi baris produk dengan image_urls siap pakai (URL publik Storage).
  static Map<String, dynamic> _withProductUrls(Map<String, dynamic> row) {
    final imgs = (row['product_images'] as List?) ?? const [];
    final urls = [for (final i in imgs) publicUrl('products', (i as Map)['path'] as String?)];
    final seller = row['seller'];
    final out = Map<String, dynamic>.from(row)..remove('product_images');
    out['image_urls'] = urls;
    if (seller is Map) out['seller'] = {'name': seller['name']};
    return out;
  }

  // ------------------------- Pesanan (RPC) -------------------------

  static Future<List<Map<String, dynamic>>> orders() => guard(() async {
        final uid = userId;
        if (uid == null) return [];
        final rows = await db
            .from('orders')
            .select('*, product:product_id(id, name, brand, city, price, old_price, size, cond, category, product_images(path)), payment:payments(id, method, status, proof_path), seller:seller_id(name)')
            .eq('buyer_id', uid)
            .order('created_at', ascending: false);
        return (rows as List).map((r) {
          final m = Map<String, dynamic>.from(r as Map);
          m['product'] = _withProductUrls(Map<String, dynamic>.from(m['product'] as Map));
          final pay = m['payment'];
          if (pay is Map) {
            final p = Map<String, dynamic>.from(pay);
            p['proof_url'] = (p['proof_path'] == null || '${p['proof_path']}'.isEmpty)
                ? null
                : publicUrl('proofs', p['proof_path'] as String);
            m['payment'] = p;
          }
          return m;
        }).toList();
      });

  /// Satu pesanan = satu produk (RPC atomik, ongkir+layanan Rp 8.000).
  static Future<Map<String, dynamic>> checkout(int productId, String method) => guard(() async {
        final r = await db.rpc('rpc_checkout', params: {'p_product_id': productId, 'p_method': method});
        return Map<String, dynamic>.from(r as Map);
      });

  static Future<void> uploadProof(int orderId, Upload proof) => guard(() async {
        final uid = userId;
        if (uid == null) throw 'Harus login dulu';
        final safe = proof.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
        final path = '$uid/${DateTime.now().microsecondsSinceEpoch}_$safe';
        await db.storage.from('proofs').uploadBinary(path, proof.bytes);
        await db.rpc('rpc_payment_proof', params: {'p_order_id': orderId, 'p_path': path});
      });

  static Future<void> received(int orderId) =>
      guard(() => db.rpc('rpc_received', params: {'p_order_id': orderId}));

  // ------------------------- Penjual -------------------------

  static Future<List<Map<String, dynamic>>> myProducts() => guard(() async {
        final uid = userId;
        if (uid == null) return [];
        final rows = await db
            .from('products')
            .select('*, product_images(path)')
            .eq('seller_id', uid)
            .order('created_at', ascending: false);
        return (rows as List).map((r) => _withProductUrls(r as Map<String, dynamic>)).toList();
      });

  static Future<void> sell(Map<String, String> fields, List<Upload> photos) => guard(() async {
        final uid = userId;
        if (uid == null) throw 'Harus login dulu';
        final price = int.tryParse(fields['price'] ?? '') ?? 0;
        final row = await db.from('products').insert({
          'seller_id': uid,
          'name': fields['name'],
          'brand': fields['brand'],
          'city': fields['city'],
          'price': price,
          'old_price': int.tryParse(fields['old_price'] ?? '') ?? price * 3,
          'size': fields['size'],
          'cond': double.tryParse(fields['cond'] ?? '') ?? 9,
          'category': fields['category'],
          'description': fields['description'],
          'status': 'pending',
        }).select('id').single();
        if (photos.isNotEmpty) {
          final paths = await uploadFiles('products', photos);
          await db.from('product_images').insert([
            for (final p in paths) {'product_id': row['id'], 'path': p},
          ]);
        }
      });

  static Future<List<Map<String, dynamic>>> sales() => guard(() async {
        final uid = userId;
        if (uid == null) return [];
        final rows = await db
            .from('orders')
            .select('*, product:product_id(id, name, brand, city, price, old_price, size, cond, category, product_images(path)), buyer:buyer_id(name)')
            .eq('seller_id', uid)
            .order('created_at', ascending: false);
        return (rows as List).map((r) {
          final m = Map<String, dynamic>.from(r as Map);
          m['product'] = _withProductUrls(Map<String, dynamic>.from(m['product'] as Map));
          return m;
        }).toList();
      });

  static Future<void> ship(int orderId) =>
      guard(() => db.rpc('rpc_ship', params: {'p_order_id': orderId}));

  // ------------------------- Admin -------------------------

  static Future<List<Map<String, dynamic>>> adminProducts() => guard(() async {
        final rows = await db
            .from('products')
            .select('*, product_images(path), seller:seller_id(name)')
            .eq('status', 'pending')
            .order('created_at', ascending: false);
        return (rows as List).map((r) => _withProductUrls(r as Map<String, dynamic>)).toList();
      });

  static Future<void> publishProduct(int productId) =>
      guard(() => db.rpc('rpc_admin_publish_product', params: {'p_product_id': productId}));

  static Future<List<Map<String, dynamic>>> adminPayments() => guard(() async {
        final rows = await db
            .from('payments')
            .select('*, order:order_id(id, total, product:product_id(name), buyer:buyer_id(name))')
            .eq('status', 'pending')
            .order('created_at', ascending: false);
        return (rows as List).map((r) {
          final m = Map<String, dynamic>.from(r as Map);
          m['proof_url'] = (m['proof_path'] == null || '${m['proof_path']}'.isEmpty)
              ? null
              : publicUrl('proofs', m['proof_path'] as String);
          final o = m['order'];
          if (o is Map) {
            final om = Map<String, dynamic>.from(o);
            om['buyer'] = om['buyer'] ?? {'name': '-'};
            final prod = om['product'];
            om['product'] = prod is Map ? Map<String, dynamic>.from(prod) : {'name': '-'};
            m['order'] = om;
          }
          return m;
        }).toList();
      });

  static Future<void> confirmPayment(int paymentId) =>
      guard(() => db.rpc('rpc_admin_confirm_payment', params: {'p_payment_id': paymentId}));

  static Future<void> rejectPayment(int paymentId) =>
      guard(() => db.rpc('rpc_admin_reject_payment', params: {'p_payment_id': paymentId}));

  static Future<void> addCategory(String name, List<Upload> files) => guard(() async {
        final row = await db.from('categories').insert({'name': name}).select('id').single();
        if (files.isNotEmpty) {
          final paths = await uploadFiles('categories', files);
          await db.from('categories').update({'image_path': paths.first}).eq('id', row['id']);
        }
      });

  static Future<void> updateCategory(int id, String name, List<Upload> files) => guard(() async {
        final old = await db.from('categories').select('name, image_path').eq('id', id).maybeSingle();
        final oldName = old?['name'] as String?;
        if (oldName != null && oldName != name) {
          await db.from('products').update({'category': name}).eq('category', oldName);
        }
        await db.from('categories').update({'name': name}).eq('id', id);
        if (files.isNotEmpty) {
          final paths = await uploadFiles('categories', files);
          await db.from('categories').update({'image_path': paths.first}).eq('id', id);
        }
      });

  static Future<void> deleteCategory(int id) => guard(() async {
        await db.from('categories').delete().eq('id', id);
      });

  static Future<void> changeHero(List<Upload> files) => guard(() async {
        if (files.isEmpty) throw 'Pilih foto dulu';
        final paths = await uploadFiles('banners', files);
        await db.from('settings').upsert({'name': 'hero_image', 'value': paths.first}, onConflict: 'name');
      });

  static Future<void> resetHero() => guard(() async {
        await db.from('settings').delete().eq('name', 'hero_image');
      });
}
