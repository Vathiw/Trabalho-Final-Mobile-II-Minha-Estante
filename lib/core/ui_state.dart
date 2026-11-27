/// Estados possíveis de uma tela que carrega dados.
///
/// Cada View usa `switch` sobre o estado para desenhar uma representação
/// diferente: carregando, sucesso, vazio ou erro (com ação de recuperação).
sealed class UiState<T> {
  const UiState();
}

class UiIdle<T> extends UiState<T> {
  const UiIdle();
}

class UiLoading<T> extends UiState<T> {
  const UiLoading();
}

class UiSuccess<T> extends UiState<T> {
  const UiSuccess(this.data);
  final T data;
}

class UiEmpty<T> extends UiState<T> {
  const UiEmpty([this.message = 'Nada por aqui ainda.']);
  final String message;
}

class UiError<T> extends UiState<T> {
  const UiError(this.message, {this.canRetry = true});
  final String message;

  /// Se verdadeiro, a View oferece um botão "Tentar novamente".
  final bool canRetry;
}
