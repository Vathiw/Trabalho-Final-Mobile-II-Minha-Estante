/// Falhas conhecidas da aplicação.
///
/// Os serviços convertem exceções técnicas (HTTP, Firebase, plugins) nestes
/// tipos, e as ViewModels transformam cada um em uma mensagem amigável.
sealed class AppFailure implements Exception {
  const AppFailure(this.message);

  /// Mensagem pronta para exibir ao usuário.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Sem conexão com a internet.
class OfflineFailure extends AppFailure {
  const OfflineFailure() : super('Sem conexão com a internet.');
}

/// O servidor demorou demais para responder.
class TimeoutFailure extends AppFailure {
  const TimeoutFailure() : super('O serviço demorou para responder.');
}

/// Resposta HTTP com status de erro.
class ServerFailure extends AppFailure {
  const ServerFailure(this.statusCode)
    : super('O serviço respondeu com erro ($statusCode).');

  final int statusCode;
}

/// Resposta recebida, mas em formato inesperado.
class InvalidResponseFailure extends AppFailure {
  const InvalidResponseFailure() : super('O serviço enviou dados inválidos.');
}

/// Erros de autenticação (senha errada, e-mail em uso etc.).
class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

/// Erros de leitura/escrita no Firestore (inclui permissão negada pelas regras).
class DataFailure extends AppFailure {
  const DataFailure(super.message);
}

/// Qualquer outro erro não previsto.
class UnknownFailure extends AppFailure {
  const UnknownFailure([super.message = 'Algo deu errado. Tente novamente.']);
}
