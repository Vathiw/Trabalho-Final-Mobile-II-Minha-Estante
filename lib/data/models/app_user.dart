/// Usuário autenticado (somente os dados que a interface precisa).
class AppUser {
  const AppUser({required this.uid, required this.email});

  final String uid;
  final String email;
}
