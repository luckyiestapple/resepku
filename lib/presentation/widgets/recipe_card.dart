import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/recipe_labels.dart';
import '../../data/models/recipe_model.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/locked_content.dart';
import '../views/recipe_detail_view.dart';
import 'recipe_image.dart';

/// Theme-adaptive recipe summary card that blocks Guest access to details.
class RecipeCard extends StatelessWidget {
  const RecipeCard({super.key, required this.recipe});

  final RecipeModel recipe;

  AuthProvider? _maybeAuth(BuildContext context) {
    try {
      return Provider.of<AuthProvider>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final area = areaLabel(recipe.area);
    final origin = recipe.region.isNotEmpty ? '$area (${recipe.region})' : area;
    final category = categoryLabel(recipe.category);

    final badgeText = recipe.ingredients.isEmpty
        ? (l10n?.viewIngredientsHint ?? 'Lihat detail bahan')
        : (l10n?.ingredientCount(recipe.ingredients.length) ??
              '${recipe.ingredients.length} bahan');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          final auth = _maybeAuth(context);
          if (auth != null && auth.isGuest) {
            showGuestBlockedDialog(context);
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => RecipeDetailView(recipe: recipe)),
          );
        },
        child: SizedBox(
          height: 126,
          child: Row(
            children: [
              RecipeImage(
                url: recipe.thumb,
                recipeId: recipe.id,
                width: 124,
                height: 126,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recipe.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$origin • $category',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Icon(
                  Icons.chevron_right,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
