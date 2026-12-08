// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ResepKu';

  @override
  String get appSubtitle => 'Home-style Indonesian & global recipe inspiration';

  @override
  String get navRecipes => 'Recipes';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navPlanner => 'Planner';

  @override
  String get navShopping => 'Shopping';

  @override
  String get navProfile => 'Profile';

  @override
  String get settingsTitle => 'Profile & Settings';

  @override
  String get accountInfoTitle => 'Account Info';

  @override
  String get guestUserTitle => 'Guest Mode';

  @override
  String get guestUserSubtitle =>
      'Sign in to unlock recipe details, favorites, meal planner, and shopping list.';

  @override
  String get accountStatusLabel => 'Status';

  @override
  String get guestStatusValue => 'Not signed in (Guest)';

  @override
  String get signedInStatusValue => 'Signed in';

  @override
  String get logoutButton => 'Sign Out';

  @override
  String get logoutConfirmTitle => 'Sign out of account?';

  @override
  String get logoutConfirmMessage =>
      'Your current session will be cleared. You can sign back in anytime.';

  @override
  String get logoutSuccessMessage => 'Successfully signed out.';

  @override
  String get guestLogoutNotice =>
      'You are currently in guest mode and not signed in yet.';

  @override
  String get languageSectionTitle => 'Language';

  @override
  String get languageSubtitle => 'Choose the display language for the app';

  @override
  String get languageIndonesian => 'Indonesian';

  @override
  String get languageEnglish => 'English';

  @override
  String get themeSectionTitle => 'Appearance Theme';

  @override
  String get themeSubtitle => 'Customize light, dark, or system theme';

  @override
  String get themeSystem => 'Follow System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get appInfoTitle => 'About App';

  @override
  String get appInfoDescription =>
      'ResepKu helps you search recipes, plan weekly meals, and generate automatic shopping lists.';

  @override
  String appVersionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get retryButton => 'Try again';

  @override
  String get reloadButton => 'Reload';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get saveButton => 'Save';

  @override
  String get addButton => 'Add';

  @override
  String get deleteButton => 'Delete';

  @override
  String get closeButton => 'Close';

  @override
  String get errorNoInternet =>
      'No internet connection. Please check your network and try again.';

  @override
  String get errorQuotaExceeded =>
      'API request quota exceeded. Please try again later or use cached recipes.';

  @override
  String get errorEmptyData => 'No data available to display.';

  @override
  String get errorInvalidInput =>
      'Invalid input. Please check your entry and try again.';

  @override
  String get searchHint =>
      'Search recipes (e.g. rendang, papeda, soto, sushi)…';

  @override
  String get clearSearchTooltip => 'Clear keywords';

  @override
  String get searchButtonTooltip => 'Search recipes';

  @override
  String get cuisineOriginLabel => 'Cuisine origin';

  @override
  String get filterAll => 'All';

  @override
  String get filterMain => 'Main meals';

  @override
  String get filterSnack => 'Snacks';

  @override
  String get filterDessert => 'Dessert';

  @override
  String get filterAllRegions => 'All regions';

  @override
  String recipeCount(int count) {
    return '$count recipes';
  }

  @override
  String get recipesEmptyMessage =>
      'No recipes found. Try another keyword or filter.';

  @override
  String get favoritesTitle => 'Favorite Recipes';

  @override
  String get favoritesEmptyMessage =>
      'Favorite recipes you save to SQLite will automatically appear here.';

  @override
  String ingredientCount(int count) {
    return '$count ingredients';
  }

  @override
  String get viewIngredientsHint => 'View ingredient details';

  @override
  String get plannerTitle => 'Weekly Meal Planner';

  @override
  String get plannerToday => 'Today';

  @override
  String get plannerPickDateTooltip => 'Pick a date on calendar';

  @override
  String get plannerPrevWeekTooltip => 'Previous week';

  @override
  String get plannerNextWeekTooltip => 'Next week';

  @override
  String plannerScheduledCount(int count) {
    return '$count meals scheduled this week';
  }

  @override
  String get plannerEmptySlotSubtitle =>
      'Tap to pick a recipe from Catalog or Favorites';

  @override
  String get plannerChangeMealTooltip => 'Change meal schedule';

  @override
  String get plannerRemoveMealTooltip => 'Remove meal schedule';

  @override
  String get plannerTodayShoppingButton => 'Today\'s Shopping';

  @override
  String get plannerWeekShoppingButton =>
      'Generate Shopping List from Meal Planner';

  @override
  String get plannerCookingNotesTitle => 'Cooking Notes';

  @override
  String get plannerCookingNotesHint =>
      'Example: marinate chicken the night before, prepare fresh coconut milk…';

  @override
  String get plannerScopeWeek => 'this week\'s Meal Planner';

  @override
  String get plannerScopeToday => 'today\'s menu';

  @override
  String plannerShoppingAllExist(String scope) {
    return 'All ingredients from $scope are already in the Shopping List.';
  }

  @override
  String plannerShoppingAdded(int count, String scope) {
    return '$count ingredients from $scope added to the Shopping List.';
  }

  @override
  String get plannerPickerTitle => 'Choose Recipe for Schedule';

  @override
  String get plannerPickerTabApi => 'Recipe Catalog';

  @override
  String get plannerPickerTabFavorites => 'Favorite Recipes';

  @override
  String get plannerPickerSearchHint => 'Search local SQLite recipes…';

  @override
  String get plannerPickerSearchFailed =>
      'Recipe search failed. Please try again.';

  @override
  String get plannerPickerEmptyApi => 'Recipes not found.';

  @override
  String get plannerPickerEmptyFavorites =>
      'No favorite recipes saved in SQLite yet.';

  @override
  String get shoppingTitle => 'Automatic Shopping List';

  @override
  String get shoppingDeleteChecked => 'Delete checked';

  @override
  String get shoppingClearAllTooltip => 'Clear all';

  @override
  String get shoppingAddIngredient => 'Add Ingredient';

  @override
  String get shoppingEmptyMessage =>
      'Your shopping list is empty. Schedule a recipe in the Meal Planner to generate ingredients automatically, or tap \"Add Ingredient\".';

  @override
  String get shoppingAddDialogTitle => 'Add Manual Ingredient';

  @override
  String get shoppingIngredientNameLabel => 'Ingredient name';

  @override
  String get shoppingIngredientNameHint => 'Example: Cooking oil';

  @override
  String get shoppingMeasureLabel => 'Amount / unit (optional)';

  @override
  String get shoppingMeasureHint => 'Example: 1 liter';

  @override
  String get shoppingClearDialogTitle => 'Clear shopping list?';

  @override
  String get shoppingClearDialogMessage =>
      'All ingredients in the shopping list will be deleted from SQLite.';

  @override
  String get shoppingClearAllConfirm => 'Delete all';

  @override
  String get shoppingAllPurchased => 'All ingredients purchased!';

  @override
  String shoppingRemainingCount(int count) {
    return '$count ingredients left to buy';
  }

  @override
  String shoppingCheckedSummary(int checked, int total) {
    return '$checked of $total items checked';
  }

  @override
  String shoppingForRecipe(String recipes) {
    return 'For: $recipes';
  }

  @override
  String get shoppingDeleteItemTooltip => 'Delete item';

  @override
  String get shoppingAutoResetSnack =>
      'All ingredients purchased, shopping list automatically reset.';

  @override
  String detailIngredientsTitle(int count) {
    return 'Ingredients ($count)';
  }

  @override
  String get detailAddToShoppingButton => '+ Add to Shopping List';

  @override
  String get detailNoIngredients => 'Ingredients list is not available yet.';

  @override
  String get detailStepsTitle => 'Cooking Steps';

  @override
  String get detailNoInstructions =>
      'Cooking instructions are not available yet.';

  @override
  String get detailRemoveFavoriteTooltip => 'Remove from favorites';

  @override
  String get detailSaveFavoriteTooltip => 'Save to favorites';

  @override
  String get detailSavedFavoriteLabel => 'Saved in Favorites';

  @override
  String get detailSaveFavoriteLabel => 'Save to Favorites (SQLite)';

  @override
  String get detailScheduleButton => 'Schedule to Meal Planner';

  @override
  String get detailFavoriteAddedSnack => 'Recipe saved to Favorites (SQLite).';

  @override
  String get detailFavoriteRemovedSnack => 'Recipe removed from Favorites.';

  @override
  String get detailShoppingAllExistSnack =>
      'All ingredients from this recipe are already in the Shopping List.';

  @override
  String detailShoppingAddedSnack(int count) {
    return '$count ingredients added to the Shopping List.';
  }

  @override
  String get detailScheduleDialogTitle => 'Schedule to Meal Planner';

  @override
  String get detailPickDayLabel => 'Select Day (Mon – Sun)';

  @override
  String detailOtherDateLabel(String date) {
    return 'Other date: $date';
  }

  @override
  String get detailMealTimeLabel => 'Meal Time';

  @override
  String get detailSaveScheduleButton => 'Save Schedule';

  @override
  String detailScheduledSnack(String slot, String date) {
    return 'Scheduled for $slot ($date). Ingredients automatically added to Shopping List.';
  }

  @override
  String get authTitleLogin => 'Sign In to ResepKu';

  @override
  String get authTitleRegister => 'Create ResepKu Account';

  @override
  String get authSubtitleLogin =>
      'Sign in to access recipe details, favorites, meal planner, and your automatic shopping list.';

  @override
  String get authSubtitleRegister =>
      'Register a local account to save your personal recipes, schedules, and shopping items.';

  @override
  String get authTabLogin => 'Sign In';

  @override
  String get authTabRegister => 'Register';

  @override
  String get authNameLabel => 'Full Name';

  @override
  String get authNameHint => 'Enter your name';

  @override
  String get authUsernameLabel => 'Username';

  @override
  String get authUsernameHint => 'e.g. chef_budi';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authEmailHint => 'e.g. chef@email.com';

  @override
  String get authIdentifierLabel => 'Username or Email';

  @override
  String get authIdentifierHint => 'Enter your username or email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authPasswordHint => 'Minimum 6 characters';

  @override
  String get authConfirmPasswordLabel => 'Confirm Password';

  @override
  String get authConfirmPasswordHint => 'Re-enter your password';

  @override
  String get authLoginButton => 'Sign In';

  @override
  String get authRegisterButton => 'Create Account';

  @override
  String get authContinueAsGuest => 'Continue as Guest';

  @override
  String get authGuestCaption =>
      'Guests can only browse and search the recipe catalog.';

  @override
  String get authNameRequired => 'Name is required.';

  @override
  String get authUsernameRequired => 'Username is required.';

  @override
  String get authUsernameInvalid =>
      'Username must be at least 3 characters (letters, numbers, \'.\', or \'_\').';

  @override
  String get authEmailRequired => 'Email is required.';

  @override
  String get authEmailInvalid => 'Please enter a valid email address.';

  @override
  String get authIdentifierRequired => 'Username or email is required.';

  @override
  String get authPasswordRequired => 'Password is required.';

  @override
  String get authPasswordTooShort => 'Password must be at least 6 characters.';

  @override
  String get authConfirmPasswordMismatch =>
      'Password confirmation does not match.';

  @override
  String get authDuplicateUsernameError =>
      'This username is already taken. Please choose another.';

  @override
  String get authDuplicateEmailError =>
      'This email is already registered. Please use another email.';

  @override
  String get authInvalidCredentialsError =>
      'Invalid username/email or password.';

  @override
  String get authUnexpectedError => 'Authentication failed. Please try again.';

  @override
  String authLoginSuccess(String name) {
    return 'Welcome back, $name!';
  }

  @override
  String authRegisterSuccess(String name) {
    return 'Account created for $name! Please sign in using your username or email.';
  }

  @override
  String get guestRestrictionTitle => 'Sign In Required';

  @override
  String get guestRestrictionDetailMessage =>
      'Guest mode can only view the recipe catalog list. Sign in or create an account to view recipe ingredients, cooking steps, favorites, meal planner, and shopping list.';

  @override
  String guestRestrictionFeatureMessage(String feature) {
    return 'Guest mode cannot access $feature. Please sign in or create an account first.';
  }

  @override
  String get guestGoToLoginButton => 'Sign In / Register';

  @override
  String get lockedContentTitle => 'Account Required';

  @override
  String get lockedContentSubtitle =>
      'Sign in or register to unlock this feature and sync your personal data.';

  @override
  String get plannerAutoSyncInfo =>
      'Ingredients are automatically added to or removed from your Shopping List whenever you schedule or remove meals.';

  @override
  String plannerMealSavedSyncSnack(String slot) {
    return 'Menu scheduled for $slot. Ingredients automatically synced to Shopping List.';
  }

  @override
  String plannerMealRemovedSyncSnack(String slot) {
    return 'Menu removed from $slot. Related ingredients updated in Shopping List.';
  }
}
