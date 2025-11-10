import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class Supa {
  static SupabaseClient get client => Supabase.instance.client;

  // ---------- AUTH ----------
  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signUp({
    required String email,
    required String password,
  }) async {
    await client.auth.signUp(email: email, password: password);
  }

  static Future<void> signOut() => client.auth.signOut();

  static User? get currentUser => client.auth.currentUser;

  // ---------- NOTAS ----------
  static Future<String> createNote({
    required String title,
    String language = 'auto',
    String? sourceImageUrl,
  }) async {
    final uid = currentUser?.id;
    if (uid == null) throw StateError('No autenticado');

    final row = await client
        .from('notes')
        .insert({
          'user_id': uid,
          'title': title,
          'language': language,
          'source_image_url': sourceImageUrl,
        })
        .select('id')
        .single();

    return row['id'] as String;
  }

  static Future<void> updateNoteMeta({
    required String noteId,
    String? newTitle,
    String? newSourceImageUrl,
  }) async {
    final payload = <String, dynamic>{};
    if (newTitle != null) payload['title'] = newTitle;
    if (newSourceImageUrl != null)
      payload['source_image_url'] = newSourceImageUrl;
    payload['updated_at'] = DateTime.now().toUtc().toIso8601String();

    await client.from('notes').update(payload).eq('id', noteId);
  }

  // ⬇️ Método para actualizar solo el título
  static Future<void> updateNoteTitle({
    required String noteId,
    required String newTitle,
  }) async {
    await client
        .from('notes')
        .update({
          'title': newTitle,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', noteId);
  }

  // ⬇️ Método para actualizar el contenido de la nota y su fecha
  static Future<void> updateNoteContent({
    required String noteId,
  }) async {
    await client
        .from('notes')
        .update({
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', noteId);
  }

  // ---------- PÁGINAS ----------
  static Future<String> addPage({
    required String noteId,
    required String text,
    int pageNumber = 1,
  }) async {
    final row = await client
        .from('note_pages')
        .insert({
          'note_id': noteId,
          'page_number': pageNumber,
          'ocr_text': text,
        })
        .select('id')
        .single();

    return row['id'] as String;
  }

  /// Inserta página con texto + embedding + (opcional) imagen
  static Future<String> addPageWithEmbedding({
    required String noteId,
    required String text,
    int pageNumber = 1,
    String? imageUrl,
  }) async {
    try {
      print('🔹 [addPageWithEmbedding] Iniciando...');
      print('  noteId: $noteId');
      print('  text length: ${text.length}');
      print('  pageNumber: $pageNumber');
      print('  imageUrl: $imageUrl');

      print('🔹 [addPageWithEmbedding] Generando embedding...');
      final embedding = await embedText(text);
      print(
        '✅ [addPageWithEmbedding] Embedding generado: ${embedding.length} dims',
      );

      // ⬇️ CONVERTIR A JSON STRING PARA CONSISTENCIA
      final embeddingJson = json.encode(embedding);

      print('🔹 [addPageWithEmbedding] Insertando en base de datos...');
      final row = await client
          .from('note_pages')
          .insert({
            'note_id': noteId,
            'page_number': pageNumber,
            'ocr_text': text,
            'ocr_embedding': embeddingJson, // ⬅️ Ahora siempre como JSON
            if (imageUrl != null) 'source_image_url': imageUrl,
          })
          .select('id')
          .single();

      final pageId = row['id'] as String;
      print('✅ [addPageWithEmbedding] Página guardada con ID: $pageId');

      return pageId;
    } catch (e, stack) {
      print('❌ [addPageWithEmbedding] Error: $e');
      print('Stack: $stack');
      rethrow;
    }
  }

  static Future<String> uploadPageImage({
    required String noteId,
    required int pageNumber,
    required File file,
  }) async {
    final user = client.auth.currentUser;
    if (user == null) throw StateError('No autenticado');

    final bytes = await file.readAsBytes();
    final path =
        'users/${user.id}/notes/$noteId/pages/${pageNumber}_${DateTime.now().millisecondsSinceEpoch}.jpg';

    await client.storage
        .from('pages')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );

    return client.storage.from('pages').getPublicUrl(path);
  }

  static Future<List<Map<String, dynamic>>> fetchNotes() async {
    final res = await client
        .from('notes')
        .select('id, title, updated_at')  // ← SOLO estos campos que existen
        .order('updated_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  static Future<List<Map<String, dynamic>>> fetchPages(String noteId) async {
    final res = await client
        .from('note_pages')
        .select('id, page_number, ocr_text, ocr_embedding, source_image_url')
        .eq('note_id', noteId)
        .order('page_number');
    return List<Map<String, dynamic>>.from(res);
  }

  // ---------- IA EMBEDDINGS (Gemini API - 768 dimensiones) ----------
  static Future<List<double>> embedText(String text) async {
    final geminiKey = dotenv.env['GEMINI_API_KEY'];
    if (geminiKey == null || geminiKey.isEmpty) {
      throw '❌ Falta la variable GEMINI_API_KEY en el archivo .env';
    }

    try {
      print('🔹 [embedText] Llamando a Gemini API...');
      print(
        '  Texto a embedar: ${text.substring(0, text.length > 50 ? 50 : text.length)}...',
      );

      // Usar text-embedding-004 que genera 768 dimensiones
      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/text-embedding-004:embedContent?key=$geminiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': 'models/text-embedding-004',
          'content': {
            'parts': [
              {'text': text},
            ],
          },
        }),
      );

      print('🔹 [embedText] Status code: ${response.statusCode}');

      if (response.statusCode != 200) {
        print('❌ [embedText] Respuesta Gemini: ${response.body}');
        throw 'Gemini API respondió con código ${response.statusCode}: ${response.body}';
      }

      final data = jsonDecode(response.body);
      final List<dynamic> values = data['embedding']['values'];

      if (values.isEmpty) throw 'Gemini devolvió un embedding vacío';

      print(
        '✅ [embedText] Gemini embedding generado (${values.length} dimensiones)',
      );
      return values.map((e) => (e as num).toDouble()).toList();
    } catch (e, stack) {
      print('❌ [embedText] Error: $e');
      print('Stack: $stack');
      rethrow;
    }
  }

  static Future<void> updatePageTextAndEmbedding({
    required String pageId,
    required String newText,
  }) async {
    final embedding = await embedText(newText);
    // ⬇️ CONVERTIR A JSON STRING PARA CONSISTENCIA
    final embeddingJson = json.encode(embedding);

    try {
      await client
          .from('note_pages')
          .update({'ocr_text': newText, 'ocr_embedding': embeddingJson})
          .eq('id', pageId);
    } on PostgrestException catch (e) {
      throw StateError('No se pudo guardar el embedding: ${e.message}');
    }
  }

  // ---------- BORRADOS ----------
  static Future<void> deletePage(String pageId) async {
    await client.from('note_pages').delete().eq('id', pageId);
  }

  static Future<void> deleteNote(String noteId) async {
    await client.from('note_pages').delete().eq('note_id', noteId);
    await client.from('notes').delete().eq('id', noteId);
  }

  // ---------- RPC Similaridad ----------
  static Future<List<Map<String, dynamic>>> matchSimilarPages(
    List<double> queryEmbedding, {
    int k = 5,
    String? excludeId,
    String? filterNoteId,
  }) async {
    try {
      print('🔹 [matchSimilarPages] Buscando páginas similares...');
      print('  k: $k');
      print('  excludeId: $excludeId');
      print('  filterNoteId: $filterNoteId');

      final rpc = await client.rpc(
        'match_similar_pages',
        params: {
          'query_embedding': queryEmbedding,
          'match_count': k,
          'exclude_id': excludeId,
          'filter_note_id': filterNoteId,
        },
      );

      print('🔹 [matchSimilarPages] RPC respondió');

      final List<Map<String, dynamic>> base = List<Map<String, dynamic>>.from(
        rpc as List,
      );

      print('  Resultados base: ${base.length}');

      if (base.isEmpty) return [];

      final ids = base.map((r) => r['page_id'] as String).toList();
      print('  IDs a buscar: $ids');

      final pages = await client
          .from('note_pages')
          .select('id, note_id, page_number, ocr_text, notes(title)')
          .inFilter('id', ids);

      final pageIndex = {
        for (final m in List<Map<String, dynamic>>.from(pages))
          m['id'] as String: m,
      };

      final results = base
          .map((r) {
            final pid = r['page_id'] as String;
            final p = pageIndex[pid];
            if (p == null) return null;
            return {
              'page_id': pid,
              'similarity': (r['similarity'] as num).toDouble(),
              'content': (p['ocr_text'] as String?) ?? '',
              'page_number': p['page_number'],
              'note_title': (p['notes']?['title']) ?? 'Documento',
              'note_id': p['note_id'],
            };
          })
          .whereType<Map<String, dynamic>>()
          .toList();

      print(
        '✅ [matchSimilarPages] ${results.length} páginas similares encontradas',
      );

      return results;
    } on PostgrestException catch (e) {
      print('❌ [matchSimilarPages] Error RPC: ${e.message}');
      throw StateError('RPC falló: ${e.message}');
    }
  }
}