import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/datasources/local/app_database.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

/// Manages local user session state, auto-login persistence in
/// [SharedPreferences], and Guest vs Authenticated access mode.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthRepository? repository,
    this._prefs,
    AppDatabase? database,
  }) : _repo = repository ?? AuthRepository(),
       _db = database ?? AppDatabase.instance;

  static const String userIdKey = 'auth_user_id';
  static const String userNameKey = 'auth_user_name';
  static const String userUsernameKey = 'auth_user_username';
  static const String userEmailKey = 'auth_user_email';

  final AuthRepository _repo;
  final SharedPreferences? _prefs;
  final AppDatabase _db;

  UserModel? _currentUser;
  bool _hasEnteredApp = false;

  UserModel? get currentUser => _currentUser;
  int? get currentUserId => _currentUser?.id;
  bool get isLoggedIn => _currentUser != null;
  bool get isGuest => _currentUser == null;
  bool get hasEnteredApp => _hasEnteredApp;

  /// Restores a previously signed-in user session if still valid in SQLite.
  Future<void> loadSession() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final savedId = prefs.getInt(userIdKey);
    if (savedId == null) {
      _currentUser = null;
      _hasEnteredApp = false;
      notifyListeners();
      return;
    }

    final user = await _repo.getUserById(savedId);
    if (user == null) {
      await _clearSessionPrefs(prefs);
      _currentUser = null;
      _hasEnteredApp = false;
      notifyListeners();
      return;
    }

    _currentUser = user;
    _hasEnteredApp = true;
    notifyListeners();
  }

  Future<UserModel> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    return _repo.register(
      name: name,
      username: username,
      email: email,
      password: password,
    );
  }

  Future<UserModel> login({
    required String identifier,
    required String password,
  }) async {
    final user = await _repo.login(identifier: identifier, password: password);
    await _persistSession(user);
    _currentUser = user;
    _hasEnteredApp = true;
    _bumpDataVersions();
    notifyListeners();
    return user;
  }

  /// Enters the catalog screen in restricted Guest Mode.
  void enterAsGuest() {
    _currentUser = null;
    _hasEnteredApp = true;
    notifyListeners();
  }

  /// Redirects a Guest user back to the Login / Register screen.
  void openAuthScreen() {
    _hasEnteredApp = false;
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await _clearSessionPrefs(prefs);
    _currentUser = null;
    _hasEnteredApp = false;
    _bumpDataVersions();
    notifyListeners();
  }

  Future<void> _persistSession(UserModel user) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setInt(userIdKey, user.id);
    await prefs.setString(userNameKey, user.name);
    await prefs.setString(userUsernameKey, user.username);
    await prefs.setString(userEmailKey, user.email);
  }

  Future<void> _clearSessionPrefs(SharedPreferences prefs) async {
    await prefs.remove(userIdKey);
    await prefs.remove(userNameKey);
    await prefs.remove(userUsernameKey);
    await prefs.remove(userEmailKey);
  }

  void _bumpDataVersions() {
    _db.favoritesVersion.value++;
    _db.plannerVersion.value++;
    _db.shoppingListVersion.value++;
  }
}
