import '../../core/failures.dart';
import '../models/book_summary.dart';
import '../services/cache_service.dart';
import '../services/open_library_service.dart';

/// De onde vieram os resultados exibidos.
enum DataSource { network, cache }

class CatalogResult {
  const CatalogResult({
    required this.books,
    required this.source,
    this.savedAt,
    this.failure,
  });

  final List<BookSummary> books;
  final DataSource source;

  /// Quando veio do cache: momento em que a busca foi salva.
  final DateTime? savedAt;

  /// Quando veio do cache: o motivo de não ter usado a rede.
  final AppFailure? failure;
}

/// Combina o serviço Web e o cache local (estratégia "rede primeiro, cache
/// como reserva").
///
/// - Com rede: busca online, salva no cache e devolve [DataSource.network].
/// - Sem rede, timeout, erro do servidor ou dado inválido: devolve o cache
///   da mesma busca, se existir ([DataSource.cache]); senão, propaga a falha.
class CatalogRepository {
  CatalogRepository(this._service, this._cache);

  final OpenLibraryService _service;
  final CacheService _cache;

  Future<CatalogResult> search(String query) async {
    try {
      final books = await _service.search(query);
      await _cache.saveSearch(query, books);
      return CatalogResult(books: books, source: DataSource.network);
    } on AppFailure catch (failure) {
      final cached = _cache.readSearch(query);
      if (cached == null) rethrow;
      return CatalogResult(
        books: cached.books,
        source: DataSource.cache,
        savedAt: cached.savedAt,
        failure: failure,
      );
    }
  }

  Future<void> clearCache() => _cache.clear();
}
