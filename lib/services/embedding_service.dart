import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';

class EmbeddingService {
  EmbeddingService._();
  static final EmbeddingService I = EmbeddingService._();

  final _sp = Supabase.instance.client;

  /// Llama a la Edge Function `embed_text` y devuelve el vector (384 dims).
  Future<List<double>> embedText(String text) async {
    final res = await _sp.functions.invoke(
      'embed_text',               // <-- nombre de tu Edge Function
      body: {'text': text},
    );

    final data = res.data as Map<String, dynamic>;
    final raw = (data['vector'] as List);
    return raw.map((e) => (e as num).toDouble()).toList();
  }

  /// Actualiza la fila en note_pages con el vector recibido.
  /// FORZAMOS a que se guarde como JSON string para consistencia
  Future<void> saveEmbedding({
    required String pageId,
    required List<double> vector384,
  }) async {
    // Convertir a JSON string para consistencia
    final embeddingJson = json.encode(vector384);
    
    await _sp
        .from('note_pages')
        .update({'ocr_embedding': embeddingJson})
        .eq('id', pageId);
  }

  /// Flujo completo: genera embedding y lo guarda.
  Future<void> embedAndSave({
    required String pageId,
    required String text,
  }) async {
    final vec = await embedText(text);
    if (vec.length != 384) {
      throw Exception('Vector recibido no tiene 384 dimensiones (${vec.length}).');
    }
    await saveEmbedding(pageId: pageId, vector384: vec);
  }

  /// Método helper para parsear embedding seguro
  static List<double> parseEmbedding(dynamic embedding) {
    if (embedding == null) throw Exception('Embedding es nulo');
    
    if (embedding is String) {
      // Si viene como string, parsear desde JSON
      final parsed = json.decode(embedding) as List;
      return parsed.map((e) => (e as num).toDouble()).toList();
    } else if (embedding is List) {
      // Si ya es lista, usar directamente
      return embedding.map((e) => (e as num).toDouble()).toList();
    } else {
      throw Exception('Tipo de embedding no soportado: ${embedding.runtimeType}');
    }
  }
}