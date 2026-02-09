import 'package:finchat_analyzer/screens/home_screen.dart';
import 'package:finchat_analyzer/screens/auth_screen.dart';
import 'package:finchat_analyzer/screens/splash_screen.dart';
import 'package:finchat_analyzer/providers/auth_provider.dart';
import 'package:finchat_analyzer/theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://lnjndfodyzvxbxfgfrun.supabase.co',
    anonKey: 'sb_publishable_Z2i1P9W9m1UVVOQTlx3qLw_ru2EL2uF',
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(
        title: 'FinChat Analyzer',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    
    if (authProvider.isLoading) {
      return const SplashScreen();
    }
    
    if (authProvider.user != null) {
      return const HomeScreen();
    }
    
    return const AuthScreen();
  }
}