import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/recipe_labels.dart';
import '../../data/models/recipe_model.dart';
import '../viewmodels/meal_planner_viewmodel.dart';
import '../viewmodels/recipe_detail_viewmodel.dart';
import '../widgets/recipe_image.dart';

/// Cookpad-inspired Recipe Detail View showing a large food photo on top,
/// recipe title, category/origin, ingredients with `+ Tambah ke Daftar Belanja`,
/// numbered cooking steps, and bottom actions for Favorites & Meal Planner.
class RecipeDetailView extends StatefulWidget {
  const RecipeDetailView({super.key, required this.recipe});

  final RecipeModel recipe;

  @override
  State<RecipeDetailView> createState() => _RecipeDetailViewState();
}

class _RecipeDetailViewState extends State<RecipeDetailView> {
  late final RecipeDetailViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = RecipeDetailViewModel(initialRecipe: widget.recipe)
      ..initialize();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _handleAddShopping() async {
    final addedCount = await _viewModel.addToShoppingList();
    if (!mounted) return;
    final hasIngredients = _viewModel.recipe.ingredients.isNotEmpty;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          !hasIngredients
              ? 'Daftar bahan resep ini belum tersedia.'
              : addedCount == 0
              ? 'Semua bahan resep ini sudah ada di Daftar Belanja.'
              : '$addedCount bahan ditambahkan ke Daftar Belanja.',
        ),
      ),
    );
  }

  Future<void> _handleToggleFavorite() async {
    final saved = await _viewModel.toggleFavorite();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Resep disimpan ke Favorit (SQLite).'
              : 'Resep dihapus dari Favorit.',
        ),
      ),
    );
  }

  Future<void> _handleScheduleMealPlan() async {
    var selectedDate = dateOnly(DateTime.now());
    var selectedSlot = MealPlannerViewModel.mealSlots[1];
    final weekStart = mondayOfWeek(selectedDate);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.background,
          title: const Text('Jadwalkan ke Meal Planner'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _viewModel.recipe.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pilih Hari (Senin – Minggu)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(7, (index) {
                    final day = weekStart.add(Duration(days: index));
                    return ChoiceChip(
                      label: Text('${shortDayName(day)} ${day.day}'),
                      selected: selectedDate == day,
                      onSelected: (_) =>
                          setDialogState(() => selectedDate = day),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = dateOnly(picked));
                      }
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      'Tanggal lain: ${formatIndonesianDate(selectedDate)}',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Waktu Makan',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: MealPlannerViewModel.mealSlots.map((slot) {
                    return ChoiceChip(
                      label: Text(slot),
                      selected: selectedSlot == slot,
                      onSelected: (_) =>
                          setDialogState(() => selectedSlot = slot),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Simpan Jadwal'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    await _viewModel.scheduleToMealPlan(selectedDate, selectedSlot);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Dijadwalkan ke $selectedSlot (${formatIndonesianDate(selectedDate)}).',
        ),
      ),
    );
  }

  Widget _buildHeaderMeta(ThemeData theme, RecipeModel recipe) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          recipe.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _SoftTag(
              icon: Icons.category_outlined,
              label: categoryLabel(recipe.category),
            ),
            _SoftTag(
              icon: Icons.public,
              label: areaLabel(recipe.area),
            ),
            if (recipe.region.isNotEmpty)
              _SoftTag(
                icon: Icons.location_on_outlined,
                label: recipe.region,
                sageTone: true,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildIngredientsSection(ThemeData theme, RecipeModel recipe) {
    final ingredients = recipe.ingredients;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Bahan-bahan (${ingredients.length})',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            FilledButton.icon(
              onPressed: _handleAddShopping,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accentSage,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('+ Tambah ke Daftar Belanja'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_viewModel.loadingDetails && ingredients.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (ingredients.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Daftar bahan belum tersedia.'),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < ingredients.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.circle,
                      size: 8,
                      color: AppColors.primaryTerracotta,
                    ),
                    title: Text(
                      ingredients[i].ingredient,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Text(
                      ingredients[i].measure,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildStepsSection(ThemeData theme, RecipeModel recipe) {
    final steps = recipe.cookingSteps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Langkah Memasak',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (_viewModel.loadingDetails && steps.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (steps.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Instruksi memasak belum tersedia.'),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: List.generate(
                  steps.length,
                  (index) => Padding(
                    padding: EdgeInsets.only(
                      bottom: index == steps.length - 1 ? 0 : 16,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.primaryTerracotta,
                          foregroundColor: Colors.white,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            steps[index],
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              height: 1.6,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        final recipe = _viewModel.recipe;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              recipe.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: _viewModel.isFavorite
                    ? 'Hapus dari favorit'
                    : 'Simpan ke favorit',
                onPressed: _handleToggleFavorite,
                icon: Icon(
                  _viewModel.isFavorite
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: _viewModel.isFavorite
                      ? AppColors.primaryTerracotta
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 780;
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      isWide ? 24 : 0,
                      isWide ? 12 : 0,
                      isWide ? 24 : 0,
                      32,
                    ),
                    children: [
                      if (isWide)
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RecipeImage(
                                url: recipe.thumb,
                                recipeId: recipe.id,
                                width: double.infinity,
                                height: 320,
                                placeholderIconSize: 64,
                              ),
                              Padding(
                                padding: const EdgeInsets.all(22),
                                child: _buildHeaderMeta(theme, recipe),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        RecipeImage(
                          url: recipe.thumb,
                          recipeId: recipe.id,
                          height: 260,
                          width: double.infinity,
                          placeholderIconSize: 64,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                          child: _buildHeaderMeta(theme, recipe),
                        ),
                      ],
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          isWide ? 0 : 18,
                          24,
                          isWide ? 0 : 18,
                          0,
                        ),
                        child: isWide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: _buildIngredientsSection(
                                      theme,
                                      recipe,
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  Expanded(
                                    flex: 6,
                                    child: _buildStepsSection(theme, recipe),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildIngredientsSection(theme, recipe),
                                  const SizedBox(height: 24),
                                  _buildStepsSection(theme, recipe),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: AppColors.cardSurface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 940),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _handleToggleFavorite,
                          icon: Icon(
                            _viewModel.isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: _viewModel.isFavorite
                                ? AppColors.primaryTerracotta
                                : AppColors.textPrimary,
                          ),
                          label: Text(
                            _viewModel.isFavorite
                                ? 'Tersimpan di Favorit'
                                : 'Simpan ke Favorit (SQLite)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _handleScheduleMealPlan,
                          icon: const Icon(Icons.calendar_month),
                          label: const Text(
                            'Jadwalkan ke Meal Planner',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SoftTag extends StatelessWidget {
  const _SoftTag({
    required this.icon,
    required this.label,
    this.sageTone = false,
  });

  final IconData icon;
  final String label;
  final bool sageTone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: sageTone
            ? AppColors.accentSage.withValues(alpha: 0.22)
            : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: sageTone
                ? const Color(0xFF425B47)
                : AppColors.primaryTerracotta,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
