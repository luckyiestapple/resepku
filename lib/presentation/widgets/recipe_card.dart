import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/recipe_labels.dart';
import '../../data/models/recipe_model.dart';
import '../views/recipe_detail_view.dart';
import 'recipe_image.dart';

/// Cookpad-inspired oatmeal recipe summary card (`#F4EFE6`) with crisp `#E8E0D5` border.
class RecipeCard extends StatelessWidget {
  const RecipeCard({super.key, required this.recipe});

  final RecipeModel recipe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final area = areaLabel(recipe.area);
    final origin = recipe.region.isNotEmpty ? '$area (${recipe.region})' : area;
    final category = categoryLabel(recipe.category);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RecipeDetailView(recipe: recipe)),
        ),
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
                              color: AppColors.textPrimary,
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
                              color: AppColors.textSecondary,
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
                          color: AppColors.accentSage.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          recipe.ingredients.isEmpty
                              ? 'Lihat detail bahan'
                              : '${recipe.ingredients.length} bahan',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: const Color(0xFF425B47),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 10),
                child: Icon(
                  Icons.chevron_right,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
