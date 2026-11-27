import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/main_journey.dart';

/// Teste de integração: roda a jornada principal no aparelho/emulador.
///   `flutter test integration_test/app_flow_test.dart -d <device>`
/// Usa fakes de Auth, Firestore, HTTP e câmera: não toca no Firebase de
/// produção e não depende de rede; não deixa dados para limpar.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cadastro → busca → CRUD na estante → logout', runMainJourney);
}
