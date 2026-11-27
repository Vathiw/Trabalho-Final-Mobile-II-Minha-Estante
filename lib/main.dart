import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/services/cover_photo_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MinhaEstanteApp(
      deps: AppDependencies(
        auth: FirebaseAuth.instance,
        firestore: FirebaseFirestore.instance,
        httpClient: http.Client(),
        prefs: await SharedPreferences.getInstance(),
        photos: DeviceCoverPhotoService(),
      ),
    ),
  );
}
