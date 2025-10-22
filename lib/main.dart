import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:nutrigenie/screens/dashboard_screen.dart';
import 'package:nutrigenie/screens/login_screen.dart';
import 'package:nutrigenie/screens/quiz_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriGenie',
      theme: ThemeData(
        fontFamily: 'Roboto',
        primarySwatch: Colors.orange,
        scaffoldBackgroundColor: Colors.black,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Colors.white),
        ),
      ),
      home: FutureBuilder(
        future: SharedPreferences.getInstance(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final prefs = snapshot.data!;
            final hasTakenQuiz = prefs.getBool('hasTakenQuiz') ?? false;
            final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
            final hasSkippedLogin = prefs.getBool('hasSkippedLogin') ?? false;
            
            if (!hasTakenQuiz) {
              return const QuizScreen();
            } else if (!isLoggedIn && !hasSkippedLogin) {
              return const LoginScreen();
            } else {
              return const DashboardScreen();
            }
          }
          return const CircularProgressIndicator();
        },
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/dashboard': (context) => const DashboardScreen(),
      },
    );
  }
}