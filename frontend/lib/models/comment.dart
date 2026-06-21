import 'post.dart';

class Comment {
  final String id;
  final String content;
  final DateTime createdAt;
  final String postId;
  final String userId;
  final PostAuthor user;

  Comment({
    required this.id,
    required this.content,
    required this.createdAt,
    required this.postId,
    required this.userId,
    required this.user,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    final u = json['user'] as Map<String, dynamic>?;
    return Comment(
      id: json['id'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      postId: json['postId'] as String,
      userId: json['userId'] as String,
      user: PostAuthor(
        id: u?['id'] ?? '',
        username: u?['username'] ?? 'Anonymous',
        fullName: u?['fullName'] ?? 'Anonymous',
        avatarUrl: u?['avatarUrl'] as String?,
      ),
    );
  }
}
