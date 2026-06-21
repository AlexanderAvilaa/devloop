import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize API service (loads cached credentials and sets base url based on platform)
  await ApiService.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DevLoop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      // If we have a cached session, jump straight to HomeScreen; otherwise show LoginScreen
      home: ApiService.token != null ? const HomeScreen() : const LoginScreen(),
    );
  }
}
