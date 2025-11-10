import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../services/supa.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  bool _loading = true;
  bool _redirecting = false;
  List<Map<String, dynamic>> _notes = [];

  Future<void> _ensureAuthAndLoad() async {
    if (_redirecting) return;
    
    setState(() => _loading = true);
    try {
      if (Supa.currentUser == null) {
        _redirecting = true;
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.go('/login');
          });
        }
        return;
      }
      final notes = await Supa.fetchNotes();
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _loading = false;
        _redirecting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _redirecting = false;
      });
      _showSnack('Error: $e');
    }
  }

  Future<void> _signOut() async {
    await Supa.signOut();
    if (!mounted) return;
    context.go('/login');
    _showSnack('Sesión cerrada.');
  }

  @override
  void initState() {
    super.initState();
    _ensureAuthAndLoad();
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  String _formatDate(dynamic date) {
    try {
      final dt = date is DateTime ? date : DateTime.parse(date.toString());
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return '';
    }
  }

  String _getMonthYear(dynamic date) {
    try {
      final dt = date is DateTime ? date : DateTime.parse(date.toString());
      final months = [
        'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
        'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
      ];
      return '${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return 'Sin fecha';
    }
  }

  // NUEVO: Obtener preview del contenido de las páginas
  Future<String> _getNotePreview(String noteId) async {
    try {
      final pages = await Supa.fetchPages(noteId);
      if (pages.isEmpty) return 'Sin contenido';
      
      // Concatenar texto de todas las páginas
      final allText = pages.map((page) => page['ocr_text'] as String?).where((text) => text != null && text.isNotEmpty).join(' ');
      
      if (allText.isEmpty) return 'Sin contenido';
      
      // Limpiar y truncar
      final cleanText = allText.replaceAll(RegExp(r'\s+'), ' ').trim();
      return cleanText.length > 100 
          ? '${cleanText.substring(0, 100)}...' 
          : cleanText;
    } catch (e) {
      return 'Error al cargar contenido';
    }
  }

  Map<String, List<Map<String, dynamic>>> _groupNotesByMonth() {
    final grouped = <String, List<Map<String, dynamic>>>{};
    
    for (final note in _notes) {
      final monthYear = _getMonthYear(note['updated_at']);
      grouped.putIfAbsent(monthYear, () => []);
      grouped[monthYear]!.add(note);
    }
    
    final sortedKeys = grouped.keys.toList()
      ..sort((a, b) {
        try {
          return DateTime.parse(b.split(' ')[1] + '-${_getMonthNumber(b.split(' ')[0])}-01')
              .compareTo(DateTime.parse(a.split(' ')[1] + '-${_getMonthNumber(a.split(' ')[0])}-01'));
        } catch (_) {
          return 0;
        }
      });
    
    final sortedMap = <String, List<Map<String, dynamic>>>{};
    for (final key in sortedKeys) {
      grouped[key]!.sort((a, b) {
        try {
          final dateA = a['updated_at'] is DateTime ? a['updated_at'] : DateTime.parse(a['updated_at'].toString());
          final dateB = b['updated_at'] is DateTime ? b['updated_at'] : DateTime.parse(b['updated_at'].toString());
          return dateB.compareTo(dateA);
        } catch (_) {
          return 0;
        }
      });
      sortedMap[key] = grouped[key]!;
    }
    
    return sortedMap;
  }

  String _getMonthNumber(String month) {
    final months = {
      'Enero': '01', 'Febrero': '02', 'Marzo': '03', 'Abril': '04',
      'Mayo': '05', 'Junio': '06', 'Julio': '07', 'Agosto': '08',
      'Septiembre': '09', 'Octubre': '10', 'Noviembre': '11', 'Diciembre': '12'
    };
    return months[month] ?? '01';
  }

  @override
  Widget build(BuildContext context) {
    final groupedNotes = _groupNotesByMonth();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue[400]!, Colors.blue[600]!],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.library_books, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            const Text(
              'Tus notas',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: _signOut,
              icon: Icon(Icons.logout_rounded, color: Colors.red[700]),
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.blue[300]!.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () async {
            final result = await context.push('/capture');
            if (result == true && mounted) {
              await _ensureAuthAndLoad();
            }
          },
          backgroundColor: Colors.blue[600],
          elevation: 0,
          icon: const Icon(Icons.camera_alt_rounded),
          label: const Text(
            'Capturar',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _ensureAuthAndLoad,
              color: Colors.blue[600],
              child: _notes.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.fromLTRB(16, 120, 16, 140),
                      children: [
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(32),
                                decoration: BoxDecoration(
                                  color: Colors.blue[50],
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.library_books_outlined,
                                  size: 80,
                                  color: Colors.blue[300],
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'Aún no tienes documentos',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[700],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Toca el botón "Capturar" para comenzar',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                      children: [
                        ...groupedNotes.entries.expand((entry) {
                          return [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                              child: Text(
                                entry.key,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                            ...entry.value.map((note) {
                              final noteId = note['id'] as String;
                              final title = (note['title'] ?? 'Sin título') as String;
                              final updated = note['updated_at'];
                              final date = _formatDate(updated);

                              return FutureBuilder<String>(
                                future: _getNotePreview(noteId),
                                builder: (context, snapshot) {
                                  final preview = snapshot.data ?? 'Cargando...';
                                  
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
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
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: () async {
                                          // ACTUALIZAR FECHA AL EDITAR
                                          await Supa.updateNoteContent(noteId: noteId);
                                          final res = await context.push('/editor/$noteId');
                                          if (res == true && mounted) {
                                            await _ensureAuthAndLoad();
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [Colors.purple[100]!, Colors.purple[200]!],
                                                  ),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Icon(
                                                  Icons.description_rounded,
                                                  color: Colors.purple[700],
                                                  size: 24,
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      title,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 16,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      preview,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        color: Colors.grey[600],
                                                      ),
                                                      maxLines: 2,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 6),
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          Icons.calendar_today_rounded,
                                                          size: 14,
                                                          color: Colors.grey[500],
                                                        ),
                                                        const SizedBox(width: 6),
                                                        Text(
                                                          date,
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            color: Colors.grey[600],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                decoration: BoxDecoration(
                                                  color: Colors.red[50],
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: IconButton(
                                                  tooltip: 'Eliminar nota',
                                                  icon: Icon(Icons.delete_outline_rounded, color: Colors.red[600]),
                                                  onPressed: () async {
                                                    final ok = await showDialog<bool>(
                                                      context: context,
                                                      builder: (_) => AlertDialog(
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius: BorderRadius.circular(20),
                                                        ),
                                                        title: Row(
                                                          children: [
                                                            Container(
                                                              padding: const EdgeInsets.all(8),
                                                              decoration: BoxDecoration(
                                                                color: Colors.red[50],
                                                                borderRadius: BorderRadius.circular(10),
                                                              ),
                                                              child: Icon(Icons.warning_rounded, color: Colors.red[700]),
                                                            ),
                                                            const SizedBox(width: 12),
                                                            const Text('Eliminar'),
                                                          ],
                                                        ),
                                                        content: const Text(
                                                          '¿Eliminar esta nota y sus páginas?',
                                                          style: TextStyle(fontSize: 15),
                                                        ),
                                                        actions: [
                                                          TextButton(
                                                            onPressed: () => Navigator.pop(context, false),
                                                            child: const Text('Cancelar'),
                                                          ),
                                                          FilledButton(
                                                            onPressed: () => Navigator.pop(context, true),
                                                            style: FilledButton.styleFrom(
                                                              backgroundColor: Colors.red[600],
                                                            ),
                                                            child: const Text('Eliminar'),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                    if (ok == true) {
                                                      await Supa.deleteNote(noteId);
                                                      if (!mounted) return;
                                                      await _ensureAuthAndLoad();
                                                      _showSnack('Eliminado.');
                                                    }
                                                  },
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            }),
                          ];
                        }),
                      ],
                    ),
            ),
    );
  }
}