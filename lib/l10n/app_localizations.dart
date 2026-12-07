import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'ResepKu'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Home-style Indonesian & global recipe inspiration'**
  String get appSubtitle;

  /// No description provided for @navRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get navRecipes;

  /// No description provided for @navFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get navFavorites;

  /// No description provided for @navPlanner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get navPlanner;

  /// No description provided for @navShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get navShopping;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get settingsTitle;

  /// No description provided for @accountInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Info'**
  String get accountInfoTitle;

  /// No description provided for @guestUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Guest Mode'**
  String get guestUserTitle;

  /// No description provided for @guestUserSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to unlock recipe details, favorites, meal planner, and shopping list.'**
  String get guestUserSubtitle;

  /// No description provided for @accountStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get accountStatusLabel;

  /// No description provided for @guestStatusValue.
  ///
  /// In en, this message translates to:
  /// **'Not signed in (Guest)'**
  String get guestStatusValue;

  /// No description provided for @signedInStatusValue.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get signedInStatusValue;

  /// No description provided for @logoutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get logoutButton;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of account?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Your current session will be cleared. You can sign back in anytime.'**
  String get logoutConfirmMessage;

  /// No description provided for @logoutSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Successfully signed out.'**
  String get logoutSuccessMessage;

  /// No description provided for @guestLogoutNotice.
  ///
  /// In en, this message translates to:
  /// **'You are currently in guest mode and not signed in yet.'**
  String get guestLogoutNotice;

  /// No description provided for @languageSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSectionTitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the display language for the app'**
  String get languageSubtitle;

  /// No description provided for @languageIndonesian.
  ///
  /// In en, this message translates to:
  /// **'Indonesian'**
  String get languageIndonesian;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @themeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance Theme'**
  String get themeSectionTitle;

  /// No description provided for @themeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customize light, dark, or system theme'**
  String get themeSubtitle;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @appInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get appInfoTitle;

  /// No description provided for @appInfoDescription.
  ///
  /// In en, this message translates to:
  /// **'ResepKu helps you search recipes, plan weekly meals, and generate automatic shopping lists.'**
  String get appInfoDescription;

  /// No description provided for @appVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersionLabel(String version);

  /// No description provided for @retryButton.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryButton;

  /// No description provided for @reloadButton.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reloadButton;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// No description provided for @addButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addButton;

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// No description provided for @closeButton.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// No description provided for @errorNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please check your network and try again.'**
  String get errorNoInternet;

  /// No description provided for @errorQuotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'API request quota exceeded. Please try again later or use cached recipes.'**
  String get errorQuotaExceeded;

  /// No description provided for @errorEmptyData.
  ///
  /// In en, this message translates to:
  /// **'No data available to display.'**
  String get errorEmptyData;

  /// No description provided for @errorInvalidInput.
  ///
  /// In en, this message translates to:
  /// **'Invalid input. Please check your entry and try again.'**
  String get errorInvalidInput;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search recipes (e.g. rendang, papeda, soto, sushi)…'**
  String get searchHint;

  /// No description provided for @clearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear keywords'**
  String get clearSearchTooltip;

  /// No description provided for @searchButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search recipes'**
  String get searchButtonTooltip;

  /// No description provided for @cuisineOriginLabel.
  ///
  /// In en, this message translates to:
  /// **'Cuisine origin'**
  String get cuisineOriginLabel;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterSnack.
  ///
  /// In en, this message translates to:
  /// **'Light meals'**
  String get filterSnack;

  /// No description provided for @filterMain.
  ///
  /// In en, this message translates to:
  /// **'Main meals'**
  String get filterMain;

  /// No description provided for @filterAllRegions.
  ///
  /// In en, this message translates to:
  /// **'All regions'**
  String get filterAllRegions;

  /// No description provided for @recipeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} recipes'**
  String recipeCount(int count);

  /// No description provided for @recipesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No recipes found. Try another keyword or filter.'**
  String get recipesEmptyMessage;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorite Recipes'**
  String get favoritesTitle;

  /// No description provided for @favoritesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Favorite recipes you save to SQLite will automatically appear here.'**
  String get favoritesEmptyMessage;

  /// No description provided for @ingredientCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredients'**
  String ingredientCount(int count);

  /// No description provided for @viewIngredientsHint.
  ///
  /// In en, this message translates to:
  /// **'View ingredient details'**
  String get viewIngredientsHint;

  /// No description provided for @plannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly Meal Planner'**
  String get plannerTitle;

  /// No description provided for @plannerToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get plannerToday;

  /// No description provided for @plannerPickDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pick a date on calendar'**
  String get plannerPickDateTooltip;

  /// No description provided for @plannerPrevWeekTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get plannerPrevWeekTooltip;

  /// No description provided for @plannerNextWeekTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get plannerNextWeekTooltip;

  /// No description provided for @plannerScheduledCount.
  ///
  /// In en, this message translates to:
  /// **'{count} meals scheduled this week'**
  String plannerScheduledCount(int count);

  /// No description provided for @plannerEmptySlotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to pick a recipe from API or Favorites'**
  String get plannerEmptySlotSubtitle;

  /// No description provided for @plannerChangeMealTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change meal schedule'**
  String get plannerChangeMealTooltip;

  /// No description provided for @plannerRemoveMealTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove meal schedule'**
  String get plannerRemoveMealTooltip;

  /// No description provided for @plannerTodayShoppingButton.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Shopping'**
  String get plannerTodayShoppingButton;

  /// No description provided for @plannerWeekShoppingButton.
  ///
  /// In en, this message translates to:
  /// **'Generate Shopping List from Meal Planner'**
  String get plannerWeekShoppingButton;

  /// No description provided for @plannerCookingNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooking Notes'**
  String get plannerCookingNotesTitle;

  /// No description provided for @plannerCookingNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Example: marinate chicken the night before, prepare fresh coconut milk…'**
  String get plannerCookingNotesHint;

  /// No description provided for @plannerScopeWeek.
  ///
  /// In en, this message translates to:
  /// **'this week\'s Meal Planner'**
  String get plannerScopeWeek;

  /// No description provided for @plannerScopeToday.
  ///
  /// In en, this message translates to:
  /// **'today\'s menu'**
  String get plannerScopeToday;

  /// No description provided for @plannerShoppingAllExist.
  ///
  /// In en, this message translates to:
  /// **'All ingredients from {scope} are already in the Shopping List.'**
  String plannerShoppingAllExist(String scope);

  /// No description provided for @plannerShoppingAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredients from {scope} added to the Shopping List.'**
  String plannerShoppingAdded(int count, String scope);

  /// No description provided for @plannerPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Recipe for Schedule'**
  String get plannerPickerTitle;

  /// No description provided for @plannerPickerTabApi.
  ///
  /// In en, this message translates to:
  /// **'API & Indonesian'**
  String get plannerPickerTabApi;

  /// No description provided for @plannerPickerTabFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorite Recipes'**
  String get plannerPickerTabFavorites;

  /// No description provided for @plannerPickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search API or Indonesian recipes…'**
  String get plannerPickerSearchHint;

  /// No description provided for @plannerPickerSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Recipe search failed. Please try again.'**
  String get plannerPickerSearchFailed;

  /// No description provided for @plannerPickerEmptyApi.
  ///
  /// In en, this message translates to:
  /// **'Recipes not found.'**
  String get plannerPickerEmptyApi;

  /// No description provided for @plannerPickerEmptyFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorite recipes saved in SQLite yet.'**
  String get plannerPickerEmptyFavorites;

  /// No description provided for @shoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic Shopping List'**
  String get shoppingTitle;

  /// No description provided for @shoppingDeleteChecked.
  ///
  /// In en, this message translates to:
  /// **'Delete checked'**
  String get shoppingDeleteChecked;

  /// No description provided for @shoppingClearAllTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get shoppingClearAllTooltip;

  /// No description provided for @shoppingAddIngredient.
  ///
  /// In en, this message translates to:
  /// **'Add Ingredient'**
  String get shoppingAddIngredient;

  /// No description provided for @shoppingEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Shopping list is empty. Extract ingredients automatically from Recipe Detail or Meal Planner, or tap \"Add Ingredient\".'**
  String get shoppingEmptyMessage;

  /// No description provided for @shoppingAddDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Manual Ingredient'**
  String get shoppingAddDialogTitle;

  /// No description provided for @shoppingIngredientNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Ingredient name'**
  String get shoppingIngredientNameLabel;

  /// No description provided for @shoppingIngredientNameHint.
  ///
  /// In en, this message translates to:
  /// **'Example: Cooking oil'**
  String get shoppingIngredientNameHint;

  /// No description provided for @shoppingMeasureLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount / unit (optional)'**
  String get shoppingMeasureLabel;

  /// No description provided for @shoppingMeasureHint.
  ///
  /// In en, this message translates to:
  /// **'Example: 1 liter'**
  String get shoppingMeasureHint;

  /// No description provided for @shoppingClearDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear shopping list?'**
  String get shoppingClearDialogTitle;

  /// No description provided for @shoppingClearDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'All ingredients in the shopping list will be deleted from SQLite.'**
  String get shoppingClearDialogMessage;

  /// No description provided for @shoppingClearAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get shoppingClearAllConfirm;

  /// No description provided for @shoppingAllPurchased.
  ///
  /// In en, this message translates to:
  /// **'All ingredients purchased!'**
  String get shoppingAllPurchased;

  /// No description provided for @shoppingRemainingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredients left to buy'**
  String shoppingRemainingCount(int count);

  /// No description provided for @shoppingCheckedSummary.
  ///
  /// In en, this message translates to:
  /// **'{checked} of {total} items checked'**
  String shoppingCheckedSummary(int checked, int total);

  /// No description provided for @shoppingForRecipe.
  ///
  /// In en, this message translates to:
  /// **'For: {recipes}'**
  String shoppingForRecipe(String recipes);

  /// No description provided for @shoppingDeleteItemTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get shoppingDeleteItemTooltip;

  /// No description provided for @detailIngredientsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ingredients ({count})'**
  String detailIngredientsTitle(int count);

  /// No description provided for @detailAddToShoppingButton.
  ///
  /// In en, this message translates to:
  /// **'+ Add to Shopping List'**
  String get detailAddToShoppingButton;

  /// No description provided for @detailNoIngredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients list is not available yet.'**
  String get detailNoIngredients;

  /// No description provided for @detailStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooking Steps'**
  String get detailStepsTitle;

  /// No description provided for @detailNoInstructions.
  ///
  /// In en, this message translates to:
  /// **'Cooking instructions are not available yet.'**
  String get detailNoInstructions;

  /// No description provided for @detailRemoveFavoriteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get detailRemoveFavoriteTooltip;

  /// No description provided for @detailSaveFavoriteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save to favorites'**
  String get detailSaveFavoriteTooltip;

  /// No description provided for @detailSavedFavoriteLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved in Favorites'**
  String get detailSavedFavoriteLabel;

  /// No description provided for @detailSaveFavoriteLabel.
  ///
  /// In en, this message translates to:
  /// **'Save to Favorites (SQLite)'**
  String get detailSaveFavoriteLabel;

  /// No description provided for @detailScheduleButton.
  ///
  /// In en, this message translates to:
  /// **'Schedule to Meal Planner'**
  String get detailScheduleButton;

  /// No description provided for @detailFavoriteAddedSnack.
  ///
  /// In en, this message translates to:
  /// **'Recipe saved to Favorites (SQLite).'**
  String get detailFavoriteAddedSnack;

  /// No description provided for @detailFavoriteRemovedSnack.
  ///
  /// In en, this message translates to:
  /// **'Recipe removed from Favorites.'**
  String get detailFavoriteRemovedSnack;

  /// No description provided for @detailShoppingAllExistSnack.
  ///
  /// In en, this message translates to:
  /// **'All ingredients from this recipe are already in the Shopping List.'**
  String get detailShoppingAllExistSnack;

  /// No description provided for @detailShoppingAddedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredients added to the Shopping List.'**
  String detailShoppingAddedSnack(int count);

  /// No description provided for @detailScheduleDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule to Meal Planner'**
  String get detailScheduleDialogTitle;

  /// No description provided for @detailPickDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Select Day (Mon – Sun)'**
  String get detailPickDayLabel;

  /// No description provided for @detailOtherDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Other date: {date}'**
  String detailOtherDateLabel(String date);

  /// No description provided for @detailMealTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Meal Time'**
  String get detailMealTimeLabel;

  /// No description provided for @detailSaveScheduleButton.
  ///
  /// In en, this message translates to:
  /// **'Save Schedule'**
  String get detailSaveScheduleButton;

  /// No description provided for @detailScheduledSnack.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for {slot} ({date}).'**
  String detailScheduledSnack(String slot, String date);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
