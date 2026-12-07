import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resepku/app/theme.dart';
import 'package:resepku/core/constants/app_colors.dart';
import 'package:resepku/core/utils/recipe_labels.dart';
import 'package:resepku/data/datasources/local/indonesian_recipes_data.dart';
import 'package:resepku/data/datasources/remote/meal_api_service.dart';
import 'package:resepku/data/models/recipe_model.dart';
import 'package:resepku/l10n/app_localizations.dart';
import 'package:resepku/main.dart';
import 'package:resepku/presentation/widgets/recipe_card.dart';
import 'package:resepku/presentation/widgets/recipe_image.dart';
import 'package:resepku/providers/locale_provider.dart';
import 'package:resepku/providers/theme_provider.dart';
import 'package:resepku/screens/profile_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  group('Fondasi: ThemeProvider, LocaleProvider & ProfileSettingsScreen', () {
    test('ThemeProvider persists theme mode in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final provider = ThemeProvider(prefs: prefs);
      await provider.load();
      expect(provider.themeMode, ThemeMode.system);

      await provider.setThemeMode(ThemeMode.dark);
      expect(provider.themeMode, ThemeMode.dark);
      expect(prefs.getString(ThemeProvider.storageKey), 'dark');

      final reloaded = ThemeProvider(prefs: prefs);
      await reloaded.load();
      expect(reloaded.themeMode, ThemeMode.dark);
    });

    test('LocaleProvider persists supported locale in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final provider = LocaleProvider(prefs: prefs);
      await provider.load();
      expect(provider.locale, const Locale('id'));

      await provider.setLocale(const Locale('en'));
      expect(provider.locale, const Locale('en'));
      expect(prefs.getString(LocaleProvider.storageKey), 'en');

      // Unsupported locale should be ignored
      await provider.setLocale(const Locale('fr'));
      expect(provider.locale, const Locale('en'));
    });

    test('buildResepKuDarkTheme uses dark brightness and legible contrast', () {
      final dark = buildResepKuDarkTheme();
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, AppColors.darkBackground);
      expect(dark.colorScheme.onSurface, AppColors.darkTextPrimary);
    });

    testWidgets('ProfileSettingsScreen switches language and theme mode', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final localeProvider = LocaleProvider(prefs: prefs);
      final themeProvider = ThemeProvider(prefs: prefs);

      await tester.pumpWidget(
        ResepKuApp(
          localeProvider: localeProvider,
          themeProvider: themeProvider,
          homeOverride: const ProfileSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Default Indonesian
      expect(find.text('Profil & Pengaturan'), findsOneWidget);
      expect(find.text('Bahasa Inggris'), findsOneWidget);

      // Switch language to English
      await tester.ensureVisible(find.text('Bahasa Inggris'));
      await tester.tap(find.text('Bahasa Inggris'));
      await tester.pumpAndSettle();
      expect(find.text('Profile & Settings'), findsOneWidget);
      expect(localeProvider.locale, const Locale('en'));

      // Switch theme to Dark
      await tester.ensureVisible(find.text('Dark'));
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(themeProvider.themeMode, ThemeMode.dark);
    });

    testWidgets('BottomNavigationBar renders 5 localized tabs in id and en', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final localeProvider = LocaleProvider(prefs: prefs);
      final themeProvider = ThemeProvider(prefs: prefs);

      await tester.pumpWidget(
        ResepKuApp(
          localeProvider: localeProvider,
          themeProvider: themeProvider,
          homeOverride: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context)!;
              return Scaffold(
                bottomNavigationBar: BottomNavigationBar(
                  items: [
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.search),
                      label: l10n.navRecipes,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.favorite_border),
                      label: l10n.navFavorites,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: l10n.navPlanner,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.shopping_basket_outlined),
                      label: l10n.navShopping,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.person_outline),
                      label: l10n.navProfile,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resep'), findsOneWidget);
      expect(find.text('Favorit'), findsOneWidget);
      expect(find.text('Planner'), findsOneWidget);
      expect(find.text('Belanja'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      await localeProvider.setLocale(const Locale('en'));
      await tester.pumpAndSettle();

      expect(find.text('Recipes'), findsOneWidget);
      expect(find.text('Favorites'), findsOneWidget);
      expect(find.text('Planner'), findsOneWidget);
      expect(find.text('Shopping'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });
  });
}
