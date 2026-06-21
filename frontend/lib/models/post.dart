import 'comment.dart';

class Post {
  final String id;
  final String title;
  final String content;
  final String? codeSnippet;
  final String postType; // ERROR, SOLUTION, OPEN_SOURCE, EXTERNAL_DEVTO
  final String? language;
  final DateTime createdAt;
  final String? userId;
  final PostAuthor author;
  final List<String> tags;
  final int commentsCount;
  final int reactionsCount;
  bool userHasReacted;
  final List<Comment> comments;

  // External properties (for Dev.to)
  final String? externalUrl;
  final String? coverImage;

  Post({
    required this.id,
    required this.title,
    required this.content,
    this.codeSnippet,
    required this.postType,
    this.language,
    required this.createdAt,
    this.userId,
    required this.author,
    required this.tags,
    required this.commentsCount,
    required this.reactionsCount,
    this.userHasReacted = false,
    this.externalUrl,
    this.coverImage,
    this.comments = const [],
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    // Determine author
    PostAuthor authorInfo;
    if (json['postType'] == 'EXTERNAL_DEVTO') {
      final devtoUser = json['user'] as Map<String, dynamic>?;
      authorInfo = PostAuthor(
        id: '',
        username: devtoUser?['name'] ?? 'Dev.to Author',
        fullName: devtoUser?['name'] ?? 'Dev.to Author',
        avatarUrl: devtoUser?['profileImage'] as String?,
      );
    } else {
      final nativeUser = json['user'] as Map<String, dynamic>?;
      authorInfo = PostAuthor(
        id: nativeUser?['id'] ?? '',
        username: nativeUser?['username'] ?? 'Anonymous',
        fullName: nativeUser?['fullName'] ?? 'Anonymous',
        avatarUrl: nativeUser?['avatarUrl'] as String?,
      );
    }

    // Determine tags
    List<String> tagNames = [];
    if (json['tags'] != null) {
      tagNames = (json['tags'] as List).map((t) {
        if (t is String) return t;
        if (t is Map) return (t['name'] ?? '') as String;
        return '';
      }).where((s) => s.isNotEmpty).toList();
    }

    // Determine comments count
    int cCount = 0;
    if (json['_count'] != null && json['_count']['comments'] != null) {
      cCount = json['_count']['comments'] as int;
    } else if (json['comments'] != null) {
      cCount = (json['comments'] as List).length;
    }

    // Determine reactions count
    int rCount = 0;
    if (json['_count'] != null && json['_count']['reactions'] != null) {
      rCount = json['_count']['reactions'] as int;
    } else if (json['reactions'] != null) {
      rCount = (json['reactions'] as List).length;
    }

    // Parse comments
    List<Comment> commentList = [];
    if (json['comments'] != null) {
      commentList = (json['comments'] as List)
          .map((c) => Comment.fromJson(c as Map<String, dynamic>))
          .toList();
    }

    return Post(
      id: json['id'] as String,
      title: json['title'] as String,
      content: (json['content'] ?? json['description'] ?? '') as String,
      codeSnippet: json['codeSnippet'] as String?,
      postType: json['postType'] as String,
      language: json['language'] as String?,
      createdAt: DateTime.parse(json['createdAt'] ?? json['publishedAt'] ?? DateTime.now().toIso8601String()),
      userId: json['userId'] as String?,
      author: authorInfo,
      tags: tagNames,
      commentsCount: cCount,
      reactionsCount: rCount,
      userHasReacted: (json['userHasReacted'] as bool?) ?? false,
      externalUrl: json['url'] as String?,
      coverImage: json['coverImage'] as String?,
      comments: commentList,
    );
  }
}

class PostAuthor {
  final String id;
  final String username;
  final String fullName;
  final String? avatarUrl;

  PostAuthor({
    required this.id,
    required this.username,
    required this.fullName,
    this.avatarUrl,
  });
}
