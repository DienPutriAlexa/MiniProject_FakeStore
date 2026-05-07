import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(const StoreApp());
}

// HTTP CLIENT — bypass SSL di desktop
http.Client _buildClient() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    final httpClient = HttpClient()
      ..badCertificateCallback = (_, __, ___) => true;
    return IOClient(httpClient);
  }
  return http.Client();
}

// ─────────────────────────────────────────────
// DATABASE HELPER
// ─────────────────────────────────────────────
class DbHelper {
  static Database? _db;

  static Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    return openDatabase(
      p.join(await getDatabasesPath(), 'store_fav.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE favorites('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'title TEXT, '
          'desc TEXT, '
          'thumbnail TEXT, '
          'price TEXT)'
        );
        await db.execute(
          'CREATE TABLE app_settings(key TEXT PRIMARY KEY, value TEXT)'
        );
      },
    );
  }

  static Future<void> insertFavorite(Map<String, dynamic> item) async {
    final db = await database;
    final existing = await db.query('favorites',
        where: 'title = ?', whereArgs: [item['title']]);
    if (existing.isEmpty) {
      await db.insert('favorites', {
        'title': item['title'] ?? '',
        'desc': item['desc'] ?? '',
        'thumbnail': item['thumbnail'] ?? '',
        'price': item['price'] ?? '',
      });
    }
  }

  static Future<List<Map<String, dynamic>>> getFavorites() async {
    final db = await database;
    final result = await db.query('favorites');
    return result.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<void> deleteFavorite(dynamic id) async {
    if (id == null) return;
    final db = await database;
    await db.delete('favorites', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> updateFavorite(int id, String title, String price, String desc, String thumbnail) async {
    final db = await database;
    await db.update('favorites', 
        {'title': title, 'price': price, 'desc': desc, 'thumbnail': thumbnail},
        where: 'id = ?', whereArgs: [id]);
  }

  static Future<bool> isFavorite(String title) async {
    final db = await database;
    final result =
        await db.query('favorites', where: 'title = ?', whereArgs: [title]);
    return result.isNotEmpty;
  }

  static Future<void> deleteByTitle(String title) async {
    final db = await database;
    await db.delete('favorites', where: 'title = ?', whereArgs: [title]);
  }
}

// ─────────────────────────────────────────────
// APP
// ─────────────────────────────────────────────
class StoreApp extends StatelessWidget {
  const StoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'E-Commerce Mini Project',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: false),
      home: const SplashScreen(),
    );
  }
}

// ─────────────────────────────────────────────
// 1. SPLASH SCREEN
// ─────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainNavigation()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue.shade900,
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_cart_checkout, size: 100, color: Colors.white),
            SizedBox(height: 20),
            Text(
              "FAKE STORE APP",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text("Mini Project - Mobile Computing",
                style: TextStyle(color: Colors.white70)),
            SizedBox(height: 30),
            CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// NAVIGASI UTAMA
// ─────────────────────────────────────────────
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const StoreApiPage(),
    const FavoritePage(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: const Text("Fake Store App",
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: 'Kembali ke Beranda',
            onPressed: () => setState(() => _selectedIndex = 0),
          )
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue.shade700,
        onTap: (i) => setState(() => _selectedIndex = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.storefront), label: 'Produk'),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite), label: 'Wishlist'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// 2. HALAMAN PRODUK (API)
// ─────────────────────────────────────────────
class StoreApiPage extends StatefulWidget {
  const StoreApiPage({super.key});

  @override
  State<StoreApiPage> createState() => _StoreApiPageState();
}

class _StoreApiPageState extends State<StoreApiPage> {
  List<dynamic> _allItems = [];
  List<dynamic> _filteredItems = [];
  bool _isLoading = true;
  String _error = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _apiUrls = [
    'https://fakestoreapi.com/products',
    'https://fakestoreapi.com/products/category/electronics',
    'https://fakestoreapi.com/products/category/jewelery',
  ];

  @override
  void initState() {
    super.initState();
    _fetchData();
    _searchController.addListener(_onSearch);
  }

  void _onSearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredItems = query.isEmpty
          ? List.from(_allItems)
          : _allItems
              .where((n) => (n['title'] ?? '').toLowerCase().contains(query))
              .toList();
    });
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = '';
    });

    final client = _buildClient();
    try {
      for (final url in _apiUrls) {
        try {
          final response = await client
              .get(Uri.parse(url), headers: {'Accept': 'application/json'})
              .timeout(const Duration(seconds: 15));

          if (response.statusCode == 200) {
            final decoded = json.decode(response.body) as List<dynamic>;
            if (decoded.isNotEmpty) {
              if (!mounted) return;
              setState(() {
                _allItems = decoded;
                _filteredItems = List.from(decoded);
                _isLoading = false;
              });
              return;
            }
          }
        } catch (_) {
          continue;
        }
      }
    } finally {
      client.close();
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _error = 'Tidak dapat terhubung ke API FakeStore.';
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cari produk...',
              prefixIcon: Icon(Icons.search, color: Colors.blue.shade700),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _onSearch();
                      })
                  : null,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.blue.shade700),
              ),
            ),
          ),
        ),
        if (_error.isNotEmpty)
          Container(
            width: double.infinity,
            color: Colors.orange.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.warning_amber, color: Colors.orange, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_error,
                      style: const TextStyle(color: Colors.orange, fontSize: 11)),
                ),
              ],
            ),
          ),
        if (_isLoading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchData,
              child: _filteredItems.isEmpty
                  ? const Center(child: Text('Produk tidak ditemukan'))
                  : ListView.builder(
                      itemCount: _filteredItems.length,
                      itemBuilder: (context, index) => _ProductCard(
                        item: _filteredItems[index],
                        key: ValueKey(_filteredItems[index]['title']),
                      ),
                    ),
            ),
          ),
      ],
    );
  }
}

class _ProductCard extends StatefulWidget {
  final dynamic item;
  const _ProductCard({required this.item, super.key});

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  bool _isFav = false;

  @override
  void initState() {
    super.initState();
    DbHelper.isFavorite(widget.item['title'] ?? '')
        .then((val) { if (mounted) setState(() => _isFav = val); });
  }

  Future<void> _toggleFavorite() async {
    if (_isFav) {
      await DbHelper.deleteByTitle(widget.item['title'] ?? '');
      if (mounted) {
        setState(() => _isFav = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Dihapus dari wishlist'),
              duration: Duration(seconds: 1)),
        );
      }
    } else {
      await DbHelper.insertFavorite({
        'title': widget.item['title'] ?? '',
        'desc': widget.item['description'] ?? '-',
        'thumbnail': widget.item['image'] ?? '',
        'price': "\$ ${widget.item['price']?.toString() ?? '0.0'}",
      });
      if (mounted) {
        setState(() => _isFav = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Ditambahkan ke wishlist ❤️'),
              duration: Duration(seconds: 1)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProductDetailPage(item: item),
            ),
          );
        },
        contentPadding: const EdgeInsets.all(8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(4),
            child: Image.network(
              item['image'] ?? '',
              width: 60,
              height: 60,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                width: 60,
                height: 60,
                color: Colors.grey.shade200,
                child: const Icon(Icons.image_not_supported, color: Colors.grey),
              ),
            ),
          ),
        ),
        title: Text(
          item['title'] ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        subtitle: Text(
          "\$ ${item['price']?.toString() ?? '0.0'}",
          style: const TextStyle(fontSize: 13, color: Colors.green, fontWeight: FontWeight.bold),
        ),
        trailing: IconButton(
          icon: Icon(
            _isFav ? Icons.favorite : Icons.favorite_border,
            color: _isFav ? Colors.pink : Colors.grey,
          ),
          onPressed: _toggleFavorite,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// 3. HALAMAN FAVORIT / WISHLIST (CRUD SQLite + Search + Tambah Manual)
// ─────────────────────────────────────────────
class FavoritePage extends StatefulWidget {
  const FavoritePage({super.key});

  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
  List<Map<String, dynamic>> _favorites = [];
  List<Map<String, dynamic>> _filteredFavorites = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshData();
    _searchController.addListener(_onSearch);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredFavorites = query.isEmpty
          ? List.from(_favorites)
          : _favorites.where((item) {
              final title = (item['title'] ?? '').toString().toLowerCase();
              return title.contains(query);
            }).toList();
    });
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    try {
      final data = await DbHelper.getFavorites();
      if (mounted) {
        setState(() {
          _favorites = data;
          _filteredFavorites = List.from(data);
        });
        _onSearch();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

 void _showAddDialog() {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final imgCtrl = TextEditingController(); // Controller untuk gambar

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Produk Manual'),
        content: SingleChildScrollView( // Ditambahkan agar tidak error saat keyboard muncul
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nama Produk', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: priceCtrl,
                decoration: const InputDecoration(
                    labelText: 'Harga (Contoh: \$ 20)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                    labelText: 'Deskripsi', border: OutlineInputBorder()),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: imgCtrl,
                decoration: const InputDecoration(
                    labelText: 'URL Gambar (Opsional)', 
                    hintText: 'https://...',
                    border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700),
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty || priceCtrl.text.trim().isEmpty || descCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Nama, Harga, dan Deskripsi tidak boleh kosong!'), backgroundColor: Colors.red));
                return;
              }

              // Jika URL gambar kosong, pakai gambar default
              String finalImg = imgCtrl.text.trim();
              if (finalImg.isEmpty) {
                finalImg = 'https://fakestoreapi.com/img/81fPKd-2AYL._AC_SL1500_.jpg';
              }

              await DbHelper.insertFavorite({
                'title': titleCtrl.text.trim(),
                'price': priceCtrl.text.trim(),
                'desc': descCtrl.text.trim(),
                'thumbnail': finalImg, 
              });
              
              if (mounted) {
                Navigator.pop(context);
                _refreshData();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Produk berhasil ditambahkan!'), backgroundColor: Colors.green));
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

 // ── FUNGSI EDIT DATA ──
  void _showEditDialog(Map<String, dynamic> item) {
    final rawId = item['id'];
    if (rawId == null) return;
    final int id = rawId is int ? rawId : int.tryParse(rawId.toString()) ?? -1;
    if (id < 0) return;

    final titleCtrl = TextEditingController(text: item['title'] ?? '');
    final priceCtrl = TextEditingController(text: item['price'] ?? '');
    final descCtrl = TextEditingController(text: item['desc'] ?? '');
    final imgCtrl = TextEditingController(text: item['thumbnail'] ?? ''); // Membaca gambar yang ada

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Catatan Produk'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nama Produk', border: OutlineInputBorder()),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: priceCtrl,
                decoration: const InputDecoration(
                    labelText: 'Harga', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                    labelText: 'Deskripsi', border: OutlineInputBorder()),
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: imgCtrl,
                decoration: const InputDecoration(
                    labelText: 'URL Gambar', border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700),
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty || priceCtrl.text.trim().isEmpty || descCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Field tidak boleh kosong!'), backgroundColor: Colors.red));
                return;
              }
              
              String finalImg = imgCtrl.text.trim();
              if (finalImg.isEmpty) {
                finalImg = 'https://fakestoreapi.com/img/81fPKd-2AYL._AC_SL1500_.jpg';
              }

              // Update dengan 5 parameter sekarang
              await DbHelper.updateFavorite(
                  id, titleCtrl.text.trim(), priceCtrl.text.trim(), descCtrl.text.trim(), finalImg);
                  
              if (mounted) {
                Navigator.pop(context);
                _refreshData();
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(dynamic rawId) {
    if (rawId == null) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Wishlist'),
        content: const Text('Yakin ingin menghapus produk ini dari wishlist?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await DbHelper.deleteFavorite(rawId);
              if (mounted) {
                Navigator.pop(context);
                _refreshData();
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    // Membungkus dengan Scaffold agar bisa menambahkan Tombol Plus di pojok kanan bawah
    return Scaffold(
      backgroundColor: Colors.transparent, // Agar background menyatu dengan MainNavigation
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari di wishlist...',
                prefixIcon: Icon(Icons.search, color: Colors.blue.shade700),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        })
                    : null,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.blue.shade700),
                ),
              ),
            ),
          ),
          Expanded(
            child: _filteredFavorites.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_shopping_cart,
                            size: 80, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text('Data masih kosong / tidak ditemukan',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _refreshData,
                    child: ListView.builder(
                      itemCount: _filteredFavorites.length,
                      itemBuilder: (context, index) {
                        final item = _filteredFavorites[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(8),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                color: Colors.white,
                                padding: const EdgeInsets.all(4),
                                child: Image.network(
                                  item['thumbnail'] ?? '',
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 60,
                                    height: 60,
                                    color: Colors.grey.shade200,
                                    child: const Icon(Icons.image_not_supported,
                                        color: Colors.grey),
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              item['title'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['price'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  item['desc'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit,
                                      color: Colors.blue, size: 20),
                                  onPressed: () => _showEditDialog(item),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red, size: 20),
                                  onPressed: () => _showDeleteDialog(item['id']),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      // ── INI ADALAH TOMBOL TAMBAHNYA ──
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue.shade700,
        onPressed: _showAddDialog,
        tooltip: 'Tambah Data Manual',
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
// ─────────────────────────────────────────────
// 4. HALAMAN PROFIL (Dilengkapi Auto-Convert Drive Link)
// ─────────────────────────────────────────────
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadPhotoFromDb();
  }

  // ── Fungsi untuk mengubah URL Drive biasa jadi Direct Link ──
  String _convertDriveLink(String url) {
    if (url.contains('drive.google.com/file/d/')) {
      final regex = RegExp(r'/d/([a-zA-Z0-9_-]+)');
      final match = regex.firstMatch(url);
      if (match != null && match.groupCount >= 1) {
        final fileId = match.group(1);
        return 'https://drive.google.com/uc?export=view&id=$fileId';
      }
    }
    return url;
  }

  Future<void> _loadPhotoFromDb() async {
    final db = await DbHelper.database;
    final rows = await db.rawQuery(
        "SELECT value FROM app_settings WHERE key = 'profile_photo' LIMIT 1");
    if (rows.isNotEmpty && mounted) {
      setState(() => _photoUrl = rows.first['value'] as String?);
    }
  }

  Future<void> _savePhotoToDb(String url) async {
    final db = await DbHelper.database;
    await db.execute(
        'CREATE TABLE IF NOT EXISTS app_settings(key TEXT PRIMARY KEY, value TEXT)');
    await db.insert('app_settings', {'key': 'profile_photo', 'value': url},
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (mounted) setState(() => _photoUrl = url);
  }

  Future<void> _deletePhoto() async {
    final db = await DbHelper.database;
    await db.delete('app_settings', where: 'key = ?', whereArgs: ['profile_photo']);
    if (mounted) setState(() => _photoUrl = null);
  }

  void _showPhotoDialog() {
    final urlCtrl = TextEditingController(text: _photoUrl ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Ganti Foto Profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Masukkan URL foto (dari internet atau Google Drive publik):',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'URL Foto',
                hintText: 'https://...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.link),
              ),
            ),
          ],
        ),
        actions: [
          if (_photoUrl != null)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deletePhoto();
              },
              child: const Text('Hapus Foto', style: TextStyle(color: Colors.red)),
            ),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700),
            onPressed: () {
              final rawUrl = urlCtrl.text.trim();
              if (rawUrl.isEmpty) return;
              
              // Disini link Google Drive mu akan dikonversi otomatis
              final fixedUrl = _convertDriveLink(rawUrl);
              
              Navigator.pop(context);
              _savePhotoToDb(fixedUrl);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showIdentityDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Identitas Mahasiswa'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nama   : Dien Putri Alexa'),
            SizedBox(height: 4),
            Text('NIM    : 224443028'),
            SizedBox(height: 4),
            Text('Prodi  : Teknik Otomasi Manufaktur dan Mekatronika'),
            SizedBox(height: 4),
            Text('Kampus : Politeknik Manufaktur Bandung'),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
        child: Center(
          child: Column(
            children: [
              // ── Foto profil ──
              GestureDetector(
                onTap: _showPhotoDialog,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: Colors.blue.shade700, width: 4),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.blue.shade100,
                              blurRadius: 12,
                              spreadRadius: 2)
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 65,
                        backgroundColor: Colors.blue.shade50,
                        child: _photoUrl != null && _photoUrl!.isNotEmpty
                            ? ClipOval(
                                child: Image.network(
                                  _photoUrl!,
                                  width: 130,
                                  height: 130,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(
                                      Icons.person,
                                      size: 70,
                                      color: Colors.blue.shade700),
                                ),
                              )
                            : Icon(Icons.person,
                                size: 70, color: Colors.blue.shade700),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade700,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt,
                          color: Colors.white, size: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              const Text('Tap foto untuk ganti foto profil',
                  style: TextStyle(color: Colors.grey, fontSize: 11)),
              const SizedBox(height: 16),

              // ── Nama ──
              GestureDetector(
                onTap: _showIdentityDialog,
                child: Text(
                  'DIEN PUTRI ALEXA',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade800,
                      letterSpacing: 1),
                ),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: _showIdentityDialog,
                child: Text(
                  '(Tap nama untuk lihat detail identitas)',
                  style:
                      TextStyle(color: Colors.blue.shade300, fontSize: 11),
                ),
              ),
              const SizedBox(height: 16),

              // ── Info rows ──
              const _InfoRow(icon: Icons.badge, label: 'NIM', value: '224443028'),
              const _InfoRow(
                  icon: Icons.school,
                  label: 'Program Studi',
                  value: 'Teknik Otomasi Manufaktur dan Mekatronika'),
              const _InfoRow(
                  icon: Icons.account_balance,
                  label: 'Kampus',
                  value: 'Politeknik Manufaktur Bandung'),
              const _InfoRow(
                  icon: Icons.email,
                  label: 'Email',
                  value: '224443028@polman-bandung.ac.id'),
              const _InfoRow(
                  icon: Icons.phone,
                  label: 'Telephone',
                  value: '085361414567'),
              const _InfoRow(
                  icon: Icons.book,
                  label: 'Mata Kuliah',
                  value: 'Praktek Komputasi Bergerak'),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue.shade700, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        color: Colors.blue.shade400,
                        fontWeight: FontWeight.w500)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// 5. HALAMAN DETAIL PRODUK
// ─────────────────────────────────────────────
class ProductDetailPage extends StatelessWidget {
  final Map<String, dynamic> item;
  const ProductDetailPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    // Membaca data dari API ataupun SQLite dengan aman
    final imageUrl = item['image'] ?? item['thumbnail'] ?? '';
    final title = item['title'] ?? 'Tanpa Judul';
    final rawPrice = item['price']?.toString() ?? '0.0';
    // Mencegah logo $ ganda jika sudah diketik manual
    final price = rawPrice.contains('\$') ? rawPrice : '\$ $rawPrice'; 
    final description = item['description'] ?? item['desc'] ?? 'Tidak ada deskripsi.';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        title: const Text('Detail Produk'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Produk
            Container(
              width: double.infinity,
              height: 300,
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.image_not_supported, size: 100, color: Colors.grey),
              ),
            ),
            const Divider(height: 1, thickness: 2),
            // Info Produk
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold, height: 1.3),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    price,
                    style: const TextStyle(
                        fontSize: 24, color: Colors.green, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Deskripsi Produk',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(
                        fontSize: 14, color: Colors.black87, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}