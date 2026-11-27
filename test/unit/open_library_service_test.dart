import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minha_estante/core/failures.dart';
import 'package:minha_estante/data/services/open_library_service.dart';

import '../helpers/fakes.dart';

/// Resposta com corpo em UTF-8 (como a API real envia JSON).
http.Response utf8Response(String body, int status) =>
    http.Response.bytes(utf8.encode(body), status);

void main() {
  OpenLibraryService serviceWith(
    MockClientHandler handler, {
    Duration timeout = const Duration(seconds: 2),
  }) => OpenLibraryService(MockClient(handler), timeout: timeout);

  group('OpenLibraryService', () {
    test('converte a resposta JSON em BookSummary', () async {
      late Uri requested;
      final service = serviceWith((req) async {
        requested = req.url;
        return utf8Response(openLibraryJson([domCasmurro, memorias]), 200);
      });

      final books = await service.search('machado');

      expect(requested.path, '/search.json');
      expect(requested.queryParameters['q'], 'machado');
      expect(books, hasLength(2));
      expect(books.first.workKey, 'OL1W');
      expect(books.first.title, 'Dom Casmurro');
      expect(books.first.authorsLabel, 'Machado de Assis');
      expect(books.first.firstPublishYear, 1899);
    });

    test('ignora itens incompletos e mantém os válidos', () async {
      final service = serviceWith(
        (_) async => http.Response(
          openLibraryJson([
            domCasmurro,
            {'key': '/works/OL9W'}, // sem título
            {'title': 'Sem chave'},
          ]),
          200,
        ),
      );

      final books = await service.search('x');

      expect(books.map((b) => b.title), ['Dom Casmurro']);
    });

    test('status HTTP de erro vira ServerFailure', () {
      final service = serviceWith((_) async => http.Response('erro', 503));
      expect(service.search('x'), throwsA(isA<ServerFailure>()));
    });

    test('JSON inválido vira InvalidResponseFailure', () {
      final service = serviceWith((_) async => http.Response('<html>', 200));
      expect(service.search('x'), throwsA(isA<InvalidResponseFailure>()));
    });

    test('JSON sem "docs" vira InvalidResponseFailure', () {
      final service = serviceWith((_) async => http.Response('{"foo":1}', 200));
      expect(service.search('x'), throwsA(isA<InvalidResponseFailure>()));
    });

    test('falha de conexão vira OfflineFailure', () {
      final service = serviceWith(
        (_) async => throw http.ClientException('sem rede'),
      );
      expect(service.search('x'), throwsA(isA<OfflineFailure>()));
    });

    test('resposta lenta vira TimeoutFailure', () {
      final service = serviceWith(
        (_) => Completer<http.Response>().future, // nunca responde
        timeout: const Duration(milliseconds: 50),
      );
      expect(service.search('x'), throwsA(isA<TimeoutFailure>()));
    });
  });
}
