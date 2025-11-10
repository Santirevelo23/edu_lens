import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🧩 1) Cargar variables del archivo .env con manejo de errores
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("⚠️ No se pudo cargar .env: $e");
  }

  // 🧠 2) Leer claves de Supabase desde el .env
  final url = dotenv.env['SUPABASE_URL'];
  final anon = dotenv.env['SUPABASE_ANON_KEY'];

  // 🧠 3) Validar claves antes de iniciar
  if (url == null || anon == null || url.isEmpty || anon.isEmpty) {
    runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Text(
            '❌ Falta configurar .env correctamente (SUPABASE_URL / SUPABASE_ANON_KEY).',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ));
    return;
  }

  // 🚀 4) Inicializar Supabase con las variables cargadas
  await Supabase.initialize(url: url, anonKey: anon);

  // 🧩 5) Confirmar que GEMINI está configurado (ya no OpenAI)
  final geminiKey = dotenv.env['GEMINI_API_KEY'];
  if (geminiKey == null || geminiKey.isEmpty) {
    debugPrint("⚠️ Falta configurar GEMINI_API_KEY en tu .env");
  } else {
    debugPrint("✅ Clave de Gemini cargada correctamente");
  }

  // 🟢 6) Ejecutar la app
  runApp(const AppRoot());
}
