import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../screens/profile_settings_screen.dart';
import '../../widgets/locked_content.dart';
import 'favorites_view.dart';
import 'meal_planner_view.dart';
import 'recipe_search_view.dart';
import 'shopping_list_view.dart';

/// Adaptive navigation shell switching between mobile [BottomNavigationBar]
/// and desktop/web [NavigationRail] with 5 tabs:
/// Recipes, Favorites, Planner, Shopping, and Profile.
class MainNavigationView extends StatefulWidget {
  const MainNavigationView({super.key});

  @override
  State<MainNavigationView> createState() => _MainNavigationViewState();
}

class _MainNavigationViewState extends State<MainNavigationView> {
  int _index = 0;

  static const _pages = [
    RecipeSearchView(),
    FavoritesView(),
    MealPlannerView(),
    ShoppingListView(),
    ProfileSettingsScreen(),
  ];

  void _onSelectTab(int index, AppLocalizations l10n, AuthProvider auth) {
    if (auth.isGuest && (index == 1 || index == 2 || index == 3)) {
      final featureName = switch (index) {
        1 => l10n.navFavorites,
        2 => l10n.navPlanner,
        3 => l10n.navShopping,
        _ => '',
      };
      showGuestBlockedDialog(context, featureName: featureName);
      return;
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    final safeIndex = (auth.isGuest && (_index == 1 || _index == 2 || _index == 3))
        ? 0
        : _index;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: safeIndex,
              labelType: NavigationRailLabelType.all,
              backgroundColor: colors.surfaceContainerHighest,
              indicatorColor: colors.primaryContainer,
              onDestinationSelected: (index) =>
                  _onSelectTab(index, l10n, auth),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: colors.primary,
                      child: Icon(
                        Icons.restaurant_menu,
                        color: colors.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.appTitle,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(Icons.search),
                  label: Text(l10n.navRecipes),
                ),
                NavigationRailDestination(
                  icon: Icon(
                    auth.isGuest ? Icons.lock_outline : Icons.favorite_border,
                  ),
                  selectedIcon: const Icon(Icons.favorite),
                  label: Text(l10n.navFavorites),
                ),
                NavigationRailDestination(
                  icon: Icon(
                    auth.isGuest
                        ? Icons.lock_outline
                        : Icons.calendar_month_outlined,
                  ),
                  selectedIcon: const Icon(Icons.calendar_month),
                  label: Text(l10n.navPlanner),
                ),
                NavigationRailDestination(
                  icon: Icon(
                    auth.isGuest
                        ? Icons.lock_outline
                        : Icons.shopping_basket_outlined,
                  ),
                  selectedIcon: const Icon(Icons.shopping_basket),
                  label: Text(l10n.navShopping),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.person_outline),
                  selectedIcon: const Icon(Icons.person),
                  label: Text(l10n.navProfile),
                ),
              ],
            ),
            VerticalDivider(width: 1, color: colors.outline),
            Expanded(
              child: IndexedStack(index: safeIndex, children: _pages),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: safeIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outline)),
        ),
        child: BottomNavigationBar(
          currentIndex: safeIndex,
          onTap: (index) => _onSelectTab(index, l10n, auth),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.search),
              label: l10n.navRecipes,
            ),
            BottomNavigationBarItem(
              icon: Icon(
                auth.isGuest ? Icons.lock_outline : Icons.favorite_border,
              ),
              activeIcon: const Icon(Icons.favorite),
              label: l10n.navFavorites,
            ),
            BottomNavigationBarItem(
              icon: Icon(
                auth.isGuest
                    ? Icons.lock_outline
                    : Icons.calendar_month_outlined,
              ),
              activeIcon: const Icon(Icons.calendar_month),
              label: l10n.navPlanner,
            ),
            BottomNavigationBarItem(
              icon: Icon(
                auth.isGuest
                    ? Icons.lock_outline
                    : Icons.shopping_basket_outlined,
              ),
              activeIcon: const Icon(Icons.shopping_basket),
              label: l10n.navShopping,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline),
              activeIcon: const Icon(Icons.person),
              label: l10n.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}
