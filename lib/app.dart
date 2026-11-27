import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/repositories/auth_repository.dart';
import 'data/repositories/catalog_repository.dart';
import 'data/repositories/cover_repository.dart';
import 'data/repositories/shelf_repository.dart';
import 'data/services/auth_service.dart';
import 'data/services/cache_service.dart';
import 'data/services/cover_photo_service.dart';
import 'data/services/open_library_service.dart';
import 'ui/auth/auth_view_model.dart';
import 'ui/auth/login_view.dart';
import 'ui/home/home_view.dart';
import 'ui/search/search_view_model.dart';
import 'ui/shelf/shelf_view_model.dart';

/// Dependências externas do app. Em produção vêm do Firebase/plugins reais;
/// nos testes são substituídas por fakes (sem tocar em produção).
class AppDependencies {
  const AppDependencies({
    required this.auth,
    required this.firestore,
    required this.httpClient,
    required this.prefs,
    required this.photos,
  });

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final http.Client httpClient;
  final SharedPreferences prefs;
  final CoverPhotoService photos;
}

class MinhaEstanteApp extends StatelessWidget {
  const MinhaEstanteApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    final catalog = CatalogRepository(
      OpenLibraryService(deps.httpClient),
      CacheService(deps.prefs),
    );
    return MultiProvider(
      providers: [
        Provider.value(value: deps),
        Provider.value(value: catalog),
        ChangeNotifierProvider(
          create: (_) =>
              AuthViewModel(AuthRepository(AuthService(deps.auth), catalog)),
        ),
      ],
      child: MaterialApp(
        title: 'Minha Estante',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6B4E31)),
          useMaterial3: true,
        ),
        home: const AuthGate(),
      ),
    );
  }
}

/// Decide entre a tela de login e a área autenticada conforme a sessão.
/// Ao fazer logout, a área protegida é descartada automaticamente.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    if (!auth.initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = auth.user;
    if (user == null) return const LoginView();

    final deps = context.read<AppDependencies>();
    final catalog = context.read<CatalogRepository>();
    final shelf = ShelfRepository(deps.firestore, user.uid);
    return MultiProvider(
      key: ValueKey(user.uid),
      providers: [
        Provider.value(value: shelf),
        Provider.value(
          value: CoverRepository(deps.photos, deps.prefs, user.uid),
        ),
        ChangeNotifierProvider(create: (_) => ShelfViewModel(shelf)),
        ChangeNotifierProvider(create: (_) => SearchViewModel(catalog, shelf)),
      ],
      child: const HomeView(),
    );
  }
}
