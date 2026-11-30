import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../services/meal_api_service.dart';

class RecipeDetailPage extends StatefulWidget {
  const RecipeDetailPage({super.key, required this.recipe});
  final Map<String, dynamic> recipe;
  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  bool _isFavorite = false;
  late Map<String, dynamic> _recipe;

  String _categoryName(String value) =>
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
        'Indonesian': 'Indonesia',
        'American': 'Amerika Serikat',
        'British': 'Britania Raya',
        'Chinese': 'Tiongkok',
        'Japanese': 'Jepang',
        'Mexican': 'Meksiko',
        'French': 'Prancis',
        'Italian': 'Italia',
        'Thai': 'Thailand',
        'Vietnamese': 'Vietnam',
        'Malaysian': 'Malaysia',
        'Hidangan utama': 'Hidangan utama',
        'Camilan': 'Camilan',
        'Minuman': 'Minuman',
      }[value] ??
      value;
  @override
  void initState() {
    super.initState();
    _recipe = widget.recipe;
    _loadFavorite();
    if ((_recipe['ingredients'] as List? ?? []).isEmpty &&
        !_recipe['id'].toString().startsWith('lokal_')) {
      _loadDetails();
    }
  }

  Future<void> _loadDetails() async {
    try {
      final details = await MealApiService.getMealDetails(
        _recipe['id'].toString(),
      );
      if (mounted) setState(() => _recipe = details);
    } catch (_) {
      // Halaman ringkasan tetap dapat dibaca jika detail API gagal dimuat.
    }
  }

  Future<void> _loadFavorite() async {
    final value = await DbHelper.instance.isFavorite(
      widget.recipe['id'].toString(),
    );
    if (mounted) setState(() => _isFavorite = value);
  }

  Future<void> _toggleFavorite() async {
    final value = await DbHelper.instance.toggleFavorite(_recipe);
    if (!mounted) return;
    setState(() => _isFavorite = value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value ? 'Resep disimpan ke favorit.' : 'Resep dihapus dari favorit.',
        ),
      ),
    );
  }

  Future<void> _addShopping() async {
    final ingredients = List<Map<String, dynamic>>.from(
      widget.recipe['ingredients'] as List? ?? [],
    );
    await DbHelper.instance.insertIngredientsFromRecipe(
      _recipe['name'] as String,
      ingredients,
    );
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${ingredients.length} bahan ditambahkan ke daftar belanja.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    final ingredients = List<Map<String, dynamic>>.from(
      recipe['ingredients'] as List? ?? [],
    );
    final instructions = recipe['instructions']?.toString() ?? '';
    final steps = instructions
        .split(RegExp(r'\r?\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(recipe['name'] ?? 'Detail resep'),
        actions: [
          IconButton(
            tooltip: _isFavorite ? 'Hapus favorit' : 'Simpan favorit',
            onPressed: _toggleFavorite,
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? Colors.red : null,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Image.network(
            recipe['thumb'] ?? '',
            height: 250,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 250,
              color: Colors.orange.shade100,
              child: const Icon(Icons.restaurant, size: 64),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe['name'] ?? '',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.category, size: 16),
                      label: Text(_categoryName(recipe['category'] ?? '-')),
                    ),
                    Chip(
                      avatar: const Icon(Icons.public, size: 16),
                      label: Text(_categoryName(recipe['area'] ?? '-')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _addShopping,
                        icon: const Icon(Icons.add_shopping_cart),
                        label: const Text('Tambah ke belanja'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _toggleFavorite,
                      icon: Icon(
                        _isFavorite ? Icons.favorite : Icons.favorite_border,
                      ),
                      label: Text(_isFavorite ? 'Tersimpan' : 'Favorit'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Bahan-bahan (${ingredients.length})',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < ingredients.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.check_circle_outline,
                            color: Colors.deepOrange,
                          ),
                          title: Text(
                            ingredients[i]['ingredient']?.toString() ?? '',
                          ),
                          trailing: Text(
                            ingredients[i]['measure']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Langkah memasak',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (steps.isEmpty)
                  const Text('Instruksi belum tersedia.')
                else
                  ...List.generate(
                    steps.length,
                    (index) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primary,
                            foregroundColor: Colors.white,
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              steps[index],
                              style: const TextStyle(height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
