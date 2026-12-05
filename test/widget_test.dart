import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resepku/app/theme.dart';
import 'package:resepku/core/constants/app_colors.dart';
import 'package:resepku/core/utils/recipe_labels.dart';
import 'package:resepku/data/datasources/local/indonesian_recipes_data.dart';
import 'package:resepku/data/datasources/remote/meal_api_service.dart';
import 'package:resepku/data/models/recipe_model.dart';
import 'package:resepku/presentation/widgets/recipe_card.dart';
import 'package:resepku/presentation/widgets/recipe_image.dart';

void main() {
  group('Warm Soft Tone theme & colors', () {
    test('matches requested Cookpad-inspired palette hex values', () {
      expect(AppColors.background, const Color(0xFFFAF7F2));
      expect(AppColors.cardSurface, const Color(0xFFF4EFE6));
      expect(AppColors.border, const Color(0xFFE8E0D5));
      expect(AppColors.primaryTerracotta, const Color(0xFFD97757));
      expect(AppColors.accentSage, const Color(0xFF8FA893));
      expect(AppColors.textPrimary, const Color(0xFF332D29));

      final theme = buildResepKuTheme();
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.cardTheme.color, AppColors.cardSurface);
      expect(theme.cardTheme.elevation, 0);
    });
  });

  group('recipe_labels', () {
    test('translates area and category labels to Indonesian', () {
      expect(areaLabel('Indonesian'), 'Indonesia');
      expect(areaLabel('Japanese'), 'Jepang');
      expect(areaLabel('Turkish'), 'Turki');
      expect(categoryLabel('Seafood'), 'Hidangan laut');
      expect(categoryLabel('CustomCategory'), 'CustomCategory');
    });

    test('computes mondayOfWeek and formats week range', () {
      final wednesday = DateTime(2026, 12, 2);
      final monday = mondayOfWeek(wednesday);
      expect(monday, DateTime(2026, 11, 30));
      expect(dateKey(monday), '2026-11-30');
      expect(formatWeekRange(monday), '30 Nov – 6 Des 2026');
    });
  });

  group('Indonesian recipes & MealApiService', () {
    test('covers Sabang to Merauke with valid assets and ingredients', () {
      expect(indonesianRecipes, hasLength(28));
      final islands = <String>{};
      for (final raw in indonesianRecipes) {
        final model = RecipeModel.fromMap(raw);
        expect(model.thumb, startsWith('assets/images/'));
        expect(model.thumb, endsWith('.jpg'));
        expect(model.region, isNotEmpty);
        expect(model.island, isNotEmpty);
        expect(model.ingredients, isNotEmpty);
        islands.add(model.island);
      }
      expect(
        islands,
        containsAll([
          'Sumatra',
          'Jawa',
          'Bali & Nusa Tenggara',
          'Kalimantan',
          'Sulawesi',
          'Papua & Maluku',
        ]),
      );
    });

    test('browseMeals filters Indonesian recipes by island and query', () async {
      final papua = await MealApiService.browseMeals(island: 'Papua & Maluku');
      expect(papua.any((r) => r.id == 'lokal_papeda'), isTrue);

      final aceh = await MealApiService.browseMeals(
        query: 'Aceh',
        area: 'Indonesian',
      );
      expect(aceh.any((r) => r.id == 'lokal_mie_aceh'), isTrue);
    });
  });

  group('RecipeImage and RecipeCard widgets', () {
    testWidgets('RecipeImage resolves asset from recipeId when url is empty', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildResepKuTheme(),
          home: const Scaffold(
            body: RecipeImage(
              url: '',
              recipeId: 'lokal_nasi_goreng',
              width: 100,
              height: 100,
            ),
          ),
        ),
      );
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('RecipeImage shows fallback icon when url and id are empty', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildResepKuTheme(),
          home: const Scaffold(
            body: RecipeImage(url: '', width: 100, height: 100),
          ),
        ),
      );
      expect(find.byIcon(Icons.restaurant), findsOneWidget);
    });

    testWidgets('RecipeCard renders regional recipe name, origin, and count', (
      tester,
    ) async {
      final mieAceh = RecipeModel.fromMap(indonesianRecipes.first);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildResepKuTheme(),
          home: Scaffold(body: RecipeCard(recipe: mieAceh)),
        ),
      );
      expect(find.text('Mie Aceh Tumis Spesial'), findsOneWidget);
      expect(find.text('Indonesia (Aceh) • Hidangan utama'), findsOneWidget);
      expect(find.text('9 bahan'), findsOneWidget);
    });
  });
}
