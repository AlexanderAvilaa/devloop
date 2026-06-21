import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

class PostCreatorTab extends StatefulWidget {
  const PostCreatorTab({super.key});

  @override
  State<PostCreatorTab> createState() => _PostCreatorTabState();
}

class _PostCreatorTabState extends State<PostCreatorTab> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _codeController = TextEditingController();
  final _langController = TextEditingController();
  final _tagsController = TextEditingController();

  String _selectedType = 'ERROR';
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _codeController.dispose();
    _langController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Parse tags
      final List<String> tags = _tagsController.text
          .split(',')
          .map((t) => t.trim())
          .filter((t) => t.isNotEmpty)
          .toList();

      await ApiService.createPost(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        postType: _selectedType,
        codeSnippet: _codeController.text.trim().isEmpty ? null : _codeController.text.trim(),
        language: _langController.text.trim().isEmpty ? null : _langController.text.trim(),
        tags: tags,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Publicación creada con éxito!')),
        );
        // Clear all fields
        _titleController.clear();
        _contentController.clear();
        _codeController.clear();
        _langController.clear();
        _tagsController.clear();
        setState(() {
          _selectedType = 'ERROR';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Crear Publicación',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 20),

                // Post Type selector
                DropdownButtonFormField<String>(
                  value: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de Publicación',
                    prefixIcon: Icon(Icons.category_outlined, color: AppTheme.textMuted),
                  ),
                  dropdownColor: AppTheme.surface,
                  items: const [
                    DropdownMenuItem(value: 'ERROR', child: Text('BUG / ERROR')),
                    DropdownMenuItem(value: 'SOLUTION', child: Text('SOLUCIÓN')),
                    DropdownMenuItem(value: 'OPEN_SOURCE', child: Text('OPEN SOURCE')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedType = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Title
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Título de la publicación',
                    prefixIcon: Icon(Icons.title, color: AppTheme.textMuted),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor ingresa un título';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Content
                TextFormField(
                  controller: _contentController,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Contenido (Soporta Markdown)',
                    prefixIcon: Icon(Icons.notes, color: AppTheme.textMuted),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor escribe el contenido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Code Snippet
                TextFormField(
                  controller: _codeController,
                  maxLines: 4,
                  style: AppTheme.codeStyle(color: Colors.white70),
                  decoration: const InputDecoration(
                    labelText: 'Fragmento de Código (Opcional)',
                    prefixIcon: Icon(Icons.code, color: AppTheme.textMuted),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),

                // Language
                TextFormField(
                  controller: _langController,
                  decoration: const InputDecoration(
                    labelText: 'Lenguaje de Programación (Opcional)',
                    prefixIcon: Icon(Icons.terminal, color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 16),

                // Tags
                TextFormField(
                  controller: _tagsController,
                  decoration: const InputDecoration(
                    labelText: 'Etiquetas (Separadas por comas)',
                    hintText: 'ej. flutter, dart, prisma',
                    prefixIcon: Icon(Icons.local_offer_outlined, color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 24),

                // Submit Button
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                        onPressed: _handleSubmit,
                        child: const Text('PUBLICAR'),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension _IterableFilter<T> on Iterable<T> {
  Iterable<T> filter(bool Function(T) test) => where(test);
}
