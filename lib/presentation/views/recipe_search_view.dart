import 'package:flutter/material.dart';

import '../../core/utils/recipe_labels.dart';
import '../../l10n/app_localizations.dart';
import '../viewmodels/recipe_search_viewmodel.dart';
import '../widgets/message_state.dart';
import '../widgets/recipe_card.dart';

/// Home screen for searching Indonesian Sabang–Merauke dishes and
/// international recipes from the external API.
class RecipeSearchView extends StatefulWidget {
  const RecipeSearchView({super.key});

  @override
  State<RecipeSearchView> createState() => _RecipeSearchViewState();
}

class _RecipeSearchViewState extends State<RecipeSearchView> {
  final _searchController = TextEditingController();
  late final RecipeSearchViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = RecipeSearchViewModel()..initialize();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.appTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
                Text(
                  l10n.appSubtitle,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 720;
                        final searchBar = SearchBar(
                          controller: _searchController,
                          elevation: const WidgetStatePropertyAll(0),
                          backgroundColor: WidgetStatePropertyAll(
                            colors.surfaceContainerHighest,
                          ),
                          side: WidgetStatePropertyAll(
                            BorderSide(color: colors.outline),
                          ),
                          hintText: l10n.searchHint,
                          leading: Icon(Icons.search, color: colors.primary),
                          trailing: [
                            if (_searchController.text.isNotEmpty)
                              IconButton(
                                tooltip: l10n.clearSearchTooltip,
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _searchController.clear();
                                  _viewModel.search('');
                                },
                              ),
                            IconButton(
                              tooltip: l10n.searchButtonTooltip,
                              icon: const Icon(Icons.arrow_forward),
                              onPressed: () =>
                                  _viewModel.search(_searchController.text),
                            ),
                          ],
                          onChanged: _viewModel.onQueryChanged,
                          onSubmitted: _viewModel.search,
                        );

                        final areaDropdown = DropdownButtonFormField<String>(
                          initialValue: _viewModel.selectedArea,
                          decoration: InputDecoration(
                            labelText: l10n.cuisineOriginLabel,
                            prefixIcon: Icon(
                              Icons.public,
                              color: colors.primary,
                            ),
                            isDense: true,
                          ),
                          items: _viewModel.areas
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item['area'],
                                  child: Text(
                                    item['country'] ?? item['area']!,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) _viewModel.selectArea(value);
                          },
                        );

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isWide)
                              Row(
                                children: [
                                  Expanded(flex: 3, child: searchBar),
                                  const SizedBox(width: 12),
                                  Expanded(flex: 2, child: areaDropdown),
                                ],
                              )
                            else ...[
                              searchBar,
                              const SizedBox(height: 10),
                              areaDropdown,
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      for (final option in {
                                        'semua': l10n.filterAll,
                                        'berat': l10n.filterMain,
                                        'ringan': l10n.filterSnack,
                                        'dessert': l10n.filterDessert,
                                      }.entries)
                                        ChoiceChip(
                                          label: Text(option.value),
                                          selected:
                                              _viewModel.mealType == option.key,
                                          onSelected: (_) => _viewModel
                                              .selectMealType(option.key),
                                        ),
                                    ],
                                  ),
                                ),
                                if (!_viewModel.loading &&
                                    _viewModel.error == null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: colors.outline),
                                    ),
                                    child: Text(
                                      l10n.recipeCount(_viewModel.recipes.length),
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                            if (_viewModel.showIslandFilters) ...[
                              const SizedBox(height: 8),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final island
                                        in indonesianIslandFilters)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8,
                                        ),
                                        child: FilterChip(
                                          label: Text(
                                            island == 'semua'
                                                ? l10n.filterAllRegions
                                                : island,
                                          ),
                                          selected:
                                              _viewModel.selectedIsland ==
                                              island,
                                          onSelected: (_) =>
                                              _viewModel.selectIsland(island),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: _viewModel.loading
                        ? const Center(child: CircularProgressIndicator())
                        : _viewModel.error != null
                        ? MessageState(
                            icon: Icons.wifi_off,
                            message: _viewModel.error!,
                            action: TextButton(
                              onPressed: () =>
                                  _viewModel.search(_searchController.text),
                              child: Text(l10n.retryButton),
                            ),
                          )
                        : _viewModel.recipes.isEmpty
                        ? MessageState(
                            icon: Icons.restaurant,
                            message: l10n.recipesEmptyMessage,
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final columns = width >= 980
                                  ? 3
                                  : width >= 640
                                  ? 2
                                  : 1;
                              if (columns == 1) {
                                return ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    4,
                                    16,
                                    24,
                                  ),
                                  itemCount: _viewModel.recipes.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (_, index) => RecipeCard(
                                    recipe: _viewModel.recipes[index],
                                  ),
                                );
                              }
                              return GridView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  6,
                                  16,
                                  24,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 14,
                                      mainAxisExtent: 128,
                                    ),
                                itemCount: _viewModel.recipes.length,
                                itemBuilder: (_, index) => RecipeCard(
                                  recipe: _viewModel.recipes[index],
                                ),
                              );
                            },
                          ),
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
