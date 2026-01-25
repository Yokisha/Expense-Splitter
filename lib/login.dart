import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'signup.dart';
import 'main_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _loading = false;

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showMessage("Enter email and password", Colors.red);
      return;
    }

    setState(() => _loading = true);

    try {
      // ✅ Login using email + password
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (res.session != null) {
        _showMessage("Login successful!", Colors.green);

        // ✅ Navigate to MainPage
        final username = res.user?.userMetadata?['username'] ??
            res.user?.email?.split('@').first ??
            "User";

        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => MainPage(username: username)),
            (route) => false,
          );
        }
      } else {
        _showMessage("Invalid credentials", Colors.red);
      }
    } on AuthException catch (e) {
      _showMessage("Login failed: ${e.message}", Colors.red);
    } catch (e) {
      _showMessage("Unexpected error: $e", Colors.red);
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showMessage(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset("assets/background.jpg", fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.05)),
          SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: CircleAvatar(
                      radius: 60,
                      backgroundImage: const AssetImage("assets/logo.png"),
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Login",
                    style: GoogleFonts.newsreader(
                      fontSize: 50,
                      fontWeight: FontWeight.bold,
                      color: const Color.fromARGB(255, 94, 93, 93),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Email
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: GoogleFonts.newsreader(
                        color: const Color.fromARGB(255, 94, 93, 93)),
                    decoration: _inputDecoration("Email Address"),
                  ),
                  const SizedBox(height: 16),

                  // Password
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    style: GoogleFonts.newsreader(
                        color: const Color.fromARGB(255, 94, 93, 93)),
                    decoration: _inputDecoration("Password"),
                  ),
                  const SizedBox(height: 16),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      side: const BorderSide(color: Color.fromARGB(0, 158, 158, 158)),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _loading ? null : _login,
                    child: _loading
                        ? const CircularProgressIndicator()
                        : Text(
                            "Login",
                            style: GoogleFonts.newsreader(
                              fontSize: 30,
                              fontWeight: FontWeight.w600,
                              color: const Color.fromARGB(255, 69, 69, 69),
                            ),
                          ),
                  ),
                  const SizedBox(height: 22),

                  Text(
                    "Or login with",
                    style: GoogleFonts.newsreader(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundImage: const AssetImage("assets/google.png"),
                        backgroundColor: Colors.transparent,
                      ),
                      const SizedBox(width: 30),
                      CircleAvatar(
                        radius: 28,
                        backgroundImage: const AssetImage("assets/apple.png"),
                        backgroundColor: Colors.transparent,
                      ),
                      const SizedBox(width: 30),
                      CircleAvatar(
                        radius: 28,
                        backgroundImage: const AssetImage("assets/facebook.png"),
                        backgroundColor: Colors.transparent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const SignupPage()),
                      );
                    },
                    child: Text(
                      "Don’t have an account? Sign up here",
                      style: GoogleFonts.newsreader(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
          GoogleFonts.newsreader(color: const Color.fromARGB(255, 94, 93, 93)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color.fromARGB(255, 125, 123, 123)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
            color: Color.fromARGB(255, 125, 123, 123), width: 2),
      ),
    );
  }
}
