// lib/app.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

// Importaciones sin alias
import 'features/notes/pages/library_page.dart';
import 'features/notes/pages/capture_page.dart';
import 'features/notes/pages/editor_page.dart';
import 'features/auth/register_page.dart';
import 'features/auth/login_page.dart';

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, __) => const LibraryPage()),
        GoRoute(path: '/capture', builder: (_, __) => const CapturePage()),
        GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
        GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
        GoRoute(
          path: '/editor/:id',
          builder: (_, s) => EditorPage(noteId: s.pathParameters['id']!),
        ),
      ],
    );

    final theme = ThemeData(
      useMaterial3: true,
      colorSchemeSeed: Colors.indigo,
      textTheme: GoogleFonts.poppinsTextTheme(),
    );

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'EduLens',
      theme: theme,
      routerConfig: router,
    );
  }
}