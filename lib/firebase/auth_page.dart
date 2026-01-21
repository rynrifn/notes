import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firestore_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _emailC = TextEditingController();
  final _passC = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailC.dispose();
    _passC.dispose();
    super.dispose();
  }

  void _error(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _auth(bool register) async {
    final email = _emailC.text.trim();
    final pass = _passC.text.trim();

    if (email.isEmpty || pass.length < 6) {
      _error('Email & password minimal 6 karakter');
      return;
    }

    setState(() => _loading = true);

    try {
      final auth = FirebaseAuth.instance;
      UserCredential cred;

      if (register) {
        cred = await auth.createUserWithEmailAndPassword(
          email: email,
          password: pass,
        );
      } else {
        cred = await auth.signInWithEmailAndPassword(
          email: email,
          password: pass,
        );
      }

      final user = cred.user!;
      await FirestoreService.instance.upsertUser(
        uid: user.uid,
        email: user.email,
      );
    } on FirebaseAuthException catch (e) {
      _error(e.message ?? 'Auth error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _emailC,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: _passC,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 16),
            if (_loading) const CircularProgressIndicator(),
            ElevatedButton(
              onPressed: _loading ? null : () => _auth(false),
              child: const Text('Login'),
            ),
            OutlinedButton(
              onPressed: _loading ? null : () => _auth(true),
              child: const Text('Register'),
            ),
          ],
        ),
      ),
    );
  }
}
