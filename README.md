# 📚 Minha Estante — Aplicação Flutter conectada

Trabalho Final de **Desenvolvimento Mobile II** — Unilavras (2º semestre/2026).
Autor: **Matheus Carvalho Silva**.

## Problema e objetivo

Leitores que pegam livros emprestados, compram ou ganham indicações perdem o controle do que querem ler, do que
estão lendo e do que já leram. **Minha Estante** permite buscar qualquer livro na Open Library, guardá-lo numa estante
pessoal na nuvem, marcar a situação (quero ler / lendo / lido), dar nota, fazer anotações e fotografar a capa do
exemplar físico. Público: estudantes e leitores em geral.

**Fluxo principal:** cadastro/login → busca na Open Library (serviço Web, com cache offline) → adicionar à estante
(Firestore, vinculado ao UID) → editar situação/nota/anotações → foto da capa (câmera ou galeria, só no aparelho) →
remover → logout.

## Funcionalidades × critérios

| Critério | Onde está |
|---|---|
| MVVM | `lib/ui/**/*_view.dart` (View) → `*_view_model.dart` (ViewModel) → `lib/data/repositories` → `lib/data/services` |
| Estados (loading, sucesso, vazio, erro + retry) | `lib/core/ui_state.dart`, `lib/ui/widgets/state_views.dart` |
| Serviço Web | `lib/data/services/open_library_service.dart` (timeout, status, JSON inválido, sem rede) |
| Cache / offline | `lib/data/services/cache_service.dart`, `lib/data/repositories/catalog_repository.dart` |
| Autenticação e sessão | `lib/data/services/auth_service.dart`, `lib/ui/auth/`, `AuthGate` em `lib/app.dart` |
| CRUD no Firestore por UID | `lib/data/repositories/shelf_repository.dart` (`users/{uid}/shelf/{bookId}`) |
| Regras permitida/negada | `firestore.rules` + testes em `firestore-tests/rules.test.js` |
| Recurso nativo (câmera) | `lib/data/services/cover_photo_service.dart`, `lib/data/repositories/cover_repository.dart` |
| Testes unitários | `test/unit/` |
| Widget e integração | `test/widget/`, `test/flows/`, `integration_test/app_flow_test.dart` |

## Arquitetura

```
View (Widget) ──observa──▶ ViewModel (ChangeNotifier) ──▶ Repository ──▶ Service ──▶ HTTP / Firebase / plugin
```

- A UI nunca acessa Firestore, HTTP ou plugins diretamente.
- As dependências externas ficam em `AppDependencies` (`lib/app.dart`); os testes injetam fakes.

## Privacidade (câmera)

- A foto serve só para identificar o exemplar físico. Ela é reduzida (máx. 800 px), salva na pasta privada do app e
  **não é enviada ao Firebase**.
- Quando a foto é trocada ou removida, ou o livro sai da estante, o arquivo é apagado.
- Se a permissão for negada, o app oferece a galeria. Se a negação for permanente, oferece um atalho para as
  Configurações do sistema.

## Como reproduzir

Pré-requisitos: Flutter 3.47.6 (Dart 3.13.5), Android SDK, JDK 17+ e Node.js 20+ (só para os testes de regras).

```bash
git clone https://github.com/Vathiw/Trabalho-Final-Mobile-II-Minha-Estante.git minha-estante
cd minha-estante
git checkout v1.0.0   # versão avaliada
flutter pub get

# Qualidade
dart format --output=none --set-exit-if-changed .
flutter analyze

# Testes (unidade, widget e jornada com fakes; não usam rede nem o Firebase real)
flutter test

# Teste de integração em aparelho/emulador
flutter test integration_test/app_flow_test.dart -d <id-do-dispositivo>

# Regras do Firestore no emulador local (projeto demo, sem nuvem)
cd firestore-tests && npm install && npm test && cd ..
```

### Configuração do Firebase (ambiente de teste)

O repositório já inclui a configuração do projeto de teste `minha-estante-0031053` (`lib/firebase_options.dart` e
`android/app/google-services.json`; são identificadores públicos do app cliente, a proteção dos dados é feita pelas
regras do Firestore). Para usar um projeto próprio:

1. Crie um projeto no Firebase Console e ative **Authentication → E-mail/senha** e o **Cloud Firestore**.
2. `dart pub global activate flutterfire_cli` e depois `flutterfire configure`, que gera
   `lib/firebase_options.dart` e `android/app/google-services.json`.
3. Publique as regras: `npx firebase deploy --only firestore:rules`.

### Release assinado

Crie a chave de release, fora do Git:

```bash
keytool -genkey -v -keystore ~/minha-estante-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Crie `android/key.properties`, que está no `.gitignore`:

```
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=C:/Users/<voce>/minha-estante-release.jks
```

Gere os artefatos:

```bash
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release   # build/app/outputs/bundle/release/app-release.aab
```

## Fontes e recursos externos

- Open Library Search API — https://openlibrary.org/dev/docs/api/search
- Documentação do Flutter, Firebase (FlutterFire) e Firestore Security Rules.
- Pacotes: provider, http, shared_preferences, firebase_core, firebase_auth, cloud_firestore, image_picker,
  permission_handler, path_provider, intl; testes: fake_cloud_firestore, firebase_auth_mocks, mock_exceptions,
  @firebase/rules-unit-testing.
- Desenvolvido com apoio do assistente de IA Claude (Anthropic) na geração e revisão de código.
