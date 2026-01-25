import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login.dart';
// ignore: unused_import
import 'main_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Supabase
  await Supabase.initialize(
    url: "https://kpnyucckosdseppkzygk.supabase.co",
    anonKey:
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imtwbnl1Y2Nrb3Nkc2VwcGt6eWdrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTc5MTQ2ODgsImV4cCI6MjA3MzQ5MDY4OH0.ciMZwzc8eUmZfMx7QtBF8H3AMX-Dj4uQD1kUd-9mHTE",
  );

  runApp(const ExpenseSplitterApp());
}

class ExpenseSplitterApp extends StatelessWidget {
  const ExpenseSplitterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Expense Splitter",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: GoogleFonts.newsreaderTextTheme(),
        primarySwatch: Colors.blue,
      ),
      home: const AuthGate(),
    );
  }
}

/// ✅ AuthGate: Decides whether to show LoginPage or MainPage
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ??
            Supabase.instance.client.auth.currentSession;

        if (session != null) {
          final username = session.user.userMetadata?['username'] ??
              session.user.email?.split('@').first ??
              "User";
          return MainPage(username: username);
        } else {
          return const LoginPage();
        }
      },
    );
  }
}

/// ✅ Example MainPage with Logout Button
class MainPage extends StatelessWidget {
  final String username;
  const MainPage({super.key, required this.username});

  Future<void> _logout(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Welcome, $username"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: Center(
        child: Text(
          "Hello $username 👋\nYou're logged in!",
          textAlign: TextAlign.center,
          style: GoogleFonts.newsreader(fontSize: 24),
        ),
      ),
    );
  }
}
