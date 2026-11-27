import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/failures.dart';
import '../models/book_summary.dart';

/// Serviço Web: busca livros na API pública da Open Library.
///
/// Converte o JSON em [BookSummary] e transforma problemas de rede,
/// timeout, status HTTP e dados inválidos em [AppFailure].
class OpenLibraryService {
  OpenLibraryService(
    this._client, {
    this.timeout = const Duration(seconds: 10),
    this.baseUrl = 'https://openlibrary.org',
  });

  final http.Client _client;
  final Duration timeout;
  final String baseUrl;

  static const _fields = 'key,title,author_name,first_publish_year,cover_i';

  Future<List<BookSummary>> search(String query) async {
    final uri = Uri.parse(
      '$baseUrl/search.json',
    ).replace(queryParameters: {'q': query, 'limit': '20', 'fields': _fields});

    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              // A Open Library pede um User-Agent identificando o aplicativo.
              'User-Agent': 'MinhaEstante/1.0 (projeto academico Flutter)',
            },
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const TimeoutFailure();
    } on SocketException {
      throw const OfflineFailure();
    } on http.ClientException {
      throw const OfflineFailure();
    }

    if (response.statusCode != 200) {
      throw ServerFailure(response.statusCode);
    }

    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final docs = (body as Map<String, dynamic>)['docs'];
      if (docs is! List) throw const FormatException('Campo "docs" ausente');
      final books = <BookSummary>[];
      for (final item in docs.whereType<Map<String, dynamic>>()) {
        try {
          books.add(BookSummary.fromOpenLibrary(item));
        } on FormatException {
          // Ignora itens individuais incompletos, mantendo os válidos.
        }
      }
      return books;
    } on FormatException {
      throw const InvalidResponseFailure();
    } on TypeError {
      throw const InvalidResponseFailure();
    }
  }
}
