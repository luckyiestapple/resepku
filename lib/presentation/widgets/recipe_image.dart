import 'package:flutter/material.dart';

import '../../data/datasources/local/indonesian_recipes_data.dart';

/// Displays a recipe photo from bundled local assets, falling back gracefully
/// to [recipeId] lookup and an offline icon placeholder without external HTTP calls.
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

  Widget _placeholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      color: colors.primaryContainer.withValues(alpha: 0.45),
      child: Icon(
        Icons.restaurant,
        size: placeholderIconSize,
        color: colors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = _resolveSource();
    if (source.isEmpty || !source.startsWith('assets/')) {
      return _placeholder(context);
    }

    return Image.asset(
      source,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _placeholder(context),
    );
  }
}
