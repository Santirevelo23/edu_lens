// lib/features/notes/pages/capture_page.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;

import '../../../services/supa.dart'; 

class CapturePage extends StatefulWidget {
  const CapturePage({super.key});

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> {
  String? _ocrText;
  bool _busy = false;
  bool _savedSomething = false;

  final TextEditingController _manualCtrl = TextEditingController();
  final TextEditingController _titleCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  Uint8List? _previewBytes;
  String? _previewInfo;
  File? _lastImageFile;

  @override
  void initState() {
    super.initState();
    
    _manualCtrl.addListener(() {
      print('📝 TextField cambiado: "${_manualCtrl.text}" (${_manualCtrl.text.length} chars)');
    });

    _titleCtrl.addListener(() {
      print('🏷️ Título cambiado: "${_titleCtrl.text}"');
    });
  }

  @override
  void dispose() {
    _manualCtrl.dispose();
    _titleCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isWeb = kIsWeb;

    return WillPopScope(
      onWillPop: () async {
        context.pop(_savedSomething);
        return false;
      },
      child: Scaffold(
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
              onPressed: () => context.pop(_savedSomething),
            ),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green[400]!, Colors.green[600]!],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Capturar documento',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        body: _busy
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 24),
                    Text(
                      'Procesando...',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.grey[50]!],
                  ),
                ),
                child: SingleChildScrollView(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Campo de título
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
                        child: TextField(
                          controller: _titleCtrl,
                          decoration: InputDecoration(
                            labelText: 'Título del documento',
                            hintText: 'Ingresa un título descriptivo...',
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
                            prefixIcon: Icon(Icons.title_rounded, color: Colors.blue[600]),
                            filled: true,
                            fillColor: Colors.white,
                            counterText: '',
                          ),
                          maxLength: 100,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Advertencia web
                      if (isWeb)
                        Container(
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
                                child: Icon(Icons.web, color: Colors.orange[700], size: 28),
                              ),
                              const SizedBox(width: 16),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'OCR local no disponible en Web',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Usa el cuadro de texto. Ejecuta en Android/iOS para OCR.',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (isWeb) const SizedBox(height: 16),

                      // Botones de captura
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isWeb || _busy
                                      ? [Colors.grey[300]!, Colors.grey[400]!]
                                      : [Colors.blue[400]!, Colors.blue[600]!],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  if (!isWeb && !_busy)
                                    BoxShadow(
                                      color: Colors.blue[300]!.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: isWeb || _busy
                                    ? null
                                    : () => _pickAndOcr(ImageSource.camera),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.camera_alt_rounded, color: Colors.white),
                                label: const Text(
                                  'Cámara',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isWeb || _busy
                                      ? [Colors.grey[300]!, Colors.grey[400]!]
                                      : [Colors.purple[400]!, Colors.purple[600]!],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  if (!isWeb && !_busy)
                                    BoxShadow(
                                      color: Colors.purple[300]!.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: isWeb || _busy
                                    ? null
                                    : () => _pickAndOcr(ImageSource.gallery),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.photo_library_rounded, color: Colors.white),
                                label: const Text(
                                  'Galería',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Preview de imagen
                      if (_previewBytes != null) ...[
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.image_rounded, color: Colors.green[600]),
                                  const SizedBox(width: 8),
                                  Text(
                                    _previewInfo ?? '',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  _previewBytes!,
                                  height: 220,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Campo de texto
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
                        child: TextField(
                          controller: _manualCtrl,
                          decoration: InputDecoration(
                            labelText: 'Texto del documento',
                            hintText: 'Pega tu transcripción o edita el texto OCR...',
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
                            alignLabelWithHint: true,
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.all(20),
                          ),
                          maxLines: 8,
                          keyboardType: TextInputType.multiline,
                          enabled: !_busy,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Texto OCR detectado
                      if ((_ocrText?.isNotEmpty ?? false)) ...[
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.green[50]!, Colors.green[100]!.withOpacity(0.3)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.green[200]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.check_circle, color: Colors.green[700], size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'Texto OCR detectado',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: SelectableText(
                                  _ocrText!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Botón Guardar
                      Container(
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _busy
                                ? [Colors.grey[300]!, Colors.grey[400]!]
                                : [Colors.green[500]!, Colors.green[700]!],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: (_busy ? Colors.grey : Colors.green)[300]!.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: _busy ? null : () {
                            final text = _manualCtrl.text.trim();
                            final title = _titleCtrl.text.trim();
                            
                            if (text.isEmpty) {
                              _snack('Por favor escribe algún texto');
                              return;
                            }

                            if (title.isEmpty) {
                              _snack('Por favor ingresa un título');
                              return;
                            }

                            _save(text, title);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: _busy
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
                            _busy ? 'Guardando...' : 'Guardar documento',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _pickAndOcr(ImageSource source) async {
    if (kIsWeb) {
      _snack('OCR local no disponible en Web.');
      return;
    }

    print('🔹 [OCR] Iniciando captura desde: ${source == ImageSource.camera ? "cámara" : "galería"}');
    setState(() => _busy = true);

    try {
      print('🔹 [OCR] Abriendo selector de imagen...');
      final xfile = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2000,
        maxHeight: 2000,
      );

      if (xfile == null) {
        print('⚠️ [OCR] Usuario canceló selección');
        _snack('No se seleccionó imagen.');
        return;
      }

      print('🔹 [OCR] Imagen seleccionada: ${xfile.path}');

      // Mostrar cropper
      print('🔹 [OCR] Abriendo editor de recorte...');
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: xfile.path,
        compressQuality: 85,
        maxWidth: 2000,
        maxHeight: 2000,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Recortar imagen',
            toolbarColor: Theme.of(context).primaryColor,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: 'Recortar imagen',
            aspectRatioLockEnabled: false,
          ),
        ],
      );

      if (croppedFile == null) {
        print('⚠️ [OCR] Usuario canceló recorte');
        _snack('Recorte cancelado.');
        return;
      }

      print('🔹 [OCR] Imagen recortada: ${croppedFile.path}');

      // Procesar la imagen
      await _processImageForOcr(croppedFile.path);

    } catch (e) {
      print('❌ [OCR] Error: $e');
      _snack('Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _processImageForOcr(String path) async {
    try {
      _lastImageFile = File(path);
      final rawBytes = await _lastImageFile!.readAsBytes();
      final decoded = img.decodeImage(rawBytes);
      
      if (decoded == null) {
        _snack('No pude leer la imagen.');
        return;
      }

      _previewBytes = Uint8List.fromList(img.encodeJpg(decoded, quality: 75));
      _previewInfo = 'Imagen: ${decoded.width}x${decoded.height}';
      setState(() {});

      // Procesar OCR
      final text = await _doOcr(path);
      if (text.trim().isNotEmpty) {
        _setOcr(text);
      } else {
        _snack('No se pudo extraer texto. Intenta de nuevo.');
      }

      // Si no hay título, sugerir uno del texto OCR
      if (_titleCtrl.text.isEmpty && text.trim().isNotEmpty) {
        final suggestedTitle = _generateSuggestedTitle(text);
        _titleCtrl.text = suggestedTitle;
        print('🏷️ Título sugerido automáticamente: "$suggestedTitle"');
      }

    } catch (e) {
      print('❌ [processImageForOcr] Error: $e');
      _snack('Error al procesar imagen.');
    }
  }

  String _generateSuggestedTitle(String text) {
    final lines = text.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.length > 10 && trimmed.length < 60) {
        return trimmed;
      }
    }
    
    // Si no encuentra una línea buena, tomar las primeras palabras
    final words = text.split(' ');
    if (words.length > 3) {
      final firstWords = words.sublist(0, words.length > 4 ? 4 : words.length).join(' ');
      return '$firstWords...';
    }
    
    return 'Documento ${DateTime.now().toString().substring(0, 10)}';
  }

  Future<String> _doOcr(String path) async {
    try {
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final input = InputImage.fromFilePath(path);
      final result = await recognizer.processImage(input);
      await recognizer.close();
      return _cleanBasic(result.text);
    } catch (e) {
      print('❌ [_doOcr] Error: $e');
      return '';
    }
  }

  void _setOcr(String txt) {
    final cleaned = _cleanBasic(txt);
    _ocrText = cleaned;
    _manualCtrl.text = cleaned;
    setState(() {});
  }

  String _cleanBasic(String raw) {
    var t = raw.replaceAll('\r', '').replaceAll('\n', ' ');
    while (t.contains('  ')) t = t.replaceAll('  ', ' ');
    return t.trim();
  }

  Future<void> _save(String text, String title) async {
    final t = text.trim();
    final titleText = title.trim();
    
    if (t.isEmpty) {
      _snack('No hay texto para guardar.');
      return;
    }

    if (titleText.isEmpty) {
      _snack('No hay título para guardar.');
      return;
    }

    print('🔹 [SAVE] Iniciando guardado...');
    print('  Título: "$titleText"');
    print('  Texto length: ${t.length}');
    
    setState(() => _busy = true);

    String? noteId;

    try {
      print('🔹 [SAVE] Creando nota en Supabase...');
      noteId = await Supa.createNote(title: titleText);
      print('✅ [SAVE] Nota creada con ID: $noteId');

      // Subir imagen si existe
      String? imageUrl;
      if (_lastImageFile != null && await _lastImageFile!.exists()) {
        try {
          print('🔹 [SAVE] Subiendo imagen al bucket público...');
          imageUrl = await Supa.uploadPageImage(
            noteId: noteId,
            pageNumber: 1,
            file: _lastImageFile!,
          );
          print('✅ [SAVE] URL pública: $imageUrl');
        } catch (e) {
          print('⚠️ [SAVE] Error subiendo imagen: $e');
          _snack('Imagen no se pudo subir, pero guardando texto...');
        }
      } else {
        print('ℹ️ [SAVE] No hay imagen para subir');
      }

      // Guardar página con embedding
      print('🔹 [SAVE] Guardando página con embedding...');
      await Supa.addPageWithEmbedding(
        noteId: noteId,
        text: t,
        pageNumber: 1,
        imageUrl: imageUrl,
      );
      print('✅ [SAVE] Página guardada exitosamente');

      _savedSomething = true;
      
      print('✅ [SAVE] Guardado completado, volviendo a librería');
      _snack('Documento "$titleText" guardado ✅');
      
      if (mounted) context.pop(true);
      
    } catch (e, stack) {
      print('❌ [SAVE] Error: $e');
      print('Stack trace: $stack');
      _snack('Error al guardar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}