import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late Future<List<dynamic>> _reposFuture;
  final _user = ApiService.currentUser;

  @override
  void initState() {
    super.initState();
    _fetchRepos();
  }

  void _fetchRepos() {
    setState(() {
      _reposFuture = ApiService.getGitHubRepos(_user?.username ?? '');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Center(child: Text('Usuario no autenticado'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Profile Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: AppTheme.secondary,
                    backgroundImage: _user.avatarUrl != null ? NetworkImage(_user.avatarUrl!) : null,
                    child: _user.avatarUrl == null
                        ? Text(
                            _user.username.isNotEmpty ? _user.username[0].toUpperCase() : 'U',
                            style: const TextStyle(color: AppTheme.primary, fontSize: 36, fontWeight: FontWeight.bold),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _user.fullName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 22),
                  ),
                  Text(
                    '@${_user.username}',
                    style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _user.bio ?? 'Sin biografía en el perfil.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // GitHub Repos Section Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              children: const [
                Icon(Icons.folder_special, color: AppTheme.primary),
                SizedBox(width: 8),
                Text(
                  'Repositorios de GitHub',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // GitHub Repos List
          FutureBuilder<List<dynamic>>(
            future: _reposFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final repos = snapshot.data ?? [];
              if (repos.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        const Icon(Icons.info_outline, color: AppTheme.textMuted, size: 36),
                        const SizedBox(height: 12),
                        Text(
                          'No se encontraron repositorios públicos en GitHub para el usuario "${_user.username}"',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: repos.length,
                itemBuilder: (context, index) {
                  final repo = repos[index];
                  final name = repo['name'] ?? 'Repository';
                  final description = repo['description'] ?? 'Sin descripción';
                  final language = repo['language'] ?? 'N/A';
                  final stars = repo['stargazers_count'] ?? 0;
                  final forks = repo['forks_count'] ?? 0;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    color: AppTheme.secondary.withOpacity(0.3),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppTheme.textLight, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Language
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.secondary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  language,
                                  style: const TextStyle(color: Colors.white, fontSize: 11),
                                ),
                              ),

                              // Stars & Forks
                              Row(
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.star_border, size: 16, color: Colors.amberAccent),
                                      const SizedBox(width: 4),
                                      Text('$stars', style: const TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                  const SizedBox(width: 16),
                                  Row(
                                    children: [
                                      const Icon(Icons.fork_right, size: 16, color: Colors.blueAccent),
                                      const SizedBox(width: 4),
                                      Text('$forks', style: const TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
