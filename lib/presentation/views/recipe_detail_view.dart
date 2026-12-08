import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/recipe_labels.dart';
import '../../data/models/recipe_model.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/locked_content.dart';
import '../viewmodels/meal_planner_viewmodel.dart';
import '../viewmodels/recipe_detail_viewmodel.dart';
import '../widgets/recipe_image.dart';

/// Theme-adaptive Recipe Detail View showing photo, metadata, ingredients,
/// cooking steps, and actions for Favorites & Meal Planner.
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
    _viewModel = RecipeDetailViewModel(
      initialRecipe: widget.recipe,
      userId: context.read<AuthProvider>().currentUserId,
    )..initialize();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewModel.setUserId(context.watch<AuthProvider>().currentUserId);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _handleToggleFavorite() async {
    final auth = context.read<AuthProvider>();
    if (auth.isGuest) {
      await showGuestBlockedDialog(context);
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final saved = await _viewModel.toggleFavorite();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? l10n.detailFavoriteAddedSnack
              : l10n.detailFavoriteRemovedSnack,
        ),
      ),
    );
  }

  Future<void> _handleScheduleMealPlan() async {
    final auth = context.read<AuthProvider>();
    if (auth.isGuest) {
      await showGuestBlockedDialog(context);
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    var selectedDate = dateOnly(DateTime.now());
    var selectedSlot = MealPlannerViewModel.mealSlots[1];
    final weekStart = mondayOfWeek(selectedDate);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.detailScheduleDialogTitle),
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
                Text(
                  l10n.detailPickDayLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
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
                      l10n.detailOtherDateLabel(
                        formatIndonesianDate(selectedDate),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.detailMealTimeLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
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
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.detailSaveScheduleButton),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    try {
      await _viewModel.scheduleToMealPlan(selectedDate, selectedSlot);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.detailScheduledSnack(
              selectedSlot,
              formatIndonesianDate(selectedDate),
            ),
          ),
        ),
      );
    } catch (e, st) {
      debugPrint('RecipeDetailView._handleScheduleMealPlan failed: $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menjadwalkan menu: $e')),
      );
    }
  }

  Widget _buildHeaderMeta(ThemeData theme, RecipeModel recipe) {
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          recipe.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: colors.onSurface,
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
            _SoftTag(icon: Icons.public, label: areaLabel(recipe.area)),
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

  Widget _buildIngredientsSection(
    AppLocalizations l10n,
    ThemeData theme,
    RecipeModel recipe,
  ) {
    final colors = theme.colorScheme;
    final ingredients = recipe.ingredients;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.detailIngredientsTitle(ingredients.length),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.onSurface,
          ),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.detailNoIngredients),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < ingredients.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.circle,
                      size: 8,
                      color: colors.primary,
                    ),
                    title: Text(
                      ingredients[i].ingredient,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Text(
                      ingredients[i].measure,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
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

  Widget _buildStepsSection(
    AppLocalizations l10n,
    ThemeData theme,
    RecipeModel recipe,
  ) {
    final colors = theme.colorScheme;
    final steps = recipe.cookingSteps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.detailStepsTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.onSurface,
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.detailNoInstructions),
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
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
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
                            style: TextStyle(
                              color: colors.onSurface,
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
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final auth = context.watch<AuthProvider>();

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
              if (!auth.isGuest)
                IconButton(
                  tooltip: _viewModel.isFavorite
                      ? l10n.detailRemoveFavoriteTooltip
                      : l10n.detailSaveFavoriteTooltip,
                  onPressed: _handleToggleFavorite,
                  icon: Icon(
                    _viewModel.isFavorite
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: _viewModel.isFavorite
                        ? colors.primary
                        : colors.onSurface,
                  ),
                ),
            ],
          ),
          body: LockedContent(
            locked: auth.isGuest,
            child: LayoutBuilder(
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
                                        l10n,
                                        theme,
                                        recipe,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      flex: 6,
                                      child: _buildStepsSection(
                                        l10n,
                                        theme,
                                        recipe,
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildIngredientsSection(
                                      l10n,
                                      theme,
                                      recipe,
                                    ),
                                    const SizedBox(height: 24),
                                    _buildStepsSection(l10n, theme, recipe),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          bottomNavigationBar: auth.isGuest
              ? null
              : Container(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    border: Border(top: BorderSide(color: colors.outline)),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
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
                                      ? colors.primary
                                      : colors.onSurface,
                                ),
                                label: Text(
                                  _viewModel.isFavorite
                                      ? l10n.detailSavedFavoriteLabel
                                      : l10n.detailSaveFavoriteLabel,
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
                                label: Text(
                                  l10n.detailScheduleButton,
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
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: sageTone
            ? colors.secondaryContainer
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: sageTone ? colors.onSecondaryContainer : colors.primary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: sageTone ? colors.onSecondaryContainer : colors.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
