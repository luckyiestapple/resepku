import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../viewmodels/favorites_viewmodel.dart';
import '../widgets/message_state.dart';
import '../widgets/recipe_card.dart';

/// Displays recipes saved to the local SQLite `recipes` table (`is_favorite = 1`).
class FavoritesView extends StatefulWidget {
  const FavoritesView({super.key});

  @override
  State<FavoritesView> createState() => _FavoritesViewState();
}

class _FavoritesViewState extends State<FavoritesView> {
  late final FavoritesViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = FavoritesViewModel()..loadFavorites();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.favoritesTitle,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: _viewModel.loading
              ? const Center(child: CircularProgressIndicator())
              : _viewModel.favorites.isEmpty
              ? MessageState(
                  icon: Icons.favorite_border,
                  message: l10n.favoritesEmptyMessage,
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 760 ? 2 : 1;
                    return Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1080),
                        child: columns == 1
                            ? ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _viewModel.favorites.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, i) =>
                                    RecipeCard(recipe: _viewModel.favorites[i]),
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.all(20),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 16,
                                      mainAxisExtent: 128,
                                    ),
                                itemCount: _viewModel.favorites.length,
                                itemBuilder: (_, i) =>
                                    RecipeCard(recipe: _viewModel.favorites[i]),
                              ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
