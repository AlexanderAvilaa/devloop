import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../services/api_service.dart';
import '../../models/post.dart';
import '../../theme/app_theme.dart';
import '../webview_screen.dart';
import '../post_details_screen.dart';

class FeedTab extends StatefulWidget {
  const FeedTab({super.key});

  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  late Future<List<Post>> _feedFuture;

  @override
  void initState() {
    super.initState();
    _refreshFeed();
  }

  void _refreshFeed() {
    setState(() {
      _feedFuture = ApiService.getFeed();
    });
  }

  Future<void> _handleReactionToggle(Post post) async {
    if (post.postType == 'EXTERNAL_DEVTO') return;

    try {
      final reacted = await ApiService.toggleReaction(post.id);
      setState(() {
        post.userHasReacted = reacted;
        // Adjust the local counter for instant feedback
        if (reacted) {
          post.reactionsCount;
        }
      });
      // Refresh to pull latest counts
      _refreshFeed();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  Color _getPostTypeColor(String type) {
    switch (type) {
      case 'ERROR':
        return Colors.redAccent;
      case 'SOLUTION':
        return Colors.greenAccent;
      case 'OPEN_SOURCE':
        return Colors.blueAccent;
      default:
        return AppTheme.primary;
    }
  }

  String _getPostTypeLabel(String type) {
    switch (type) {
      case 'ERROR':
        return 'BUG / ERROR';
      case 'SOLUTION':
        return 'SOLUCIÓN';
      case 'OPEN_SOURCE':
        return 'OPEN SOURCE';
      case 'EXTERNAL_DEVTO':
        return 'DEV.TO ARTICLE';
      default:
        return type;
    }
  }

  IconData _getPostTypeIcon(String type) {
    switch (type) {
      case 'ERROR':
        return Icons.bug_report;
      case 'SOLUTION':
        return Icons.task_alt;
      case 'OPEN_SOURCE':
        return Icons.folder_open;
      default:
        return Icons.article;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Offline Banner
        if (ApiService.isOffline)
          Container(
            color: Colors.orangeAccent,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.wifi_off, color: Colors.black87, size: 16),
                SizedBox(width: 8),
                Text(
                  'Modo sin conexión',
                  style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),

        // Feed List
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              _refreshFeed();
              await _feedFuture;
            },
            color: AppTheme.primary,
            child: FutureBuilder<List<Post>>(
              future: _feedFuture,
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
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: _refreshFeed,
                            child: const Text('REINTENTAR'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final posts = snapshot.data ?? [];
                if (posts.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hay publicaciones en el feed.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  itemCount: posts.length,
                  itemBuilder: (context, index) {
                    final post = posts[index];
                    final isExternal = post.postType == 'EXTERNAL_DEVTO';

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: InkWell(
                        onTap: () {
                          if (isExternal) {
                            if (post.externalUrl != null) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => WebViewScreen(
                                    url: post.externalUrl!,
                                    title: post.title,
                                  ),
                                ),
                              );
                            }
                          } else {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => PostDetailsScreen(postId: post.id),
                              ),
                            ).then((_) => _refreshFeed());
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Author & Type Header
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppTheme.secondary,
                                    backgroundImage: post.author.avatarUrl != null
                                        ? NetworkImage(post.author.avatarUrl!)
                                        : null,
                                    child: post.author.avatarUrl == null
                                        ? Text(
                                            post.author.username.isNotEmpty
                                                ? post.author.username[0].toUpperCase()
                                                : 'U',
                                            style: const TextStyle(color: AppTheme.primary, fontSize: 12),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          post.author.fullName,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                        Text(
                                          '@${post.author.username}',
                                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Badge for type
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: _getPostTypeColor(post.postType).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _getPostTypeColor(post.postType).withOpacity(0.3),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _getPostTypeIcon(post.postType),
                                          size: 12,
                                          color: _getPostTypeColor(post.postType),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _getPostTypeLabel(post.postType),
                                          style: TextStyle(
                                            color: _getPostTypeColor(post.postType),
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // Title
                              Text(
                                post.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),

                              // Content (Markdown)
                              MarkdownBody(
                                data: post.content.length > 180
                                    ? '${post.content.substring(0, 180)}...'
                                    : post.content,
                                styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                                  p: TextStyle(color: AppTheme.textLight.withOpacity(0.9), fontSize: 14),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Code Snippet (if any)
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
                                const SizedBox(height: 12),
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
                                      child: Text(
                                        '#$tag',
                                        style: const TextStyle(color: AppTheme.primary, fontSize: 11),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 14),
                              ],

                              const Divider(color: AppTheme.secondary, height: 1),
                              const SizedBox(height: 8),

                              // Actions Footer
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // Reactions (Hide or disable for external posts)
                                  isExternal
                                      ? const SizedBox(width: 8)
                                      : InkWell(
                                          onTap: () => _handleReactionToggle(post),
                                          borderRadius: BorderRadius.circular(8),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  post.userHasReacted ? Icons.favorite : Icons.favorite_border,
                                                  color: post.userHasReacted ? Colors.redAccent : AppTheme.textMuted,
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  '${post.reactionsCount}',
                                                  style: TextStyle(
                                                    color: post.userHasReacted ? Colors.redAccent : AppTheme.textMuted,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                  // Comments
                                  Row(
                                    children: [
                                      const Icon(Icons.mode_comment_outlined, color: AppTheme.textMuted, size: 20),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${post.commentsCount}',
                                        style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                      ),
                                    ],
                                  ),

                                  // Date
                                  Text(
                                    '${post.createdAt.day}/${post.createdAt.month}/${post.createdAt.year}',
                                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
