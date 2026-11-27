import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/book_summary.dart';

/// Resultado de busca salvo localmente.
class CachedSearch {
  const CachedSearch({required this.books, required this.savedAt});

  final List<BookSummary> books;
  final DateTime savedAt;
}

/// Cache local das buscas (SharedPreferences).
///
/// Finalidade: permitir consultar buscas recentes sem internet.
/// Invalidação: guarda no máximo [maxEntries] buscas (remove a mais antiga)
/// e considera "vencido" após [ttl] — o dado vencido ainda é exibido offline,
/// mas sinalizado com a data em que foi salvo.
class CacheService {
  CacheService(
    this._prefs, {
    DateTime Function()? clock,
    this.maxEntries = 10,
    this.ttl = const Duration(hours: 24),
  }) : _clock = clock ?? DateTime.now;

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  final int maxEntries;
  final Duration ttl;

  static const _indexKey = 'search_cache_index';
  static String _key(String query) => 'search_cache:${normalize(query)}';

  /// Normaliza a consulta para "Dom Casmurro " e "dom casmurro" usarem a mesma chave.
  static String normalize(String query) =>
      query.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<void> saveSearch(String query, List<BookSummary> books) async {
    final payload = jsonEncode({
      'savedAt': _clock().toIso8601String(),
      'books': books.map((b) => b.toCacheJson()).toList(),
    });
    await _prefs.setString(_key(query), payload);

    final index = _prefs.getStringList(_indexKey) ?? [];
    final normalized = normalize(query);
    index
      ..remove(normalized)
      ..add(normalized);
    while (index.length > maxEntries) {
      final oldest = index.removeAt(0);
      await _prefs.remove('search_cache:$oldest');
    }
    await _prefs.setStringList(_indexKey, index);
  }

  CachedSearch? readSearch(String query) {
    final raw = _prefs.getString(_key(query));
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return CachedSearch(
        savedAt: DateTime.parse(map['savedAt'] as String),
        books: (map['books'] as List)
            .map((e) => BookSummary.fromCacheJson(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (_) {
      // Cache corrompido: descarta para não quebrar a tela.
      _prefs.remove(_key(query));
      return null;
    }
  }

  bool isExpired(CachedSearch cached) =>
      _clock().difference(cached.savedAt) > ttl;

  /// Apaga todo o cache de buscas (usado no logout).
  Future<void> clear() async {
    final index = _prefs.getStringList(_indexKey) ?? [];
    for (final q in index) {
      await _prefs.remove('search_cache:$q');
    }
    await _prefs.remove(_indexKey);
  }
}
