import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/recipe_labels.dart';
import '../../data/models/recipe_model.dart';
import '../viewmodels/meal_planner_viewmodel.dart';
import '../widgets/message_state.dart';
import '../widgets/recipe_image.dart';
import 'recipe_detail_view.dart';

/// Weekly Meal Planner (Senin – Minggu) backed by SQLite `meal_plans`, allowing
/// selection from external API/local recipes or Favorites and automatic extraction
/// into the Shopping List.
class MealPlannerView extends StatefulWidget {
  const MealPlannerView({super.key});

  @override
  State<MealPlannerView> createState() => _MealPlannerViewState();
}

class _MealPlannerViewState extends State<MealPlannerView> {
  late final MealPlannerViewModel _viewModel;
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel = MealPlannerViewModel();
    _viewModel.addListener(_syncNoteController);
    _viewModel.loadWeek();
  }

  void _syncNoteController() {
    if (_noteController.text != _viewModel.currentNote) {
      _noteController.text = _viewModel.currentNote;
    }
  }

  @override
  void dispose() {
    _viewModel.removeListener(_syncNoteController);
    _viewModel.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _chooseRecipeForSlot(String mealType) async {
    final recipe = await showDialog<RecipeModel>(
      context: context,
      builder: (_) => _MealRecipePickerDialog(viewModel: _viewModel),
    );
    if (recipe == null) return;
    await _viewModel.assignMeal(mealType, recipe);
  }

  Future<void> _pickAnyDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _viewModel.selectedDay,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      await _viewModel.selectDay(picked);
    }
  }

  Future<void> _handleGenerateShopping({required bool weekly}) async {
    final added = await _viewModel.generateShoppingList(weekly: weekly);
    if (!mounted) return;
    final scope = weekly ? 'Meal Planner minggu ini' : 'menu hari ini';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added == 0
              ? 'Semua bahan $scope sudah ada di Daftar Belanja.'
              : '$added bahan dari $scope ditambahkan ke Daftar Belanja.',
        ),
      ),
    );
  }

  Widget _buildWeekStrip(ThemeData theme) {
    final today = dateOnly(DateTime.now());
    final start = _viewModel.weekStart;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Minggu sebelumnya',
                  onPressed: () => _viewModel.selectDay(
                    _viewModel.selectedDay.subtract(const Duration(days: 7)),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        formatWeekRange(start),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${_viewModel.weekMealCount} menu terjadwal minggu ini',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Minggu berikutnya',
                  onPressed: () => _viewModel.selectDay(
                    _viewModel.selectedDay.add(const Duration(days: 7)),
                  ),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: List.generate(7, (index) {
                final day = start.add(Duration(days: index));
                final isSelected = day == _viewModel.selectedDay;
                final isToday = day == today;
                final count =
                    (_viewModel.weekPlans[dateKey(day)] ?? const []).length;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _viewModel.selectDay(day),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryTerracotta
                              : isToday
                              ? AppColors.accentSage.withValues(alpha: 0.22)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !isSelected
                              ? Border.all(color: AppColors.accentSage)
                              : null,
                        ),
                        child: Column(
                          children: [
                            Text(
                              shortDayName(day),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${day.day}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                count.clamp(0, 3),
                                (_) => Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.primaryTerracotta,
                                  ),
                                ),
                              ),
                            ),
                            if (count == 0) const SizedBox(height: 5),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealSlotTile(ThemeData theme, String mealSlot) {
    final entry = _viewModel.planForSlot(mealSlot);
    if (entry == null) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: AppColors.softHighlight,
          child: const Icon(Icons.add, color: AppColors.primaryTerracotta),
        ),
        title: Text(
          mealSlot,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: const Text(
          'Ketuk untuk memilih resep dari API atau Favorit',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: AppColors.textSecondary,
        ),
        onTap: () => _chooseRecipeForSlot(mealSlot),
      );
    }

    final recipe = entry.recipe;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: RecipeImage(
          url: recipe.thumb,
          recipeId: recipe.id,
          width: 58,
          height: 58,
          placeholderIconSize: 26,
        ),
      ),
      title: Text(
        recipe.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        '$mealSlot • ${areaLabel(recipe.area)}',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Ganti jadwal menu',
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => _chooseRecipeForSlot(mealSlot),
          ),
          IconButton(
            tooltip: 'Hapus jadwal menu',
            icon: const Icon(Icons.close),
            onPressed: () => _viewModel.removeMeal(mealSlot),
          ),
        ],
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RecipeDetailView(recipe: recipe)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Meal Planner Mingguan',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              TextButton.icon(
                onPressed: () => _viewModel.selectDay(DateTime.now()),
                icon: const Icon(Icons.today, size: 18),
                label: const Text('Hari ini'),
              ),
              IconButton(
                tooltip: 'Pilih tanggal di kalender',
                onPressed: _pickAnyDate,
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ],
          ),
          body: _viewModel.loading
              ? const Center(child: CircularProgressIndicator())
              : _viewModel.error != null
              ? MessageState(
                  icon: Icons.error_outline,
                  message: _viewModel.error!,
                  action: TextButton(
                    onPressed: _viewModel.loadWeek,
                    child: const Text('Muat ulang'),
                  ),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      children: [
                        _buildWeekStrip(theme),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              formatIndonesianDate(_viewModel.selectedDay),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (_viewModel.selectedDayPlans.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: _viewModel.generatingShopping
                                        ? null
                                        : () => _handleGenerateShopping(
                                            weekly: false,
                                          ),
                                    icon: const Icon(
                                      Icons.add_shopping_cart,
                                      size: 18,
                                    ),
                                    label: const Text('Belanja Hari Ini'),
                                  ),
                                if (_viewModel.allWeekPlans.isNotEmpty)
                                  FilledButton.icon(
                                    onPressed: _viewModel.generatingShopping
                                        ? null
                                        : () => _handleGenerateShopping(
                                            weekly: true,
                                          ),
                                    icon: _viewModel.generatingShopping
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.playlist_add_check,
                                            size: 18,
                                          ),
                                    label: const Text(
                                      'Buat Daftar Belanja dari Meal Planner',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Column(
                            children: [
                              for (
                                var i = 0;
                                i < MealPlannerViewModel.mealSlots.length;
                                i++
                              ) ...[
                                if (i > 0) const Divider(height: 1),
                                _buildMealSlotTile(
                                  theme,
                                  MealPlannerViewModel.mealSlots[i],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Catatan Memasak',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _noteController,
                          minLines: 3,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText:
                                'Contoh: marinasi ayam malam sebelumnya, siapkan santan segar…',
                            alignLabelWithHint: true,
                          ),
                          onChanged: _viewModel.updateNote,
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _MealRecipePickerDialog extends StatefulWidget {
  const _MealRecipePickerDialog({required this.viewModel});

  final MealPlannerViewModel viewModel;

  @override
  State<_MealRecipePickerDialog> createState() =>
      _MealRecipePickerDialogState();
}

class _MealRecipePickerDialogState extends State<_MealRecipePickerDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();

  List<RecipeModel> _apiResults = const [];
  List<RecipeModel> _favorites = const [];
  bool _loadingApi = true;
  bool _loadingFavs = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAll();
  }

  Future<void> _loadAll() async {
    await Future.wait([_searchApi(''), _loadFavorites()]);
  }

  Future<void> _searchApi(String query) async {
    setState(() => _loadingApi = true);
    try {
      final results = await widget.viewModel.loadPickerRecipes(query: query);
      if (mounted) setState(() => _apiResults = results);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pencarian resep gagal. Coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingApi = false);
    }
  }

  Future<void> _loadFavorites() async {
    setState(() => _loadingFavs = true);
    final favs = await widget.viewModel.loadFavoriteRecipes();
    if (mounted) {
      setState(() {
        _favorites = favs;
        _loadingFavs = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildRecipeList(List<RecipeModel> recipes, String emptyMessage) {
    if (recipes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: recipes.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, index) {
        final recipe = recipes[index];
        final origin = recipe.region.isNotEmpty
            ? '${areaLabel(recipe.area)} (${recipe.region})'
            : areaLabel(recipe.area);
        return ListTile(
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: RecipeImage(
              url: recipe.thumb,
              recipeId: recipe.id,
              width: 48,
              height: 48,
              placeholderIconSize: 24,
            ),
          ),
          title: Text(
            recipe.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text('$origin • ${categoryLabel(recipe.category)}'),
          onTap: () => Navigator.pop(context, recipe),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.background,
      title: const Text('Pilih Resep untuk Jadwal'),
      content: SizedBox(
        width: 460,
        height: 460,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              labelColor: AppColors.primaryTerracotta,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primaryTerracotta,
              tabs: const [
                Tab(text: 'Resep API & Nusantara'),
                Tab(text: 'Resep Favorit'),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Cari resep API atau masakan Nusantara…',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.arrow_forward),
                            onPressed: () =>
                                _searchApi(_searchController.text),
                          ),
                        ),
                        onSubmitted: _searchApi,
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: _loadingApi
                            ? const Center(child: CircularProgressIndicator())
                            : _buildRecipeList(
                                _apiResults,
                                'Resep tidak ditemukan.',
                              ),
                      ),
                    ],
                  ),
                  _loadingFavs
                      ? const Center(child: CircularProgressIndicator())
                      : _buildRecipeList(
                          _favorites,
                          'Belum ada resep favorit tersimpan di SQLite.',
                        ),
                ],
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
}
