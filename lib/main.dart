import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data.dart';
import 'screens.dart';
import 'seller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');
  final url = dotenv.env['SUPABASE_URL'] ?? '';
  final key = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
  if (url.isEmpty || url.contains('YOUR_PROJECT_REF') || key.isEmpty || key.contains('YOUR_SUPABASE')) {
    throw StateError('Isi SUPABASE_URL dan SUPABASE_ANON_KEY di file .env');
  }

  await Supabase.initialize(url: url, publishableKey: key);
  await Store.i.init(); // pulihkan sesi login yang tersimpan (kalau ada)
  runApp(const ThriftlyApp());
}

class ThriftlyApp extends StatelessWidget {
  const ThriftlyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'THRIFTLY',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: kGreen).copyWith(primary: kGreen),
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(backgroundColor: Colors.white, surfaceTintColor: Colors.white),
      navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: kMint),
    ),
    home: const Shell(), // langsung masuk ke aplikasi, login hanya saat dibutuhkan
    // Di layar lebar (browser/laptop) tampilan dibatasi selebar HP supaya rapi.
    builder: (context, child) => Container(
      color: const Color(0xFFEFEFEC),
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 24)],
          ),
          child: ClipRect(child: child),
        ),
      ),
    ),
  );
}

/// Kerangka utama: 5 tab di bawah (Beranda, Katalog, Keranjang, Profil, Toko).
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  // Halaman baru dibuat saat tab pertama kali dibuka (lebih hemat memori dan data).
  final visited = <int>{0};

  static const pages = [BerandaScreen(), KatalogScreen(), KeranjangScreen(), ProfilScreen(), TokoScreen()];

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: tab,
    builder: (_, i, __) {
      visited.add(i);
      return Scaffold(
        body: IndexedStack(
          index: i,
          children: [for (var k = 0; k < pages.length; k++) visited.contains(k) ? pages[k] : const SizedBox.shrink()],
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: Store.i,
          builder: (_, __) => NavigationBar(
            selectedIndex: i,
            onDestinationSelected: (v) => tab.value = v,
            destinations: [
              const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
              const NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'Katalog'),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: Store.i.cart.isNotEmpty,
                  label: Text('${Store.i.cart.length}'),
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
                label: 'Keranjang',
              ),
              const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
              const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Toko'),
            ],
          ),
        ),
      );
    },
  );
}
