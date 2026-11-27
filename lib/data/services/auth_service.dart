import 'package:firebase_auth/firebase_auth.dart';

import '../../core/failures.dart';
import '../models/app_user.dart';

/// Encapsula o Firebase Authentication (e-mail e senha).
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  Stream<AppUser?> authStateChanges() =>
      _auth.authStateChanges().map(_toAppUser);

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  Future<void> signUp(String email, String password) => _guard(
    () =>
        _auth.createUserWithEmailAndPassword(email: email, password: password),
  );

  Future<void> signOut() => _auth.signOut();

  static AppUser? _toAppUser(User? u) =>
      u == null ? null : AppUser(uid: u.uid, email: u.email ?? '');

  Future<void> _guard(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageFor(e.code));
    }
  }

  /// Traduz os códigos do Firebase Auth para mensagens em português.
  static String messageFor(String code) => switch (code) {
    'invalid-email' => 'E-mail inválido.',
    'user-disabled' => 'Esta conta foi desativada.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => 'E-mail ou senha incorretos.',
    'email-already-in-use' => 'Este e-mail já está cadastrado.',
    'weak-password' => 'Senha fraca: use pelo menos 6 caracteres.',
    'network-request-failed' => 'Sem conexão. Verifique a internet.',
    'too-many-requests' => 'Muitas tentativas. Aguarde um pouco.',
    _ => 'Não foi possível autenticar ($code).',
  };
}
