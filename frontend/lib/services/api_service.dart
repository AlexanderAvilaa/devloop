import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/post.dart';
import '../models/comment.dart';

class ApiService {
  // Use 10.0.2.2 for Android Emulator, localhost for iOS/Web/Simulator
  static String baseUrl = Platform.isAndroid ? 'http://10.0.2.2:3000' : 'http://localhost:3000';

  static String? _token;
  static User? _currentUser;
  static bool isOffline = false;

  static String? get token => _token;
  static User? get currentUser => _currentUser;

  // Initialize service, load persisted token and user
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    final userJson = prefs.getString('current_user');
    if (userJson != null) {
      try {
        _currentUser = User.fromJson(jsonDecode(userJson));
      } catch (e) {
        // Corrupted cache
        await prefs.remove('current_user');
      }
    }
  }

  // Save auth data
  static Future<void> _saveAuth(String token, User user) async {
    _token = token;
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('current_user', jsonEncode(user.toJson()));
  }

  // Clear auth data
  static Future<void> logout() async {
    _token = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('current_user');
  }

  // Auth: Login
  static Future<User> login(String loginId, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': loginId.contains('@') ? loginId : null,
          'username': !loginId.contains('@') ? loginId : null,
          'password': password,
        }),
      );

      final body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        isOffline = false;
        final token = body['token'] as String;
        final user = User.fromJson(body['user']);
        await _saveAuth(token, user);
        return user;
      } else {
        throw Exception(body['error'] ?? 'Login failed');
      }
    } on SocketException {
      isOffline = true;
      throw Exception('Sin conexión al servidor. Modo fuera de línea activado.');
    } catch (e) {
      rethrow;
    }
  }

  // Auth: Register
  static Future<User> register({
    required String email,
    required String username,
    required String password,
    required String fullName,
    String? bio,
    String? avatarUrl,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
          'username': username,
          'fullName': fullName,
          'bio': bio,
          'avatarUrl': avatarUrl,
        }),
      );

      final body = jsonDecode(response.body);

      if (response.statusCode == 201) {
        isOffline = false;
        final token = body['token'] as String;
        final user = User.fromJson(body['user']);
        await _saveAuth(token, user);
        return user;
      } else {
        throw Exception(body['error'] ?? 'Registration failed');
      }
    } on SocketException {
      isOffline = true;
      throw Exception('Sin conexión al servidor. No puedes registrarte fuera de línea.');
    } catch (e) {
      rethrow;
    }
  }

  // Feed: Get all posts (combines native and Dev.to)
  static Future<List<Post>> getFeed() async {
    final prefs = await SharedPreferences.getInstance();
    List<Post> localPosts = [];
    List<Post> devtoArticles = [];

    // Helper headers
    final headers = <String, String>{};
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }

    // 1. Fetch native forum posts
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/posts'), headers: headers);
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        localPosts = data.map((json) => Post.fromJson(json)).toList();
        // Save cache
        await prefs.setString('cached_local_posts', response.body);
        isOffline = false;
      } else {
        throw Exception('Failed to load posts');
      }
    } catch (e) {
      isOffline = true;
      // Load from cache
      final cached = prefs.getString('cached_local_posts');
      if (cached != null) {
        final List data = jsonDecode(cached);
        localPosts = data.map((json) => Post.fromJson(json)).toList();
      }
    }

    // 2. Fetch external Dev.to posts (only if online or from cache)
    if (!isOffline) {
      try {
        final response = await http.get(Uri.parse('$baseUrl/api/external/devto'));
        if (response.statusCode == 200) {
          final List data = jsonDecode(response.body);
          devtoArticles = data.map((json) => Post.fromJson(json)).toList();
          // Save cache
          await prefs.setString('cached_devto_posts', response.body);
        }
      } catch (_) {
        // Silently fail or use cache
        final cached = prefs.getString('cached_devto_posts');
        if (cached != null) {
          final List data = jsonDecode(cached);
          devtoArticles = data.map((json) => Post.fromJson(json)).toList();
        }
      }
    } else {
      // Offline: load Dev.to from cache
      final cached = prefs.getString('cached_devto_posts');
      if (cached != null) {
        final List data = jsonDecode(cached);
        devtoArticles = data.map((json) => Post.fromJson(json)).toList();
      }
    }

    // Combine them. To make it organic, let's alternate or merge them sorted by date.
    // Native posts are sorted desc. External are also sorted desc. Let's merge and sort.
    final List<Post> combined = [...localPosts, ...devtoArticles];
    combined.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return combined;
  }

  // Get specific post details (includes comments list)
  static Future<Post> getPostDetails(String id) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/posts/$id'));
      if (response.statusCode == 200) {
        isOffline = false;
        return Post.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to load post details');
      }
    } on SocketException {
      isOffline = true;
      throw Exception('Sin conexión al servidor.');
    } catch (e) {
      rethrow;
    }
  }

  // Create Post
  static Future<Post> createPost({
    required String title,
    required String content,
    required String postType,
    String? codeSnippet,
    String? language,
    List<String>? tags,
  }) async {
    if (_token == null) throw Exception('No autenticado');
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/posts'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({
          'title': title,
          'content': content,
          'postType': postType,
          'codeSnippet': codeSnippet,
          'language': language,
          'tags': tags,
        }),
      );

      final body = jsonDecode(response.body);
      if (response.statusCode == 201) {
        isOffline = false;
        return Post.fromJson(body);
      } else {
        throw Exception(body['error'] ?? 'Failed to create post');
      }
    } on SocketException {
      isOffline = true;
      throw Exception('No tienes conexión a internet para publicar.');
    } catch (e) {
      rethrow;
    }
  }

  // Toggle Reaction
  static Future<bool> toggleReaction(String postId) async {
    if (_token == null) throw Exception('No autenticado');
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/posts/$postId/react'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
      );

      final body = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        isOffline = false;
        return body['reacted'] as bool;
      } else {
        throw Exception(body['error'] ?? 'Reaction error');
      }
    } on SocketException {
      isOffline = true;
      throw Exception('Sin conexión a internet.');
    } catch (e) {
      rethrow;
    }
  }

  // Create Comment
  static Future<Comment> createComment(String postId, String content) async {
    if (_token == null) throw Exception('No autenticado');
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/comments'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({
          'postId': postId,
          'content': content,
        }),
      );

      final body = jsonDecode(response.body);
      if (response.statusCode == 201) {
        isOffline = false;
        return Comment.fromJson(body);
      } else {
        throw Exception(body['error'] ?? 'Comment error');
      }
    } on SocketException {
      isOffline = true;
      throw Exception('Sin conexión a internet.');
    } catch (e) {
      rethrow;
    }
  }

  // Fetch GitHub repos
  static Future<List<dynamic>> getGitHubRepos(String username) async {
    try {
      final response = await http.get(
        Uri.parse('https://api.github.com/users/$username/repos?sort=updated&per_page=6'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as List;
      } else {
        throw Exception('Failed to load GitHub repositories');
      }
    } catch (e) {
      // Return empty list if github fails or offline
      return [];
    }
  }
}
