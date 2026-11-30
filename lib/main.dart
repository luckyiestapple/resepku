import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart'
    show databaseFactoryFfiWeb;

import 'database/db_helper.dart';
import 'pages/recipe_detail_page.dart';
import 'services/meal_api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;
  runApp(const ResepKuApp());
}

class ResepKuApp extends StatelessWidget {
  const ResepKuApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ResepKu',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xffdf7139)),
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xfffffbf7),
      cardTheme: const CardThemeData(elevation: 1, margin: EdgeInsets.zero),
    ),
    home: const MainNavigationPage(),
  );
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});
  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      const RecipeSearchPage(),
      const WeeklyPlannerPage(),
      const FavoritesPage(),
      const ShoppingListPage(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'Resep'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            label: 'Favorit',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_basket_outlined),
            label: 'Belanja',
          ),
        ],
      ),
    );
  }
}

class RecipeSearchPage extends StatefulWidget {
  const RecipeSearchPage({super.key});
  @override
  State<RecipeSearchPage> createState() => _RecipeSearchPageState();
}

class _RecipeSearchPageState extends State<RecipeSearchPage> {
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _recipes = [];
  List<Map<String, String>> _areas = const [
    {'area': 'Indonesian', 'country': 'Indonesia'},
  ];
  String _selectedArea = 'Indonesian';
  String _mealType = 'semua';
  bool _loading = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _loadAreas();
    _search('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await MealApiService.browseMeals(
        query: query,
        area: _selectedArea == 'semua' ? null : _selectedArea,
        mealType: _mealType,
      );
      if (mounted) setState(() => _recipes = results);
    } catch (error) {
      if (mounted)
        setState(
          () => _error =
              'Tidak bisa memuat resep. Periksa koneksi lalu coba lagi.',
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadAreas() async {
    try {
      final results = await MealApiService.getAreas();
      if (!mounted) return;
      setState(() {
        _areas = [
          {'area': 'Indonesian', 'country': 'Indonesia'},
          {'area': 'semua', 'country': 'Semua negara'},
          ...results.where((item) => item['area'] != 'Indonesian'),
        ];
      });
    } catch (_) {
      // Pilihan Indonesia tetap tersedia melalui kumpulan resep bawaan.
    }
  }

  String _areaLabel(String area) {
    const labels = {
      'Indonesian': 'Indonesia',
      'American': 'Amerika Serikat',
      'British': 'Britania Raya',
      'Chinese': 'Tiongkok',
      'Dutch': 'Belanda',
      'Egyptian': 'Mesir',
      'French': 'Prancis',
      'German': 'Jerman',
      'Greek': 'Yunani',
      'Indian': 'India',
      'Irish': 'Irlandia',
      'Italian': 'Italia',
      'Japanese': 'Jepang',
      'Malaysian': 'Malaysia',
      'Mexican': 'Meksiko',
      'Moroccan': 'Maroko',
      'Russian': 'Rusia',
      'Spanish': 'Spanyol',
      'Thai': 'Thailand',
      'Turkish': 'Turki',
      'Vietnamese': 'Vietnam',
      'Filipino': 'Filipina',
    };
    if (area == 'semua') return 'Semua negara';
    if (labels.containsKey(area)) return labels[area]!;
    for (final item in _areas) {
      if (item['area'] == area) return item['country'] ?? area;
    }
    return area;
  }

  String _categoryLabel(String category) {
    const labels = {
      'Beef': 'Daging sapi',
      'Chicken': 'Ayam',
      'Dessert': 'Hidangan penutup',
      'Lamb': 'Daging domba',
      'Miscellaneous': 'Lainnya',
      'Pasta': 'Pasta',
      'Pork': 'Daging babi',
      'Seafood': 'Hidangan laut',
      'Side': 'Lauk',
      'Starter': 'Hidangan pembuka',
      'Vegan': 'Vegan',
      'Vegetarian': 'Vegetarian',
      'Breakfast': 'Sarapan',
      'Goat': 'Daging kambing',
      'Hidangan utama': 'Hidangan utama',
      'Camilan': 'Camilan',
      'Minuman': 'Minuman',
    };
    return labels[category] ?? category;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('ResepKu'),
          Text(
            'Inspirasi masakan untuk hari ini',
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SearchBar(
            controller: _controller,
            hintText: 'Cari nama masakan…',
            leading: const Icon(Icons.search),
            trailing: [
              IconButton(
                icon: const Icon(Icons.arrow_forward),
                onPressed: () => _search(_controller.text),
              ),
            ],
            onSubmitted: _search,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedArea,
                decoration: const InputDecoration(
                  labelText: 'Asal masakan',
                  prefixIcon: Icon(Icons.public),
                  isDense: true,
                ),
                items: _areas
                    .map(
                      (item) => DropdownMenuItem(
                        value: item['area'],
                        child: Text(item['country'] ?? item['area']!),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _selectedArea = value);
                  _search(_controller.text);
                },
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final option in const {
                      'semua': 'Semua',
                      'ringan': 'Makanan ringan',
                      'berat': 'Makanan berat',
                    }.entries)
                      ChoiceChip(
                        label: Text(option.value),
                        selected: _mealType == option.key,
                        onSelected: (_) {
                          setState(() => _mealType = option.key);
                          _search(_controller.text);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _MessageState(
                  icon: Icons.wifi_off,
                  message: _error!,
                  action: TextButton(
                    onPressed: () => _search(_controller.text),
                    child: const Text('Coba lagi'),
                  ),
                )
              : _recipes.isEmpty
              ? const _MessageState(
                  icon: Icons.restaurant,
                  message: 'Resep belum ditemukan. Coba kata kunci atau filter lain.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: _recipes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => RecipeCard(
                    recipe: _recipes[index],
                    areaLabel: _areaLabel,
                    categoryLabel: _categoryLabel,
                  ),
                ),
        ),
      ],
    ),
  );
}

class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    this.areaLabel,
    this.categoryLabel,
  });
  final Map<String, dynamic> recipe;
  final String Function(String)? areaLabel;
  final String Function(String)? categoryLabel;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RecipeDetailPage(recipe: recipe)),
      ),
      child: Row(
        children: [
          RecipeImage(url: recipe['thumb'] ?? '', width: 112, height: 112),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe['name'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${areaLabel?.call(recipe['area']?.toString() ?? '') ?? recipe['area']} • ${categoryLabel?.call(recipe['category']?.toString() ?? '') ?? recipe['category']}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    (recipe['ingredients'] as List).isEmpty
                        ? 'Pilih untuk melihat bahan'
                        : '${(recipe['ingredients'] as List).length} bahan',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(10),
            child: Icon(Icons.chevron_right),
          ),
        ],
      ),
    ),
  );
}

class RecipeImage extends StatelessWidget {
  const RecipeImage({super.key, required this.url, this.width, this.height});
  final String url;
  final double? width;
  final double? height;
  @override
  Widget build(BuildContext context) => Image.network(
    url,
    width: width,
    height: height,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => Container(
      width: width,
      height: height,
      color: Colors.orange.shade100,
      child: const Icon(Icons.restaurant, size: 36),
    ),
  );
}

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});
  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Map<String, dynamic>> _favorites = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await DbHelper.instance.getFavorites();
    if (mounted) setState(() => _favorites = data);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Resep Favorit')),
    body: _favorites.isEmpty
        ? const _MessageState(
            icon: Icons.favorite_border,
            message: 'Resep favorit yang kamu simpan akan muncul di sini.',
          )
        : ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _favorites.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => RecipeCard(
              recipe: _favorites[i],
              areaLabel: _bahasaArea,
              categoryLabel: _bahasaCategory,
            ),
          ),
  );
}

class WeeklyPlannerPage extends StatefulWidget {
  const WeeklyPlannerPage({super.key});
  @override
  State<WeeklyPlannerPage> createState() => _WeeklyPlannerPageState();
}

class _WeeklyPlannerPageState extends State<WeeklyPlannerPage> {
  static const _meals = ['Sarapan', 'Makan siang', 'Makan malam'];
  List<Map<String, dynamic>> _plan = [];
  DateTime _selectedDay = DateTime.now();
  final _noteController = TextEditingController();
  bool _loading = true;
  String? _loadError;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted)
      setState(() {
        _loading = true;
        _loadError = null;
      });
    try {
      final data = await DbHelper.instance.getMealPlan(_selectedDay);
      final note = await DbHelper.instance.getPlannerNote(_selectedDay);
      if (mounted) {
        setState(() {
          _plan = data;
          _noteController.text = note;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _loadError =
              'Data kalender gagal dibuka. Coba muat ulang halaman.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic>? _planned(String meal) {
    for (final item in _plan) {
      if (item['meal_type'] == meal) return item;
    }
    return null;
  }

  Future<void> _choose(String meal) async {
    final recipe = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _RecipePickerDialog(),
    );
    if (recipe == null) return;
    await DbHelper.instance.saveMealPlan(_selectedDay, meal, recipe);
    await _load();
  }

  Future<void> _addPlanToShopping() async {
    if (_plan.isEmpty) return;
    for (final item in _plan) {
      final recipe = item['recipe'] as Map<String, dynamic>;
      await DbHelper.instance.insertIngredientsFromRecipe(
        recipe['name'] as String,
        List<Map<String, dynamic>>.from(recipe['ingredients'] as List),
      );
    }
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bahan dari menu mingguan ditambahkan ke daftar belanja.',
          ),
        ),
      );
  }

  String _dateTitle(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Kalender Menu'),
      actions: [
        if (_plan.isNotEmpty)
          IconButton(
            tooltip: 'Buat daftar belanja untuk tanggal ini',
            onPressed: _addPlanToShopping,
            icon: const Icon(Icons.add_shopping_cart),
          ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _loadError != null
        ? _MessageState(
            icon: Icons.error_outline,
            message: _loadError!,
            action: TextButton(
              onPressed: _load,
              child: const Text('Muat ulang'),
            ),
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Text(
                'Pilih tanggal memasak',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Card(
                child: CalendarDatePicker(
                  initialDate: _selectedDay,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  onDateChanged: (date) {
                    setState(
                      () => _selectedDay = DateTime(
                        date.year,
                        date.month,
                        date.day,
                      ),
                    );
                    _load();
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _dateTitle(_selectedDay),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: _meals.map((meal) {
                    final entry = _planned(meal);
                    return ListTile(
                      leading: Icon(
                        entry == null
                            ? Icons.add_circle_outline
                            : Icons.restaurant_menu,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(entry?['name'] ?? meal),
                      subtitle: Text(
                        entry == null ? 'Ketuk untuk memilih masakan' : meal,
                      ),
                      trailing: entry == null
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: 'Hapus menu',
                              onPressed: () async {
                                await DbHelper.instance.removeMealPlan(
                                  _selectedDay,
                                  meal,
                                );
                                _load();
                              },
                            ),
                      onTap: () => _choose(meal),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Catatan memasak',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'Contoh: marinasi ayam malam sebelumnya…',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                onChanged: (value) =>
                    DbHelper.instance.savePlannerNote(_selectedDay, value),
              ),
            ],
          ),
  );
}

class _RecipePickerDialog extends StatefulWidget {
  const _RecipePickerDialog();
  @override
  State<_RecipePickerDialog> createState() => _RecipePickerDialogState();
}

class _RecipePickerDialogState extends State<_RecipePickerDialog> {
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _loading = false;
  Future<void> _search(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      final r = await MealApiService.searchMeals(query);
      if (mounted) setState(() => _results = r);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pencarian resep gagal. Coba lagi.')),
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Pilih resep'),
    content: SizedBox(
      width: 420,
      height: 420,
      child: Column(
        children: [
          TextField(
            controller: _controller,
            decoration: InputDecoration(
              hintText: 'Contoh: nasi goreng',
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => _search(_controller.text),
              ),
            ),
            onSubmitted: _search,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (_, i) {
                      final recipe = _results[i];
                      return ListTile(
                        leading: RecipeImage(
                          url: recipe['thumb'],
                          width: 48,
                          height: 48,
                        ),
                        title: Text(
                          recipe['name'],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => Navigator.pop(context, recipe),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
    ],
  );
}

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({super.key});
  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  List<Map<String, dynamic>> _items = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await DbHelper.instance.getShoppingList();
    if (mounted) setState(() => _items = data);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Daftar Belanja'),
      actions: [
        IconButton(
          tooltip: 'Hapus yang sudah dibeli',
          onPressed: () async {
            await DbHelper.instance.deleteCheckedItems();
            _load();
          },
          icon: const Icon(Icons.delete_sweep),
        ),
      ],
    ),
    body: _items.isEmpty
        ? const _MessageState(
            icon: Icons.shopping_basket_outlined,
            message: 'Daftar belanja masih kosong. Tambahkan bahan dari detail resep atau planner.',
          )
        : ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _items.length,
            itemBuilder: (_, i) {
              final item = _items[i];
              final checked = item['is_checked'] == 1;
              return CheckboxListTile(
                value: checked,
                onChanged: (_) async {
                  await DbHelper.instance.toggleCheck(
                    item['id'] as int,
                    item['is_checked'] as int,
                  );
                  _load();
                },
                title: Text(
                  '${item['ingredient']}  ${item['measure']}'.trim(),
                  style: TextStyle(
                    decoration: checked ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text('Untuk: ${item['recipe_name']}'),
              );
            },
          ),
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.icon, required this.message, this.action});
  final IconData icon;
  final String message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: Colors.orange.shade400),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (action != null) action!,
        ],
      ),
    ),
  );
}

String _bahasaArea(String area) =>
    const {
      'Indonesian': 'Indonesia',
      'American': 'Amerika Serikat',
      'British': 'Britania Raya',
      'Chinese': 'Tiongkok',
      'Dutch': 'Belanda',
      'Egyptian': 'Mesir',
      'French': 'Prancis',
      'German': 'Jerman',
      'Greek': 'Yunani',
      'Indian': 'India',
      'Irish': 'Irlandia',
      'Italian': 'Italia',
      'Japanese': 'Jepang',
      'Malaysian': 'Malaysia',
      'Mexican': 'Meksiko',
      'Moroccan': 'Maroko',
      'Russian': 'Rusia',
      'Spanish': 'Spanyol',
      'Thai': 'Thailand',
      'Turkish': 'Turki',
      'Vietnamese': 'Vietnam',
      'Filipino': 'Filipina',
    }[area] ??
    area;

String _bahasaCategory(String category) =>
    const {
      'Beef': 'Daging sapi',
      'Chicken': 'Ayam',
      'Dessert': 'Hidangan penutup',
      'Lamb': 'Daging domba',
      'Miscellaneous': 'Lainnya',
      'Pork': 'Daging babi',
      'Seafood': 'Hidangan laut',
      'Side': 'Lauk',
      'Starter': 'Hidangan pembuka',
      'Breakfast': 'Sarapan',
      'Goat': 'Daging kambing',
    }[category] ??
    category;
