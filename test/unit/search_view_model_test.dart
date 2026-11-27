import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minha_estante/core/ui_state.dart';
import 'package:minha_estante/data/repositories/catalog_repository.dart';
import 'package:minha_estante/data/repositories/shelf_repository.dart';
import 'package:minha_estante/data/services/cache_service.dart';
import 'package:minha_estante/data/services/open_library_service.dart';
import 'package:minha_estante/ui/search/search_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeOpenLibrary api;
  late SearchViewModel vm;
  late List<Type> transitions;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    api = FakeOpenLibrary();
    final catalog = CatalogRepository(
      OpenLibraryService(api.client),
      CacheService(await SharedPreferences.getInstance()),
    );
    vm = SearchViewModel(
      catalog,
      ShelfRepository(FakeFirebaseFirestore(), 'uid-a'),
    );
    transitions = [];
    vm.addListener(() => transitions.add(vm.state.runtimeType));
  });

  test('começa em Idle', () {
    expect(vm.state, isA<UiIdle<CatalogResult>>());
  });

  test('Idle → Loading → Success quando há resultados', () async {
    await vm.search('machado');

    expect(transitions, [UiLoading<CatalogResult>, UiSuccess<CatalogResult>]);
    expect((vm.state as UiSuccess<CatalogResult>).data.books, hasLength(2));
  });

  test('Loading → Empty quando a busca não encontra nada', () async {
    api.docs = [];
    await vm.search('xyzxyz');

    expect(vm.state, isA<UiEmpty<CatalogResult>>());
  });

  test('Loading → Error (com retry) e recuperação após retry', () async {
    api.online = false;
    await vm.search('machado');
    final error = vm.state as UiError<CatalogResult>;
    expect(error.canRetry, isTrue);

    api.online = true;
    await vm.retry();
    expect(vm.state, isA<UiSuccess<CatalogResult>>());
  });

  test('consulta curta gera erro sem retry e não chama a API', () async {
    await vm.search(' a ');

    expect((vm.state as UiError<CatalogResult>).canRetry, isFalse);
    expect(api.calls, 0);
  });

  test('adicionar o mesmo livro duas vezes informa duplicidade', () async {
    await vm.search('machado');
    final book = (vm.state as UiSuccess<CatalogResult>).data.books.first;

    expect(await vm.addToShelf(book), contains('adicionado'));
    expect(await vm.addToShelf(book), contains('já está'));
  });
}
