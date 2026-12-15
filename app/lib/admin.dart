import 'package:flutter/material.dart';
import 'data.dart';
import 'api.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'THRIFTLY ADMIN',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () => Store.i.logout(),
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Dashboard Admin',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: kGreen,
            ),
          ),
          const SizedBox(height: 6),
          const Text('Selamat datang di panel pengelolaan THRIFTLY.'),
          const SizedBox(height: 24),
          _menu(
            context,
            Icons.inventory_2_outlined,
            'Persetujuan Produk',
            'Periksa produk yang diajukan penjual',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AdminProductsScreen(),
              ),
            ),
          ),
          _menu(
            context,
            Icons.fact_check_outlined,
            'Pemeriksaan Ulang',
            'Periksa kembali produk yang sudah diperbaiki penjual',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AdminRevisedProductsScreen(),
              ),
            ),
          ),
          _menu(
            context,
            Icons.history,
            'Riwayat Pemeriksaan',
            'Lihat hasil pemeriksaan produk',
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AdminInspectionHistoryScreen(),
                ),
              );
            },
          ),
          _menu(
            context,
            Icons.payments_outlined,
            'Konfirmasi Pembayaran',
            'Periksa pembayaran dari pembeli',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AdminPaymentsScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menu(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: kMint,
          child: Icon(icon, color: kGreen),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

// Halaman daftar produk menunggu persetujuan

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  late Future<dynamic> products;

  @override
  void initState() {
    super.initState();
    products = Api.get('/admin/products');
  }

  Future<void> refreshProducts() async {
    setState(() {
      products = Api.get('/admin/products');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Persetujuan Produk'),
      ),
      body: FutureBuilder<dynamic>(
        future: products,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal mengambil produk: ${snapshot.error}'),
            );
          }

          final items = snapshot.data as List<dynamic>? ?? [];

          if (items.isEmpty) {
            return const Center(
              child: Text('Belum ada produk yang menunggu pemeriksaan.'),
            );
          }

          return RefreshIndicator(
            onRefresh: refreshProducts,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final product = items[index] as Map<String, dynamic>;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(product['name']?.toString() ?? '-'),
                    subtitle: Text(
                      'Merek: ${product['brand'] ?? '-'}\n'
                      'Ukuran: ${product['size'] ?? '-'}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminProductInspectionScreen(
                            product: product,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class AdminRevisedProductsScreen extends StatefulWidget {
  const AdminRevisedProductsScreen({super.key});

  @override
  State<AdminRevisedProductsScreen> createState() =>
      _AdminRevisedProductsScreenState();
}

class _AdminRevisedProductsScreenState
    extends State<AdminRevisedProductsScreen> {
  late Future<dynamic> products;

  @override
  void initState() {
    super.initState();
    products = Api.get('/admin/revised-products');
  }

  Future<void> refreshProducts() async {
    setState(() {
      products = Api.get('/admin/revised-products');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pemeriksaan Ulang'),
      ),
      body: FutureBuilder<dynamic>(
        future: products,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Gagal mengambil produk: ${snapshot.error}',
              ),
            );
          }

          final items = snapshot.data as List<dynamic>? ?? [];

          if (items.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada produk yang dikirim ulang oleh penjual.',
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: refreshProducts,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final product = items[index] as Map<String, dynamic>;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(
                      product['name']?.toString() ?? '-',
                    ),
                    subtitle: Text(
                      'Merek: ${product['brand'] ?? '-'}\n'
                      'Ukuran: ${product['size'] ?? '-'}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminProductInspectionScreen(
                            product: product,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class AdminProductInspectionScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  const AdminProductInspectionScreen({
    super.key,
    required this.product,
  });

  @override
  State<AdminProductInspectionScreen> createState() =>
      _AdminProductInspectionScreenState();
}

class _AdminProductInspectionScreenState
    extends State<AdminProductInspectionScreen> {
  final Map<String, bool> qualityCheck = {
    'Foto sesuai dengan barang asli': false,
    'Tidak ada noda atau kotoran berlebihan': false,
    'Tidak ada kerusakan atau sobekan': false,
    'Jahitan dan bagian produk masih baik': false,
    'Ukuran sesuai dengan deskripsi': false,
    'Merek sesuai dengan deskripsi': false,
  };
  final TextEditingController notesController = TextEditingController();

  @override
  void dispose() {
    notesController.dispose();
    super.dispose();
  }

  bool isSaving = false;

  Future<void> submitInspection(String decision) async {
    setState(() {
      isSaving = true;
    });

    try {
      await Api.patch(
        '/admin/products/${widget.product['id']}/inspect',
        {
          'quality_check': qualityCheck,
          'quality_notes': notesController.text,
          'decision': decision,
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hasil pemeriksaan berhasil disimpan.'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan pemeriksaan: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final images = product['image_urls'] as List<dynamic>? ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pemeriksaan Produk'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            product['name']?.toString() ?? '-',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Foto Produk dari Penjual',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          if (images.isEmpty)
            const Text('Belum ada foto produk.')
          else
            SizedBox(
              height: 180,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: images.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      images[index].toString(),
                      width: 160,
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 160,
                          height: 180,
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.broken_image),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
          Text('Merek: ${product['brand'] ?? '-'}'),
          Text('Ukuran: ${product['size'] ?? '-'}'),
          Text('Kategori: ${product['category'] ?? '-'}'),
          Text('Harga: Rp${product['price'] ?? '-'}'),
          const SizedBox(height: 16),
          const Text(
            'Deskripsi Produk',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(product['description']?.toString() ?? '-'),
          const SizedBox(height: 24),
          const Text(
            'Checklist Pemeriksaan Kualitas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...qualityCheck.keys.map((item) {
            return CheckboxListTile(
              title: Text(item),
              value: qualityCheck[item],
              activeColor: kGreen,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (value) {
                setState(() {
                  qualityCheck[item] = value ?? false;
                });
              },
            );
          }),
          const SizedBox(height: 24),
          const Text(
            'Catatan Pemeriksaan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: notesController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Tuliskan hasil pemeriksaan produk...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isSaving ? null : () => submitInspection('approved'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kGreen,
                foregroundColor: Colors.white,
              ),
              child: const Text('Setujui Produk'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: isSaving ? null : () => submitInspection('revision'),
              child: const Text('Minta Revisi'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isSaving ? null : () => submitInspection('rejected'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Tolak Produk'),
            ),
          ),
          if (isSaving)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}

class AdminInspectionHistoryScreen extends StatefulWidget {
  const AdminInspectionHistoryScreen({super.key});

  @override
  State<AdminInspectionHistoryScreen> createState() =>
      _AdminInspectionHistoryScreenState();
}

class _AdminInspectionHistoryScreenState
    extends State<AdminInspectionHistoryScreen> {
  late Future<dynamic> history;

  @override
  void initState() {
    super.initState();
    history = Api.get('/admin/inspection-history');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Pemeriksaan'),
      ),
      body: FutureBuilder<dynamic>(
        future: history,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal mengambil riwayat: ${snapshot.error}'),
            );
          }

          final items = snapshot.data as List<dynamic>? ?? [];

          if (items.isEmpty) {
            return const Center(
              child: Text('Belum ada riwayat pemeriksaan.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final product = items[index] as Map<String, dynamic>;

              final status = product['quality_status'] ?? '-';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(product['name']?.toString() ?? '-'),
                  subtitle: Text(
                    'Merek: ${product['brand'] ?? '-'}\n'
                    'Status: ${product['quality_status'] ?? '-'}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AdminInspectionDetailScreen(
                          product: product,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// Halaman daftar pembayaran menunggu konfirmasi

class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});

  @override
  State<AdminPaymentsScreen> createState() => _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends State<AdminPaymentsScreen> {
  List<dynamic> payments = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadPayments();
  }

  Future<void> loadPayments() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result = await Api.get('/admin/payments');
      if (!mounted) return;

      setState(() {
        payments = result as List;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> processPayment(
    dynamic payment,
    String action,
  ) async {
    final id = payment['id'];

    try {
      await Api.patch('/admin/payments/$id/$action');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'confirm'
                ? 'Pembayaran berhasil dikonfirmasi.'
                : 'Pembayaran berhasil ditolak.',
          ),
        ),
      );

      await loadPayments();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses pembayaran: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konfirmasi Pembayaran'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(error!),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: loadPayments,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadPayments,
                  child: payments.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 150),
                            Center(
                              child: Text(
                                'Belum ada pembayaran yang menunggu konfirmasi.',
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: payments.length,
                          itemBuilder: (context, index) {
                            final payment = payments[index];
                            final order = payment['order'] ?? {};
                            final product = order['product'] ?? {};
                            final buyer = order['buyer'] ?? {};

                            final proofUrl = payment['proof_url']?.toString();

                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product['name']?.toString() ?? 'Produk',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Pembeli: ${buyer['name'] ?? '-'}',
                                    ),
                                    Text(
                                      'Metode: ${payment['method'] ?? '-'}',
                                    ),
                                    Text(
                                      'Total: Rp${order['total'] ?? order['total_price'] ?? '-'}',
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Bukti Pembayaran',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    if (proofUrl != null && proofUrl.isNotEmpty)
                                      GestureDetector(
                                        onTap: () {
                                          showDialog(
                                            context: context,
                                            builder: (_) => Dialog(
                                              child: InteractiveViewer(
                                                child: Image.network(
                                                  proofUrl,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                        child: Image.network(
                                          proofUrl,
                                          height: 200,
                                          width: double.infinity,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              const Text(
                                            'Foto bukti pembayaran gagal dimuat.',
                                          ),
                                        ),
                                      )
                                    else
                                      const Text(
                                        'Pembeli belum mengunggah bukti pembayaran.',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: proofUrl == null ||
                                                    proofUrl.isEmpty
                                                ? null
                                                : () => processPayment(
                                                      payment,
                                                      'confirm',
                                                    ),
                                            child: const Text('Konfirmasi'),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: proofUrl == null ||
                                                    proofUrl.isEmpty
                                                ? null
                                                : () => processPayment(
                                                      payment,
                                                      'reject',
                                                    ),
                                            child: const Text('Tolak'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}

class AdminInspectionDetailScreen extends StatelessWidget {
  final Map<String, dynamic> product;

  const AdminInspectionDetailScreen({
    super.key,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
    final checks = product['quality_check'] as Map<String, dynamic>? ?? {};

    final status = product['quality_status']?.toString() ?? '-';

    String statusText = status;

    if (status == 'approved') {
      statusText = 'Disetujui';
    } else if (status == 'revision') {
      statusText = 'Memerlukan Revisi';
    } else if (status == 'rejected') {
      statusText = 'Ditolak';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pemeriksaan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            product['name']?.toString() ?? '-',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text('Merek: ${product['brand'] ?? '-'}'),
          Text('Ukuran: ${product['size'] ?? '-'}'),
          Text('Harga: Rp${product['price'] ?? '-'}'),
          const SizedBox(height: 24),
          const Text(
            'Hasil Pemeriksaan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text('Keputusan: $statusText'),
          const SizedBox(height: 16),
          const Text(
            'Checklist Kualitas',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ...checks.entries.map((entry) {
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                entry.value == true ? Icons.check_circle : Icons.cancel,
                color: entry.value == true ? Colors.green : Colors.red,
              ),
              title: Text(entry.key),
            );
          }),
          const SizedBox(height: 16),
          const Text(
            'Catatan Admin',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(
            product['quality_notes']?.toString().isNotEmpty == true
                ? product['quality_notes'].toString()
                : 'Tidak ada catatan.',
          ),
        ],
      ),
    );
  }
}
