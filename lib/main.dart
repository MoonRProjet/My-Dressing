import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'core/main_nav_screen.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: MyDressingApp()));
}

// Transformé en ConsumerWidget pour permettre à Riverpod d'écouter les données
class MyDressingApp extends ConsumerWidget {
  const MyDressingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // On écoute l'état de l'authentification en temps réel
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      title: 'MyDressing',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      // authState.when gère automatiquement les 3 états d'un flux asynchrone
      home: authState.when(
        data: (user) {
          if (user != null) {
            return const MainNavScreen(); // Connecté -> accès à l'app
          }
          return const AuthScreen(); // Déconnecté -> retour au login
        },
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, trace) => Scaffold(body: Center(child: Text('Erreur: $e'))),
      ),
    );
  }
}
