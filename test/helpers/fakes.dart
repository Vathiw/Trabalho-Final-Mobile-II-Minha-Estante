import 'dart:convert';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minha_estante/app.dart';
import 'package:minha_estante/data/services/cover_photo_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Resposta fictícia da Open Library para os testes.
String openLibraryJson(List<Map<String, Object?>> docs) =>
    jsonEncode({'numFound': docs.length, 'docs': docs});

const domCasmurro = {
  'key': '/works/OL1W',
  'title': 'Dom Casmurro',
  'author_name': ['Machado de Assis'],
  'first_publish_year': 1899,
};

const memorias = {
  'key': '/works/OL2W',
  'title': 'Memórias Póstumas de Brás Cubas',
  'author_name': ['Machado de Assis'],
  'first_publish_year': 1881,
};

/// Cliente HTTP falso controlável: [online] = false simula falta de rede.
class FakeOpenLibrary {
  bool online = true;
  int statusCode = 200;
  List<Map<String, Object?>> docs = [domCasmurro, memorias];
  int calls = 0;

  late final http.Client client = MockClient((request) async {
    calls++;
    if (!online) throw http.ClientException('sem rede');
    return http.Response.bytes(
      utf8.encode(openLibraryJson(docs)),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

/// Recurso nativo falso: devolve o resultado configurado.
class FakeCoverPhotoService implements CoverPhotoService {
  PhotoResult cameraResult = const PhotoTaken('/fake/capa.jpg');
  PhotoResult galleryResult = const PhotoTaken('/fake/galeria.jpg');
  final List<String> deleted = [];
  int settingsOpened = 0;

  @override
  Future<PhotoResult> takePhoto() async => cameraResult;

  @override
  Future<PhotoResult> pickFromGallery() async => galleryResult;

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }

  @override
  Future<void> deleteFile(String path) async => deleted.add(path);
}

/// Monta todas as dependências do app com fakes (nada de produção).
class TestEnvironment {
  TestEnvironment._(
    this.deps,
    this.openLibrary,
    this.photos,
    this.firestore,
    this.auth,
  );

  final AppDependencies deps;
  final FakeOpenLibrary openLibrary;
  final FakeCoverPhotoService photos;
  final FakeFirebaseFirestore firestore;
  final MockFirebaseAuth auth;

  static Future<TestEnvironment> create({MockFirebaseAuth? auth}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final openLibrary = FakeOpenLibrary();
    final photos = FakeCoverPhotoService();
    final firestore = FakeFirebaseFirestore();
    final mockAuth = auth ?? MockFirebaseAuth();
    final deps = AppDependencies(
      auth: mockAuth,
      firestore: firestore,
      httpClient: openLibrary.client,
      prefs: prefs,
      photos: photos,
    );
    return TestEnvironment._(deps, openLibrary, photos, firestore, mockAuth);
  }
}
