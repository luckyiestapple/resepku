import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../data/datasources/local/indonesian_recipes_data.dart';

/// Displays a recipe photo from bundled local assets or network URLs,
/// falling back gracefully to [recipeId] lookup and a soft icon placeholder.
class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    required this.url,
    this.recipeId,
    this.width,
    this.height,
    this.placeholderIconSize = 36,
  });

  final String url;
  final String? recipeId;
  final double? width;
  final double? height;
  final double placeholderIconSize;

  String _resolveSource() {
    final trimmed = url.trim();
    if (trimmed.isNotEmpty) return trimmed;
    if (recipeId == null) return '';
    for (final recipe in indonesianRecipes) {
      if (recipe['id'] == recipeId) {
        return (recipe['thumb'] as String? ?? '').trim();
      }
    }
    return '';
  }

  Widget _placeholder() => Container(
    width: width,
    height: height,
    color: AppColors.softHighlight,
    child: Icon(
      Icons.restaurant,
      size: placeholderIconSize,
      color: AppColors.primaryTerracotta,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final source = _resolveSource();
    if (source.isEmpty) return _placeholder();

    if (source.startsWith('assets/')) {
      return Image.asset(
        source,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }

    return Image.network(
      source,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }
}
