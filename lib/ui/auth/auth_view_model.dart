import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/failures.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/auth_repository.dart';

/// Estado da sessão e das ações de login/cadastro/logout.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository) {
    _user = _repository.currentUser;
    _sub = _repository.authStateChanges().listen((user) {
      _user = user;
      _initialized = true;
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  late final StreamSubscription<AppUser?> _sub;

  AppUser? _user;
  bool _initialized = false;
  bool _loading = false;
  String? _error;

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get initialized => _initialized || _user != null;
  bool get isLoading => _loading;
  String? get errorMessage => _error;

  Future<bool> signIn(String email, String password) =>
      _run(() => _repository.signIn(email, password));

  Future<bool> signUp(String email, String password) =>
      _run(() => _repository.signUp(email, password));

  Future<void> signOut() => _repository.signOut();

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AppFailure catch (f) {
      _error = f.message;
      return false;
    } catch (_) {
      _error = const UnknownFailure().message;
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
