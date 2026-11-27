import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minha_estante/app.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('valida campos antes de chamar o Firebase', (tester) async {
    final env = await TestEnvironment.create();
    await tester.pumpWidget(MinhaEstanteApp(deps: env.deps));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('submit_button')));
    await tester.pump();

    expect(find.text('Informe um e-mail válido'), findsOneWidget);
    expect(find.text('A senha precisa de 6 caracteres'), findsOneWidget);
  });

  testWidgets(
    'senha incorreta mostra mensagem traduzida e permanece no login',
    (tester) async {
      final auth = MockFirebaseAuth();
      whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
      final env = await TestEnvironment.create(auth: auth);
      await tester.pumpWidget(MinhaEstanteApp(deps: env.deps));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('email_field')),
        'leitor@exemplo.com',
      );
      await tester.enterText(
        find.byKey(const Key('password_field')),
        'senhaerrada',
      );
      await tester.tap(find.byKey(const Key('submit_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('auth_error')), findsOneWidget);
      expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
      expect(find.byKey(const Key('logout_button')), findsNothing);
    },
  );
}
