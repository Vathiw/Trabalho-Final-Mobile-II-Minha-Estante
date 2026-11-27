import '../models/app_user.dart';
import '../services/auth_service.dart';
import 'catalog_repository.dart';

/// Ponto único de autenticação para as ViewModels.
/// No logout também limpa o cache local de buscas.
class AuthRepository {
  AuthRepository(this._service, this._catalog);

  final AuthService _service;
  final CatalogRepository _catalog;

  Stream<AppUser?> authStateChanges() => _service.authStateChanges();
  AppUser? get currentUser => _service.currentUser;

  Future<void> signIn(String email, String password) =>
      _service.signIn(email.trim(), password);

  Future<void> signUp(String email, String password) =>
      _service.signUp(email.trim(), password);

  Future<void> signOut() async {
    await _catalog.clearCache();
    await _service.signOut();
  }
}
