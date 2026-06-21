import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../services/api_service.dart';
import '../models/post.dart';
import '../models/comment.dart';
import '../theme/app_theme.dart';

class PostDetailsScreen extends StatefulWidget {
  final String postId;

  const PostDetailsScreen({super.key, required this.postId});

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  late Future<Post> _postFuture;
  final _commentController = TextEditingController();
  bool _isCommenting = false;

  @override
  void initState() {
    super.initState();
    _loadPostDetails();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _loadPostDetails() {
    setState(() {
      _postFuture = ApiService.getPostDetails(widget.postId);
    });
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isCommenting = true;
    });

    try {
      await ApiService.createComment(widget.postId, text);
      _commentController.clear();
      _loadPostDetails(); // Reload to get the new comment
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCommenting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Publicación'),
      ),
      body: FutureBuilder<Post>(
        future: _postFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                    const SizedBox(height: 16),
                    Text(
                      snapshot.error.toString().replaceAll('Exception: ', ''),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
            );
          }

          final post = snapshot.data;
          if (post == null) {
            return const Center(child: Text('Publicación no encontrada.'));
          }

          return Column(
            children: [
              // Main Post Body & Comments List
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Author info
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: AppTheme.secondary,
                            backgroundImage: post.author.avatarUrl != null ? NetworkImage(post.author.avatarUrl!) : null,
                            child: post.author.avatarUrl == null
                                ? Text(
                                    post.author.username[0].toUpperCase(),
                                    style: const TextStyle(color: AppTheme.primary, fontSize: 12),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(post.author.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              Text('@${post.author.username}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            '${post.createdAt.day}/${post.createdAt.month}/${post.createdAt.year}',
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Title
                      Text(post.title, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 12),

                      // Content Markdown
                      MarkdownBody(
                        data: post.content,
                        styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                          p: TextStyle(color: AppTheme.textLight.withOpacity(0.9), fontSize: 15, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Code Snippet
                      if (post.codeSnippet != null && post.codeSnippet!.trim().isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.tertiary,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.secondary),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Text(
                              post.codeSnippet!,
                              style: AppTheme.codeStyle(fontSize: 12, color: Colors.tealAccent),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Tags
                      if (post.tags.isNotEmpty) ...[
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: post.tags.map((tag) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.secondary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('#$tag', style: const TextStyle(color: AppTheme.primary, fontSize: 11)),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      const Divider(color: AppTheme.secondary, height: 32),

                      // Comments Header
                      Row(
                        children: [
                          const Icon(Icons.mode_comment_outlined, color: AppTheme.primary, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Comentarios (${post.comments.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textLight),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Comments List
                      if (post.comments.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24.0),
                          child: Center(
                            child: Text(
                              'No hay comentarios aún. ¡Sé el primero!',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: post.comments.length,
                          itemBuilder: (context, index) {
                            final Comment comment = post.comments[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              color: AppTheme.secondary.withOpacity(0.3),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 12,
                                          backgroundColor: AppTheme.secondary,
                                          backgroundImage: comment.user.avatarUrl != null
                                              ? NetworkImage(comment.user.avatarUrl!)
                                              : null,
                                          child: comment.user.avatarUrl == null
                                              ? Text(
                                                  comment.user.username.isNotEmpty
                                                      ? comment.user.username[0].toUpperCase()
                                                      : 'U',
                                                  style: const TextStyle(color: AppTheme.primary, fontSize: 8),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          comment.user.fullName,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '@${comment.user.username}',
                                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${comment.createdAt.day}/${comment.createdAt.month}/${comment.createdAt.year}',
                                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 10),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    MarkdownBody(
                                      data: comment.content,
                                      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                                        p: const TextStyle(color: AppTheme.textLight, fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),

              // Comment Input Field at Bottom
              if (!ApiService.isOffline)
                Container(
                  padding: const EdgeInsets.all(12.0),
                  color: AppTheme.tertiary,
                  child: SafeArea(
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            textCapitalization: TextCapitalization.sentences,
                            maxLines: null,
                            decoration: const InputDecoration(
                              hintText: 'Escribe un comentario...',
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        _isCommenting
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : IconButton(
                                icon: const Icon(Icons.send, color: AppTheme.primary),
                                onPressed: _submitComment,
                              ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
