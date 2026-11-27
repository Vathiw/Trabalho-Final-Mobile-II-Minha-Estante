import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minha_estante/data/repositories/catalog_repository.dart';
import 'package:minha_estante/data/repositories/shelf_repository.dart';
import 'package:minha_estante/data/services/cache_service.dart';
import 'package:minha_estante/data/services/open_library_service.dart';
import 'package:minha_estante/ui/search/search_view.dart';
import 'package:minha_estante/ui/search/search_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeOpenLibrary api;

  Future<void> pump(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    api = FakeOpenLibrary();
    final catalog = CatalogRepository(
      OpenLibraryService(api.client),
      CacheService(await SharedPreferences.getInstance()),
    );
    final vm = SearchViewModel(
      catalog,
      ShelfRepository(FakeFirebaseFirestore(), 'uid'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider.value(
            value: vm,
            child: const SearchView(),
          ),
        ),
      ),
    );
  }

  Future<void> searchFor(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('search_field')), text);
    await tester.tap(find.byKey(const Key('search_button')));
    await tester.pumpAndSettle();
  }

  testWidgets('estado inicial orienta o usuário', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('state_empty')), findsOneWidget);
    expect(find.textContaining('Busque livros'), findsOneWidget);
  });

  testWidgets('mostra resultados e permite adicionar', (tester) async {
    await pump(tester);
    await searchFor(tester, 'machado');

    expect(find.text('Dom Casmurro'), findsOneWidget);
    expect(find.byKey(const Key('add_OL1W')), findsOneWidget);
    expect(find.byKey(const Key('cache_banner')), findsNothing);

    await tester.tap(find.byKey(const Key('add_OL1W')));
    await tester.pumpAndSettle();
    expect(find.textContaining('adicionado à estante'), findsOneWidget);
  });

  testWidgets('erro sem cache exibe "Tentar novamente" e recupera', (
    tester,
  ) async {
    await pump(tester);
    api.online = false;
    await searchFor(tester, 'tolkien');

    expect(find.byKey(const Key('state_error')), findsOneWidget);
    expect(find.textContaining('Sem conexão'), findsOneWidget);

    api.online = true;
    await tester.tap(find.byKey(const Key('retry_button')));
    await tester.pumpAndSettle();
    expect(find.text('Dom Casmurro'), findsOneWidget);
  });

  testWidgets('offline com cache mostra resultados e o aviso de origem', (
    tester,
  ) async {
    await pump(tester);
    await searchFor(tester, 'machado');
    api.online = false;
    await searchFor(tester, 'machado');

    expect(find.byKey(const Key('cache_banner')), findsOneWidget);
    expect(find.textContaining('resultados salvos'), findsOneWidget);
    expect(find.text('Dom Casmurro'), findsOneWidget);
  });

  testWidgets('busca vazia mostra mensagem de nenhum resultado', (
    tester,
  ) async {
    await pump(tester);
    api.docs = [];
    await searchFor(tester, 'xyzxyz');

    expect(find.byKey(const Key('state_empty')), findsOneWidget);
    expect(find.textContaining('Nenhum livro encontrado'), findsOneWidget);
  });
}
