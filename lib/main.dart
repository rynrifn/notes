import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase/auth_page.dart';
import 'notes_page.dart';
import 'firebase/notif_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // PAKAI google-services.json (TANPA firebase_options.dart)
  await Firebase.initializeApp();

  await NotifService.instance.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Notes Hybrid',
      theme: ThemeData(useMaterial3: true),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (!snapshot.hasData) {
            return const AuthPage();
          }

          return const NotesPage();
        },
      ),
    );
  }
}
