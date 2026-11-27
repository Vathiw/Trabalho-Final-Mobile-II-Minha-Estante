import 'package:flutter_test/flutter_test.dart';
import 'package:minha_estante/core/failures.dart';
import 'package:minha_estante/data/repositories/catalog_repository.dart';
import 'package:minha_estante/data/services/cache_service.dart';
import 'package:minha_estante/data/services/open_library_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeOpenLibrary api;
  late CacheService cache;
  late CatalogRepository repository;
  var now = DateTime(2026, 11, 27, 10);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    api = FakeOpenLibrary();
    cache = CacheService(
      await SharedPreferences.getInstance(),
      clock: () => now,
      maxEntries: 2,
    );
    repository = CatalogRepository(OpenLibraryService(api.client), cache);
  });

  group('CatalogRepository (rede primeiro, cache como reserva)', () {
    test('online: devolve dados da rede e salva no cache', () async {
      final result = await repository.search('Machado');

      expect(result.source, DataSource.network);
      expect(result.books, hasLength(2));
      expect(cache.readSearch('machado')?.books, hasLength(2));
    });

    test(
      'offline com cache: devolve dados salvos sinalizando a origem',
      () async {
        await repository.search('machado');
        api.online = false;

        final result = await repository.search('  MACHADO ');

        expect(result.source, DataSource.cache);
        expect(result.books.first.title, 'Dom Casmurro');
        expect(result.savedAt, now);
        expect(result.failure, isA<OfflineFailure>());
      },
    );

    test('erro do servidor com cache: também usa o cache', () async {
      await repository.search('machado');
      api.statusCode = 500;

      final result = await repository.search('machado');

      expect(result.source, DataSource.cache);
      expect(result.failure, isA<ServerFailure>());
    });

    test('offline sem cache: propaga a falha', () {
      api.online = false;
      expect(repository.search('tolkien'), throwsA(isA<OfflineFailure>()));
    });
  });

  group('CacheService', () {
    test('mantém apenas as buscas mais recentes (maxEntries)', () async {
      await cache.saveSearch('a', []);
      await cache.saveSearch('b', []);
      await cache.saveSearch('c', []);

      expect(cache.readSearch('a'), isNull);
      expect(cache.readSearch('b'), isNotNull);
      expect(cache.readSearch('c'), isNotNull);
    });

    test('marca como vencido após o TTL', () async {
      await cache.saveSearch('a', []);
      final saved = cache.readSearch('a')!;
      expect(cache.isExpired(saved), isFalse);

      now = now.add(const Duration(hours: 25));
      expect(cache.isExpired(saved), isTrue);
    });

    test('clear apaga todas as buscas', () async {
      await cache.saveSearch('a', []);
      await cache.clear();
      expect(cache.readSearch('a'), isNull);
    });
  });
}
