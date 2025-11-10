import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../services/supa.dart';

// ⬇️ Diálogo para mostrar resultados similares
class _SimilarResultsDialog extends StatelessWidget {
  final List<Map<String, dynamic>> results;
  final BuildContext parentContext;

  const _SimilarResultsDialog({
    required this.results,
    required this.parentContext,
  });

  void _openRecommendedNote(String noteId) {
    // ⬇️ VALIDAR QUE EL noteId NO ESTÉ VACÍO
    if (noteId.isEmpty) {
      ScaffoldMessenger.of(parentContext).showSnackBar(
        const SnackBar(content: Text('Este documento no se puede abrir (ID vacío)')),
      );
      return;
    }
    
    // Cerrar el diálogo de recomendaciones y navegar en un solo paso
    Navigator.of(parentContext).pushReplacement( // ← CERRAR Y REEMPLAZAR EN UN SOLO PASO
      MaterialPageRoute(
        builder: (context) => EditorPage(noteId: noteId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.auto_awesome, color: Colors.green[700], size: 24),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Documentos relacionados',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: results.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search_off, size: 64, color: Colors.grey[300]),
                    const SizedBox(height: 16),
                    Text(
                      'No se encontraron documentos similares',
                      style: TextStyle(color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                itemCount: results.length,
                itemBuilder: (context, i) {
                  final r = results[i];
                  final similarityValue = (r['similarity'] as double?) ?? 0.0;
                  final similarityPercent = similarityValue * 100;
                  final content = (r['content'] as String?)?.trim() ?? '';
                  final preview = content.length > 100 
                      ? '${content.substring(0, 100)}...' 
                      : content;
                  final noteTitle = (r['note_title'] as String?) ?? 'Sin título';
                  final noteId = (r['note_id'] as String?) ?? '';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.white, Colors.green[50]!.withOpacity(0.3)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green[100]!),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: InkWell(
                      onTap: noteId.isNotEmpty ? () => _openRecommendedNote(noteId) : null,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.green[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(Icons.description, color: Colors.green[700], size: 18),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    noteTitle,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green[600],
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${similarityPercent.toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              preview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.trending_up, size: 14, color: Colors.green[600]),
                                const SizedBox(width: 4),
                                Text(
                                  'Similitud alta',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.green[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Spacer(),
                                Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey[400]),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded),
          label: const Text('Cerrar'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
        ),
      ],
    );
  }
}

class EditorPage extends StatefulWidget {
  final String noteId;
  const EditorPage({super.key, required this.noteId});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  bool _loading = true;
  bool _saving = false;
  String _text = '';
  String? _pageId;

  final TextEditingController _controller = TextEditingController();
  final FocusNode _editorFocus = FocusNode();

  String? _imageUrl;
  bool _showImage = true;
  bool _isEditing = false;

  // ⬇️ Variables para título editable
  String _noteTitle = '';
  final TextEditingController _titleController = TextEditingController();
  bool _editingTitle = false;

  @override
  void initState() {
    super.initState();
    _editorFocus.addListener(() {
      if (mounted) {
        setState(() => _isEditing = _editorFocus.hasFocus);
      }
    });
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
    });
    try {
      print('🔹 [Editor] Cargando páginas para nota: ${widget.noteId}');
      final pages = await Supa.fetchPages(widget.noteId);
      print('✅ [Editor] ${pages.length} páginas encontradas');
      
      // ⬇️ Cargar título de la nota
      final noteData = await Supa.client
          .from('notes')
          .select('title, source_image_url')
          .eq('id', widget.noteId)
          .single();
      
      _noteTitle = (noteData['title'] ?? 'Sin título') as String;
      _titleController.text = _noteTitle;
      
      if (pages.isEmpty) {
        _pageId = null;
        _text = '';
        _controller.text = '';
        _imageUrl = null;
        print('ℹ️ [Editor] No hay páginas en esta nota');
      } else {
        final p = pages.first;
        _pageId = p['id'] as String?;
        _text = (p['ocr_text'] ?? '') as String;
        _controller.text = _text;
        _imageUrl = p['source_image_url'] as String?;
        print('✅ [Editor] Página cargada - ID: $_pageId, Texto: ${_text.length} chars');
      }

      if ((_imageUrl == null || _imageUrl!.isEmpty)) {
        if (noteData['source_image_url'] != null && 
            (noteData['source_image_url'] as String).isNotEmpty) {
          _imageUrl = noteData['source_image_url'] as String;
          print('✅ [Editor] Imagen cargada desde nota: $_imageUrl');
        }
      }
    } catch (e) {
      print('❌ [Editor] Error cargando documento: $e');
      _showSnack('Error cargando documento: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ⬇️ MÉTODO PARA PARSEAR EMBEDDING DE FORMA SEGURA
  List<double> _parseEmbedding(dynamic embedding) {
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

  // ⬇️ FUNCIÓN: Buscar documentos similares CON FILTRO 54%
  Future<void> _showRecommendations() async {
    try {
      // Obtener las páginas de esta nota
      final pages = await Supa.fetchPages(widget.noteId);
      if (pages.isEmpty) {
        _showSnack('Esta nota no tiene páginas para comparar.');
        return;
      }

      // Tomar el embedding de la primera página
      final firstPage = pages.first;
      final embedding = firstPage['ocr_embedding'];
      
      if (embedding == null) {
        _showSnack('Esta nota no tiene embeddings generados.');
        return;
      }

      // ⬇️ USAR MÉTODO SEGURO DE PARSING
      final queryEmbedding = _parseEmbedding(embedding);

      // Buscar páginas similares (excluyendo esta nota)
      final similar = await Supa.matchSimilarPages(
        queryEmbedding,
        k: 10,
        filterNoteId: widget.noteId,
      );

      if (!mounted) return;

      // ⬇️ FILTRAR SOLO SIMILITUD > 54% Y CON noteId VÁLIDO
      final filtered = similar.where((doc) {
        final similarity = (doc['similarity'] as double?) ?? 0.0;
        final noteId = (doc['note_id'] as String?) ?? '';
        return similarity > 0.54 && noteId.isNotEmpty;
      }).toList();

      print('✅ [Recomendaciones] Documentos que pasan filtro 54%: ${filtered.length}');

      if (filtered.isEmpty) {
        _showSnack('No hay documentos con similitud mayor al 54%');
        return;
      }

      // ⬇️ Mostrar diálogo con resultados FILTRADOS
      showDialog(
        context: context,
        builder: (context) => _SimilarResultsDialog(
          results: filtered,
          parentContext: context,
        ),
      );
    } catch (e) {
      _showSnack('Error buscando similares: $e');
    }
  }

  // ⬇️ Método para guardar título
  Future<void> _saveTitle() async {
    final newTitle = _titleController.text.trim();
    if (newTitle.isEmpty) {
      _showSnack('El título no puede estar vacío.');
      return;
    }

    if (newTitle == _noteTitle) {
      setState(() => _editingTitle = false);
      return;
    }

    try {
      print('🔹 [Editor] Guardando título: "$newTitle"');
      await Supa.updateNoteTitle(noteId: widget.noteId, newTitle: newTitle);
      _noteTitle = newTitle;
      setState(() => _editingTitle = false);
      _showSnack('Título actualizado ✅');
    } catch (e) {
      print('❌ [Editor] Error guardando título: $e');
      _showSnack('Error guardando título: $e');
    }
  }

  Future<void> _save() async {
    if (_pageId == null) {
      _showSnack('No hay página para guardar. Crea primero desde "Capturar".');
      return;
    }

    final newText = _controller.text.trim();
    if (newText.isEmpty) {
      _showSnack('El texto está vacío.');
      return;
    }

    if (newText == _text) {
      _showSnack('Sin cambios para guardar.');
      return;
    }

    setState(() => _saving = true);
    try {
      print('🔹 [Editor] Guardando página $_pageId...');
      print('  Texto anterior: ${_text.length} chars');
      print('  Texto nuevo: ${newText.length} chars');
      
      await Supa.updatePageTextAndEmbedding(pageId: _pageId!, newText: newText);
      _text = newText;
      print('✅ [Editor] Página guardada correctamente');

      _showSnack('Guardado ✅ (texto + embedding)');
    } catch (e) {
      print('❌ [Editor] Error al guardar: $e');
      _showSnack('Error al guardar: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ⬇️ MÉTODO MEJORADO PARA VOLVER
  void _goBack() {
    print('🔹 [Editor] Volviendo a biblioteca...');
    // Usar pop con un delay mínimo para evitar conflictos
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        context.pop(true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final hasPage = _pageId != null;
    final showImageEffective =
        _imageUrl != null && _imageUrl!.isNotEmpty && _showImage && !_isEditing;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            tooltip: 'Volver',
            onPressed: _goBack,
          ),
        ),
        actions: [
          // ⬇️ BOTÓN PARA IR DIRECTO A LA BIBLIOTECA
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(Icons.home_rounded, color: Colors.blue[700]),
              tooltip: 'Ir a biblioteca',
              onPressed: () {
                print('🔹 [Editor] Navegando directo a biblioteca...');
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
          ),
          // ⬇️ BOMBILLO - Recomendaciones
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.amber[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              tooltip: 'Buscar documentos similares',
              icon: Icon(Icons.lightbulb, color: Colors.amber[700]),
              onPressed: _showRecommendations,
            ),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Colors.grey[50]!,
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ⬇️ TÍTULO EDITABLE DEBAJO DEL APPBAR - MEJORADO
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _editingTitle
                          ? TextField(
                              controller: _titleController,
                              autofocus: true,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Título de la nota',
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 16,
                                ),
                                prefixIcon: Icon(Icons.title, color: Colors.blue[400]),
                              ),
                              onSubmitted: (_) => _saveTitle(),
                            )
                          : InkWell(
                              onTap: () => setState(() => _editingTitle = true),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 16,
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.description, color: Colors.grey[600], size: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _noteTitle,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: _editingTitle ? Colors.green[50] : Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        onPressed: _editingTitle ? _saveTitle : () => setState(() => _editingTitle = true),
                        icon: Icon(
                          _editingTitle ? Icons.check_rounded : Icons.edit_rounded,
                          color: _editingTitle ? Colors.green[700] : Colors.grey[700],
                        ),
                        tooltip: _editingTitle ? 'Guardar título' : 'Editar título',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (!hasPage)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber[50]!, Colors.orange[50]!],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.orange[200]!),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.info_outline, color: Colors.orange[700], size: 28),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No hay páginas en esta nota',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Vuelve a la biblioteca y usa "Capturar" para crear una.',
                              style: TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              // ⬇️ SECCIÓN DE IMAGEN MEJORADA
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.purple[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.image, color: Colors.purple[700], size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Imagen original',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                        const Spacer(),
                        if (_imageUrl != null && _imageUrl!.isNotEmpty)
                          Container(
                            decoration: BoxDecoration(
                              color: _showImage ? Colors.grey[100] : Colors.green[50],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: TextButton.icon(
                              onPressed: () {
                                setState(() => _showImage = !_showImage);
                                print('🔹 [Editor] Imagen ${_showImage ? 'mostrada' : 'ocultada'}');
                              },
                              icon: Icon(
                                _showImage ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                size: 18,
                                color: _showImage ? Colors.grey[700] : Colors.green[700],
                              ),
                              label: Text(
                                _showImage ? 'Ocultar' : 'Mostrar',
                                style: TextStyle(
                                  color: _showImage ? Colors.grey[700] : Colors.green[700],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (showImageEffective) ...[
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () {
                          _editorFocus.unfocus();
                          print('🔹 [Editor] Mostrando imagen en diálogo');
                          showDialog(
                            context: context,
                            builder: (_) => Dialog(
                              backgroundColor: Colors.black,
                              insetPadding: const EdgeInsets.all(12),
                              child: Stack(
                                children: [
                                  InteractiveViewer(
                                    minScale: 0.5,
                                    maxScale: 5,
                                    child: Image.network(
                                      _imageUrl!,
                                      fit: BoxFit.contain,
                                      loadingBuilder: (c, child, p) =>
                                          p == null
                                              ? child
                                              : const Center(
                                                  child: CircularProgressIndicator(
                                                    color: Colors.white,
                                                  ),
                                                ),
                                      errorBuilder: (c, e, s) => const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(16),
                                          child: Text(
                                            'No se pudo cargar la imagen',
                                            style: TextStyle(color: Colors.white),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 16,
                                    right: 16,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                      child: IconButton(
                                        icon: const Icon(Icons.close, color: Colors.white),
                                        onPressed: () => Navigator.pop(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        child: Hero(
                          tag: 'image_${widget.noteId}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              height: 240,
                              width: double.infinity,
                              child: Stack(
                                children: [
                                  Image.network(
                                    _imageUrl!,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    loadingBuilder: (c, child, p) =>
                                        p == null
                                            ? child
                                            : Center(
                                                child: CircularProgressIndicator(
                                                  value: p.expectedTotalBytes != null
                                                      ? p.cumulativeBytesLoaded / p.expectedTotalBytes!
                                                      : null,
                                                ),
                                              ),
                                    errorBuilder: (c, e, s) =>
                                        Container(
                                          color: Colors.grey[100],
                                          child: const Center(
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.broken_image, size: 48, color: Colors.grey),
                                                SizedBox(height: 8),
                                                Text('Sin imagen'),
                                              ],
                                            ),
                                          ),
                                        ),
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.zoom_in, color: Colors.white, size: 16),
                                          SizedBox(width: 4),
                                          Text(
                                            'Toca para ampliar',
                                            style: TextStyle(color: Colors.white, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // ⬇️ EDITOR DE TEXTO MEJORADO
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      TextField(
                        controller: _controller,
                        focusNode: _editorFocus,
                        expands: true,
                        maxLines: null,
                        textAlignVertical: TextAlignVertical.top,
                        keyboardType: TextInputType.multiline,
                        scrollPadding: const EdgeInsets.only(bottom: 120),
                        onTapOutside: (_) => _editorFocus.unfocus(),
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          letterSpacing: 0.2,
                        ),
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.grey[200]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.blue[300]!, width: 2),
                          ),
                          hintText: 'Edita tu transcripción aquí...',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 16,
                          ),
                          contentPadding: const EdgeInsets.all(20),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                      if (!_isEditing && _text.isEmpty)
                        Positioned(
                          top: 20,
                          left: 20,
                          right: 20,
                          child: IgnorePointer(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(Icons.edit_note, size: 64, color: Colors.grey[300]),
                                const SizedBox(height: 16),
                                Text(
                                  'Toca para comenzar a escribir',
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // ⬇️ BOTÓN GUARDAR MEJORADO
              SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 8),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _saving 
                          ? [Colors.grey[300]!, Colors.grey[400]!]
                          : [Colors.blue[500]!, Colors.blue[700]!],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: _saving 
                            ? Colors.grey[300]!.withOpacity(0.3)
                            : Colors.blue[300]!.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.save_rounded, color: Colors.white, size: 24),
                    label: Text(
                      _saving ? 'Guardando...' : 'Guardar cambios',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    print('🔹 [Editor] Dispose - Cerrando editor');
    _editorFocus.dispose();
    _controller.dispose();
    _titleController.dispose();
    super.dispose();
  }
}