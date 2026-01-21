import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get android {
    return const FirebaseOptions(
      apiKey: "...",
      appId: "...",
      messagingSenderId: "...",
      projectId: "...",
    );
  }
}
