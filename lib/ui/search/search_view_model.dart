import 'package:flutter/foundation.dart';

import '../../core/failures.dart';
import '../../core/ui_state.dart';
import '../../data/models/book_summary.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/shelf_repository.dart';

/// Busca de livros no serviço Web (com cache offline) e inclusão na estante.
///
/// Transições: Idle → Loading → (Success | Empty | Error); Error → retry → Loading.
class SearchViewModel extends ChangeNotifier {
  SearchViewModel(this._catalog, this._shelf);

  final CatalogRepository _catalog;
  final ShelfRepository _shelf;

  UiState<CatalogResult> _state = const UiIdle();
  String _lastQuery = '';
  final Set<String> _adding = {};

  UiState<CatalogResult> get state => _state;
  String get lastQuery => _lastQuery;
  bool isAdding(String workKey) => _adding.contains(workKey);

  Future<void> search(String query) async {
    final q = query.trim();
    if (q.length < 2) {
      _set(
        const UiError(
          'Digite pelo menos 2 letras para buscar.',
          canRetry: false,
        ),
      );
      return;
    }
    _lastQuery = q;
    _set(const UiLoading());
    try {
      final result = await _catalog.search(q);
      _set(
        result.books.isEmpty
            ? UiEmpty('Nenhum livro encontrado para "$q".')
            : UiSuccess(result),
      );
    } on AppFailure catch (f) {
      _set(UiError('${f.message} Não há resultados salvos para esta busca.'));
    } catch (_) {
      _set(UiError(const UnknownFailure().message));
    }
  }

  Future<void> retry() => search(_lastQuery);

  /// Adiciona à estante e devolve a mensagem para a View exibir.
  Future<String> addToShelf(BookSummary book) async {
    _adding.add(book.workKey);
    notifyListeners();
    try {
      await _shelf.add(book);
      return '"${book.title}" adicionado à estante.';
    } on AppFailure catch (f) {
      return f.message;
    } finally {
      _adding.remove(book.workKey);
      notifyListeners();
    }
  }

  void _set(UiState<CatalogResult> s) {
    _state = s;
    notifyListeners();
  }
}
