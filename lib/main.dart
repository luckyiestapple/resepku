import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart'
    show databaseFactoryFfiWeb;

import 'app/theme.dart';
import 'l10n/app_localizations.dart';
import 'presentation/views/main_navigation_view.dart';
import 'providers/locale_provider.dart';
import 'providers/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;

  final prefs = await SharedPreferences.getInstance();
  final localeProvider = LocaleProvider(prefs: prefs);
  final themeProvider = ThemeProvider(prefs: prefs);
  await Future.wait([localeProvider.load(), themeProvider.load()]);

  runApp(
    ResepKuApp(
      localeProvider: localeProvider,
      themeProvider: themeProvider,
    ),
  );
}

/// Root widget for ResepKu: Recipe Search, Weekly Meal Planner, and Auto Shopping List.
class ResepKuApp extends StatelessWidget {
  const ResepKuApp({
    super.key,
    this.localeProvider,
    this.themeProvider,
    this.homeOverride,
  });

  final LocaleProvider? localeProvider;
  final ThemeProvider? themeProvider;
  final Widget? homeOverride;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LocaleProvider>(
          create: (_) => localeProvider ?? LocaleProvider(),
        ),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => themeProvider ?? ThemeProvider(),
        ),
      ],
      child: Consumer2<LocaleProvider, ThemeProvider>(
        builder: (context, localeState, themeState, _) {
          return MaterialApp(
            onGenerateTitle: (context) =>
                AppLocalizations.of(context)?.appTitle ?? 'ResepKu',
            debugShowCheckedModeBanner: false,
            theme: buildResepKuTheme(),
            darkTheme: buildResepKuDarkTheme(),
            themeMode: themeState.themeMode,
            locale: localeState.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: homeOverride ?? const MainNavigationView(),
          );
        },
      ),
    );
  }
}
