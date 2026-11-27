import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minha_estante/app.dart';
import 'package:minha_estante/data/services/cover_photo_service.dart';

import 'fakes.dart';

/// Jornada principal do app, usada pelo teste de widget (`test/`) e pelo
/// teste de integração (`integration_test/`), sempre com fakes:
/// cadastro → busca (serviço Web) → adicionar (CREATE) → estante (READ) →
/// editar status/nota (UPDATE) → foto negada + galeria → offline (cache) →
/// remover (DELETE) → logout.
Future<void> runMainJourney(WidgetTester tester) async {
  final env = await TestEnvironment.create();
  await tester.pumpWidget(MinhaEstanteApp(deps: env.deps));
  await tester.pumpAndSettle();

  // 1. Cadastro com conta fictícia.
  await tester.tap(find.byKey(const Key('toggle_mode')));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const Key('email_field')),
    'leitor@exemplo.com',
  );
  await tester.enterText(find.byKey(const Key('password_field')), 'senha123');
  await tester.tap(find.byKey(const Key('submit_button')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('logout_button')), findsOneWidget);
  expect(find.textContaining('estante está vazia'), findsOneWidget);
  final uid = env.auth.currentUser!.uid;

  // 2. Busca no serviço Web e inclusão na estante.
  await tester.tap(find.byKey(const Key('tab_search')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('search_field')), 'machado');
  await tester.tap(find.byKey(const Key('search_button')));
  await tester.pumpAndSettle();
  expect(find.text('Dom Casmurro'), findsOneWidget);
  await tester.tap(find.byKey(const Key('add_OL1W')));
  await tester.pumpAndSettle();
  final created = await env.firestore.doc('users/$uid/shelf/OL1W').get();
  expect(created.exists, isTrue);
  expect(created.data()!['ownerUid'], uid);

  // 3. Offline: a mesma busca vem do cache, com aviso.
  env.openLibrary.online = false;
  await tester.tap(find.byKey(const Key('search_button')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('cache_banner')), findsOneWidget);
  env.openLibrary.online = true;

  // 4. Estante (READ em tempo real) e detalhe.
  await tester.tap(find.byKey(const Key('tab_shelf')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('shelf_OL1W')), findsOneWidget);
  await tester.tap(find.byKey(const Key('shelf_OL1W')));
  await tester.pumpAndSettle();

  // 5. Recurso nativo: câmera negada → alternativa pela galeria.
  env.photos.cameraResult = const PhotoPermissionDenied(permanently: false);
  await tester.tap(find.byKey(const Key('camera_button')));
  await tester.pumpAndSettle();
  expect(find.textContaining('Permissão de câmera negada'), findsOneWidget);
  await tester.tap(find.widgetWithText(SnackBarAction, 'Galeria'));
  await tester.pumpAndSettle();
  expect(find.textContaining('somente neste aparelho'), findsOneWidget);

  // 6. UPDATE: status "Lido" e nota 4.
  // A tela de detalhe é rolável: rola até cada controle antes de usá-lo.
  final scroll = find.byType(Scrollable).last;
  Future<void> reveal(Finder f) =>
      tester.scrollUntilVisible(f, 150, scrollable: scroll);
  await reveal(find.text('Lido'));
  await tester.tap(find.text('Lido'));
  await reveal(find.byKey(const Key('star_4')));
  await tester.tap(find.byKey(const Key('star_4')));
  await reveal(find.byKey(const Key('notes_field')));
  await tester.enterText(
    find.byKey(const Key('notes_field')),
    'Releitura excelente',
  );
  await tester.pumpAndSettle();
  // Fecha o aviso da foto, que cobre a parte de baixo da tela.
  ScaffoldMessenger.of(tester.element(find.byKey(const Key('notes_field'))))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
  await reveal(find.byKey(const Key('save_button')));
  await tester.tap(find.byKey(const Key('save_button')));
  await tester.pumpAndSettle();
  expect(find.text('Alterações salvas.'), findsOneWidget);
  final updated = (await env.firestore.doc('users/$uid/shelf/OL1W').get())
      .data()!;
  expect(updated['status'], 'read');
  expect(updated['rating'], 4);
  expect(updated['notes'], 'Releitura excelente');

  // 7. DELETE.
  await tester.tap(find.byKey(const Key('delete_button')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('confirm_delete')));
  await tester.pumpAndSettle();
  expect(find.textContaining('estante está vazia'), findsOneWidget);
  expect(
    (await env.firestore.doc('users/$uid/shelf/OL1W').get()).exists,
    isFalse,
  );
  expect(env.photos.deleted, ['/fake/galeria.jpg']);

  // 8. Logout volta para o login (tela protegida descartada).
  await tester.tap(find.byKey(const Key('logout_button')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('confirm_logout')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('submit_button')), findsOneWidget);
  expect(find.byKey(const Key('logout_button')), findsNothing);
}
