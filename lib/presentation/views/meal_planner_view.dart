import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/recipe_labels.dart';
import '../../data/models/recipe_model.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/locked_content.dart';
import '../viewmodels/meal_planner_viewmodel.dart';
import '../widgets/message_state.dart';
import '../widgets/recipe_image.dart';
import 'recipe_detail_view.dart';

/// Weekly Meal Planner (Senin – Minggu) backed by per-user SQLite `meal_plans`
/// that automatically synchronizes ingredients to `shopping_list`.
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
    _viewModel = MealPlannerViewModel(
      userId: context.read<AuthProvider>().currentUserId,
    );
    _viewModel.addListener(_syncNoteController);
    _viewModel.loadWeek();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewModel.setUserId(context.watch<AuthProvider>().currentUserId);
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
    try {
      await _viewModel.assignMeal(mealType, recipe);
      await _viewModel.loadMealPlans();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.plannerMealSavedSyncSnack(mealType))),
      );
    } catch (e, st) {
      debugPrint('MealPlannerView._chooseRecipeForSlot failed: $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan jadwal menu: $e')),
      );
    }
  }

  Future<void> _removeMealFromSlot(String mealType) async {
    try {
      await _viewModel.removeMeal(mealType);
      await _viewModel.loadMealPlans();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.plannerMealRemovedSyncSnack(mealType))),
      );
    } catch (e, st) {
      debugPrint('MealPlannerView._removeMealFromSlot failed: $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus jadwal menu: $e')),
      );
    }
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

  Widget _buildWeekStrip(AppLocalizations l10n, ThemeData theme) {
    final colors = theme.colorScheme;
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
                  tooltip: l10n.plannerPrevWeekTooltip,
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
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        l10n.plannerScheduledCount(_viewModel.weekMealCount),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.plannerNextWeekTooltip,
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
                              ? colors.primary
                              : isToday
                              ? colors.secondaryContainer
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !isSelected
                              ? Border.all(color: colors.secondary)
                              : null,
                        ),
                        child: Column(
                          children: [
                            Text(
                              shortDayName(day),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? colors.onPrimary
                                    : colors.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${day.day}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: isSelected
                                    ? colors.onPrimary
                                    : colors.onSurface,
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
                                        ? colors.onPrimary
                                        : colors.primary,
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

  Widget _buildMealSlotTile(
    AppLocalizations l10n,
    ThemeData theme,
    String mealSlot,
  ) {
    final colors = theme.colorScheme;
    final entry = _viewModel.planForSlot(mealSlot);
    if (entry == null) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          child: Icon(Icons.add, color: colors.primary),
        ),
        title: Text(
          mealSlot,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
        ),
        subtitle: Text(
          l10n.plannerEmptySlotSubtitle,
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
        trailing: Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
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
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: colors.onSurface,
        ),
      ),
      subtitle: Text(
        '$mealSlot • ${areaLabel(recipe.area)}',
        style: TextStyle(color: colors.onSurfaceVariant),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.plannerChangeMealTooltip,
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => _chooseRecipeForSlot(mealSlot),
          ),
          IconButton(
            tooltip: l10n.plannerRemoveMealTooltip,
            icon: const Icon(Icons.close),
            onPressed: () => _removeMealFromSlot(mealSlot),
          ),
        ],
      ),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RecipeDetailView(recipe: recipe)),
        );
        await _viewModel.loadMealPlans();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.plannerTitle,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              if (!auth.isGuest) ...[
                TextButton.icon(
                  onPressed: () => _viewModel.selectDay(DateTime.now()),
                  icon: const Icon(Icons.today, size: 18),
                  label: Text(l10n.plannerToday),
                ),
                IconButton(
                  tooltip: l10n.plannerPickDateTooltip,
                  onPressed: _pickAnyDate,
                  icon: const Icon(Icons.calendar_month_outlined),
                ),
              ],
            ],
          ),
          body: LockedContent(
            locked: auth.isGuest,
            featureName: l10n.navPlanner,
            child: _viewModel.loading
                ? const Center(child: CircularProgressIndicator())
                : _viewModel.error != null
                ? MessageState(
                    icon: Icons.error_outline,
                    message: _viewModel.error!,
                    action: TextButton(
                      onPressed: _viewModel.loadWeek,
                      child: Text(l10n.reloadButton),
                    ),
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _buildWeekStrip(l10n, theme),
                          const SizedBox(height: 18),
                          Text(
                            formatIndonesianDate(_viewModel.selectedDay),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                            ),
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
                                    l10n,
                                    theme,
                                    MealPlannerViewModel.mealSlots[i],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: colors.secondaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.sync,
                                  size: 18,
                                  color: colors.onSecondaryContainer,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    l10n.plannerAutoSyncInfo,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSecondaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            l10n.plannerCookingNotesTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _noteController,
                            minLines: 3,
                            maxLines: 5,
                            decoration: InputDecoration(
                              hintText: l10n.plannerCookingNotesHint,
                              alignLabelWithHint: true,
                            ),
                            onChanged: _viewModel.updateNote,
                          ),
                        ],
                      ),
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
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.plannerPickerSearchFailed)),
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

  Widget _buildRecipeList(
    BuildContext context,
    List<RecipeModel> recipes,
    String emptyMessage,
  ) {
    final colors = Theme.of(context).colorScheme;
    if (recipes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant),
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
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(l10n.plannerPickerTitle),
      content: SizedBox(
        width: 460,
        height: 460,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              labelColor: colors.primary,
              unselectedLabelColor: colors.onSurfaceVariant,
              indicatorColor: colors.primary,
              tabs: [
                Tab(text: l10n.plannerPickerTabApi),
                Tab(text: l10n.plannerPickerTabFavorites),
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
                          hintText: l10n.plannerPickerSearchHint,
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
                                context,
                                _apiResults,
                                l10n.plannerPickerEmptyApi,
                              ),
                      ),
                    ],
                  ),
                  _loadingFavs
                      ? const Center(child: CircularProgressIndicator())
                      : _buildRecipeList(
                          context,
                          _favorites,
                          l10n.plannerPickerEmptyFavorites,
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
          child: Text(l10n.cancelButton),
        ),
      ],
    );
  }
}
