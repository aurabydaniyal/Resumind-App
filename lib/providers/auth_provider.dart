import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService apiService;

  UserModel? _user;
  String? _token;
  bool _isInitialized = false;
  bool _isLoading = false;

  AuthProvider({ApiService? api}) : apiService = api ?? ApiService();

  UserModel? get user => _user;
  String? get token => _token;
  bool get isAuthenticated =>
      _user != null && _token != null && _token!.isNotEmpty;
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get isAdmin => _user?.isAdmin == true;
  WeeklyQuota get weeklyQuota => _user?.weeklyQuota ?? const WeeklyQuota();

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      final storedToken = await apiService.getToken();
      if (storedToken != null && storedToken.isNotEmpty) {
        _token = storedToken;
        _user = await apiService.getMe();
      }
    } catch (_) {
      _user = null;
      _token = null;
      await apiService.setToken(null);
    } finally {
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final result = await apiService.login(email: email, password: password);
      _user = result.user;
      _token = result.token;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final result = await apiService.register(
        name: name,
        email: email,
        password: password,
      );
      _user = result.user;
      _token = result.token;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshUser() async {
    if (_token == null || _token!.isEmpty) return;
    try {
      _user = await apiService.getMe();
      notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await logout();
      }
    } catch (_) {}
  }

  Future<UserModel> updateProfile({
    String? name,
    UserProfile? profile,
  }) async {
    final updated = await apiService.updateProfile(name: name, profile: profile);
    _user = updated.copyWith(weeklyQuota: _user?.weeklyQuota ?? updated.weeklyQuota);
    notifyListeners();
    return _user!;
  }

  Future<UserModel> updatePreferences(JobPreferences preferences) async {
    final updated = await apiService.updatePreferences(preferences);
    _user = updated.copyWith(weeklyQuota: _user?.weeklyQuota ?? updated.weeklyQuota);
    notifyListeners();
    return _user!;
  }

  Future<void> deleteAccount(String password) async {
    await apiService.deleteAccount(password);
    _user = null;
    _token = null;
    notifyListeners();
  }

  void updateQuota(WeeklyQuota? quota) {
    if (quota == null || _user == null) return;
    _user = _user!.copyWith(weeklyQuota: quota);
    notifyListeners();
  }

  Future<void> logout() async {
    _user = null;
    _token = null;
    await apiService.logout();
    notifyListeners();
  }
}
