import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resepku/app/theme.dart';
import 'package:resepku/core/constants/app_colors.dart';
import 'package:resepku/core/utils/recipe_labels.dart';
import 'package:resepku/data/datasources/local/indonesian_recipes_data.dart';
import 'package:resepku/data/datasources/local/recipes_seed_data.dart';
import 'package:resepku/data/models/meal_plan_model.dart';
import 'package:resepku/data/models/recipe_model.dart';
import 'package:resepku/data/models/shopping_item_model.dart';
import 'package:resepku/data/repositories/shopping_list_repository.dart';
import 'package:resepku/l10n/app_localizations.dart';
import 'package:resepku/main.dart';
import 'package:resepku/models/user_model.dart';
import 'package:resepku/presentation/viewmodels/meal_planner_viewmodel.dart';
import 'package:resepku/presentation/viewmodels/shopping_list_viewmodel.dart';
import 'package:resepku/presentation/views/recipe_detail_view.dart';
import 'package:resepku/presentation/widgets/recipe_card.dart';
import 'package:resepku/presentation/widgets/recipe_image.dart';
import 'package:resepku/providers/auth_provider.dart';
import 'package:resepku/providers/locale_provider.dart';
import 'package:resepku/providers/theme_provider.dart';
import 'package:resepku/repositories/auth_repository.dart';
import 'package:resepku/screens/auth_screen.dart';
import 'package:resepku/screens/profile_settings_screen.dart';
import 'package:resepku/widgets/locked_content.dart';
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

  group('Offline SQLite seed recipes & step sanitizer', () {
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

    test('every country has at least 7 recipes including Dessert with clean steps', () {
      final byCountry = <String, List<RecipeModel>>{};
      for (final raw in allSeedRecipes) {
        final model = RecipeModel.fromMap(raw);
        expect(model.name, isNotEmpty);
        expect(model.thumb, startsWith('assets/images/'));
        expect(File(model.thumb).existsSync(), isTrue, reason: 'Missing ${model.thumb}');
        expect(model.ingredients, isNotEmpty);
        for (final item in model.ingredients) {
          expect(item.ingredient, isNotEmpty);
          expect(item.measure, isNotEmpty);
        }
        expect(model.cookingSteps, isNotEmpty);
        for (final step in model.cookingSteps) {
          expect(
            RegExp(r'^(?:step|langkah)\s*\d+', caseSensitive: false)
                .hasMatch(step),
            isFalse,
          );
        }
        byCountry.putIfAbsent(model.area, () => []).add(model);
      }

      expect(
        byCountry.keys,
        containsAll([
          'Indonesian',
          'Japanese',
          'Korean',
          'Italian',
          'Thai',
          'French',
          'Mexican',
        ]),
      );

      for (final entry in byCountry.entries) {
        expect(
          entry.value.length,
          greaterThanOrEqualTo(7),
          reason: '${entry.key} must have at least 7 recipes',
        );
        expect(
          entry.value.any((r) => r.mealType == 'dessert'),
          isTrue,
          reason: '${entry.key} must include Dessert recipes',
        );
      }
    });

    test('RecipeModel.sanitizeSteps removes "step 1" and "langkah 1" labels', () {
      const messy = '''
step 1
Panaskan minyak goreng.
Step 2:
Tumis bawang merah hingga harum.
langkah 3
3. Masukkan garam dan aduk rata.
''';
      final cleaned = RecipeModel.sanitizeSteps(messy);
      expect(cleaned, [
        'Panaskan minyak goreng.',
        'Tumis bawang merah hingga harum.',
        'Masukkan garam dan aduk rata.',
      ]);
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

  group('Autentikasi, Mode Tamu & Sinkronisasi Planner-Belanja', () {
    test('AuthRepository hashes password with random salt', () {
      final saltA = AuthRepository.generateSalt();
      final saltB = AuthRepository.generateSalt();
      expect(saltA, isNot(equals(saltB)));
      final hashA = AuthRepository.hashPassword('rahasia123', saltA);
      final hashB = AuthRepository.hashPassword('rahasia123', saltB);
      expect(hashA, isNot(equals('rahasia123')));
      expect(hashA, isNot(equals(hashB)));
      expect(
        AuthRepository.hashPassword('rahasia123', saltA),
        equals(hashA),
      );
    });

    testWidgets('ResepKuApp starts at AuthScreen and allows Guest entry', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final localeProvider = LocaleProvider(prefs: prefs);
      final themeProvider = ThemeProvider(prefs: prefs);
      final authProvider = AuthProvider(prefs: prefs);

      await tester.pumpWidget(
        ResepKuApp(
          localeProvider: localeProvider,
          themeProvider: themeProvider,
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Initial route is Login / Register screen with Username or Email field
      expect(find.text('Masuk ke ResepKu'), findsOneWidget);
      expect(find.text('Username atau Email'), findsOneWidget);
      expect(find.text('Masuk sebagai Tamu'), findsOneWidget);

      // Switch to Register tab and check form fields & validation
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar Akun ResepKu'), findsOneWidget);
      expect(find.text('Nama Lengkap'), findsOneWidget);
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);

      await tester.ensureVisible(find.text('Daftar Akun'));
      await tester.tap(find.text('Daftar Akun'));
      await tester.pumpAndSettle();

      expect(find.text('Nama wajib diisi.'), findsOneWidget);
      expect(find.text('Username wajib diisi.'), findsOneWidget);
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

      // Check invalid email format validation
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'bukan-email',
      );
      await tester.ensureVisible(find.text('Daftar Akun'));
      await tester.tap(find.text('Daftar Akun'));
      await tester.pumpAndSettle();

      expect(
        find.text('Format email tidak valid (harus mengandung @ dan domain).'),
        findsOneWidget,
      );
    });

    testWidgets('RecipeCard blocks Guest tap and shows warning dialog', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final authProvider = AuthProvider(prefs: prefs)..enterAsGuest();
      final mieAceh = RecipeModel.fromMap(indonesianRecipes.first);

      await tester.pumpWidget(
        ResepKuApp(
          authProvider: authProvider,
          homeOverride: Scaffold(body: RecipeCard(recipe: mieAceh)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mie Aceh Tumis Spesial'));
      await tester.pumpAndSettle();

      expect(find.text('Perlu Masuk Akun'), findsOneWidget);
      expect(find.text('Masuk / Daftar'), findsOneWidget);
    });

    testWidgets('LockedContent blurs and locks content for Guest', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final authProvider = AuthProvider(prefs: prefs)..enterAsGuest();

      await tester.pumpWidget(
        ResepKuApp(
          authProvider: authProvider,
          homeOverride: const Scaffold(
            body: LockedContent(
              locked: true,
              featureName: 'Planner',
              child: Text('Konten Rahasia'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ImageFiltered), findsOneWidget);
      expect(find.text('Fitur Khusus Pengguna Terdaftar'), findsOneWidget);
      expect(find.text('Masuk / Daftar'), findsOneWidget);
    });

    testWidgets('RecipeDetailView hides "+ Tambah ke Daftar Belanja" button', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final authProvider = AuthProvider(prefs: prefs);
      final mieAceh = RecipeModel.fromMap(indonesianRecipes.first);

      await tester.pumpWidget(
        ResepKuApp(
          authProvider: authProvider,
          homeOverride: RecipeDetailView(recipe: mieAceh),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+ Tambah ke Daftar Belanja'), findsNothing);
    });

    test('Planner & Shopping ViewModels start empty without dummy seed', () async {
      final plannerVm = MealPlannerViewModel(userId: null);
      final shoppingVm = ShoppingListViewModel(userId: null);
      await plannerVm.loadWeek();
      await shoppingVm.loadItems();

      expect(plannerVm.allWeekPlans, isEmpty);
      expect(shoppingVm.items, isEmpty);
      plannerVm.dispose();
      shoppingVm.dispose();
    });

    testWidgets(
      'After registering, AuthScreen returns to Login tab and supports username or email login',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final fakeRepo = _FakeAuthRepository();
        final authProvider = AuthProvider(repository: fakeRepo, prefs: prefs);

        await tester.pumpWidget(
          ResepKuApp(
            authProvider: authProvider,
            homeOverride: const AuthScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Go to Register tab
        await tester.tap(find.text('Daftar'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Lengkap'),
          'Budi Santoso',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username'),
          'chef_budi',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'budi@gmail.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kata Sandi'),
          'rahasia123',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Konfirmasi Kata Sandi'),
          'rahasia123',
        );

        await tester.ensureVisible(find.text('Daftar Akun'));
        await tester.tap(find.text('Daftar Akun'));
        await tester.pumpAndSettle();

        // Must stay signed out and return to Login tab
        expect(authProvider.isLoggedIn, isFalse);
        expect(authProvider.hasEnteredApp, isFalse);
        expect(find.text('Masuk ke ResepKu'), findsOneWidget);
        expect(find.text('Username atau Email'), findsOneWidget);

        // Verify login works with username
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username atau Email'),
          'chef_budi',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kata Sandi'),
          'rahasia123',
        );
        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();
        expect(authProvider.isLoggedIn, isTrue);
        expect(authProvider.currentUser?.email, 'budi@gmail.com');

        // Logout and verify login also works with gmail
        await authProvider.logout();
        await tester.pumpAndSettle();
        expect(authProvider.isLoggedIn, isFalse);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username atau Email'),
          'budi@gmail.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kata Sandi'),
          'rahasia123',
        );
        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();
        expect(authProvider.isLoggedIn, isTrue);
        expect(authProvider.currentUser?.username, 'chef_budi');
      },
    );

    test('MealPlanModel.fromJoinedRow keeps plan_meal_type distinct from recipe_meal_type', () {
      final row = <String, dynamic>{
        'plan_id': 42,
        'plan_date': '2026-12-08',
        'plan_meal_type': 'Makan Siang',
        'recipe_meal_type': 'berat',
        'meal_id': 'lokal_rendang',
        'name': 'Rendang Daging',
        'category': 'Hidangan utama',
        'area': 'Indonesian',
        'region': 'Sumatra Barat',
        'island': 'Sumatra',
        'thumb': 'assets/images/rendang.jpg',
        'instructions': '["Masak hingga empuk."]',
        'ingredients_json': '[{"ingredient":"Daging sapi","measure":"500 g"}]',
      };

      final plan = MealPlanModel.fromJoinedRow(row);
      expect(plan.id, 42);
      expect(plan.planDate, '2026-12-08');
      expect(plan.mealType, 'Makan Siang');
      expect(plan.recipe.mealType, 'berat');
      expect(plan.recipe.name, 'Rendang Daging');
    });

    test('ShoppingListViewModel auto-resets when all items are checked', () async {
      final fakeShoppingRepo = _FakeShoppingListRepository();
      final vm = ShoppingListViewModel(
        userId: 1,
        repository: fakeShoppingRepo,
      );
      await vm.loadItems();
      expect(vm.items, hasLength(2));

      // Check first item -> not yet all checked
      final firstReset = await vm.toggleItem(vm.items.first);
      expect(firstReset, isFalse);
      expect(vm.items, hasLength(2));
      expect(vm.checkedCount, 1);

      // Check second (last) item -> auto-resets to 0 items
      final secondReset = await vm.toggleItem(vm.items.last);
      expect(secondReset, isTrue);
      expect(vm.items, isEmpty);
      vm.dispose();
    });
  });
}

class _FakeShoppingListRepository extends ShoppingListRepository {
  final List<ShoppingItemModel> _items = [
    const ShoppingItemModel(
      id: 1,
      namaBahan: 'Bawang merah',
      normalizedName: 'bawang merah',
      jumlah: 4,
      satuan: 'siung',
      isNumeric: true,
      usedInRecipes: 'Siang: Rendang',
      isChecked: false,
    ),
    const ShoppingItemModel(
      id: 2,
      namaBahan: 'Santan kental',
      normalizedName: 'santan kental',
      jumlah: 500,
      satuan: 'ml',
      isNumeric: true,
      usedInRecipes: 'Siang: Rendang',
      isChecked: false,
    ),
  ];

  @override
  Future<List<ShoppingItemModel>> getShoppingList({required int userId}) async =>
      List.unmodifiable(_items);

  @override
  Future<bool> toggleCheck(ShoppingItemModel item, {required int userId}) async {
    final index = _items.indexWhere((element) => element.id == item.id);
    if (index == -1) return false;
    final current = _items[index];
    _items[index] = ShoppingItemModel(
      id: current.id,
      namaBahan: current.namaBahan,
      normalizedName: current.normalizedName,
      jumlah: current.jumlah,
      satuan: current.satuan,
      isNumeric: current.isNumeric,
      usedInRecipes: current.usedInRecipes,
      isChecked: !current.isChecked,
      createdAt: current.createdAt,
    );
    if (_items.isNotEmpty && _items.every((element) => element.isChecked)) {
      _items.clear();
      return true;
    }
    return false;
  }
}

class _FakeAuthRepository extends AuthRepository {
  final List<({UserModel user, String password})> _users = [];

  @override
  Future<UserModel> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final user = UserModel(
      id: _users.length + 1,
      name: name.trim(),
      username: username.trim(),
      email: email.trim().toLowerCase(),
    );
    _users.add((user: user, password: password));
    return user;
  }

  @override
  Future<UserModel> login({
    required String identifier,
    required String password,
  }) async {
    final key = identifier.trim().toLowerCase();
    for (final entry in _users) {
      if ((entry.user.username.toLowerCase() == key ||
              entry.user.email.toLowerCase() == key) &&
          entry.password == password) {
        return entry.user;
      }
    }
    throw const InvalidCredentialsException();
  }
}
