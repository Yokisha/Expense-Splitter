import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  bool _obscurePassword = true;
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _loading = false;
  bool _otpSent = false;
  String? _signupEmail;

  /// Step 1: Sign up with email + password
  Future<void> _signUp() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (username.isEmpty || email.isEmpty || password.isEmpty) {
      _showMessage("All fields are required.", Colors.red);
      return;
    }
    if (password != confirmPassword) {
      _showMessage("Passwords do not match.", Colors.red);
      return;
    }

    setState(() => _loading = true);

    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {'username': username}, // save username as metadata
      );

      if (res.user != null) {
        _signupEmail = email;

        setState(() => _otpSent = true);

        _showMessage(
          "OTP has been sent to your email. Enter it below.",
          Colors.green,
        );
      } else {
        _showMessage("Signup failed. Try again.", Colors.red);
      }
    } on AuthException catch (e) {
      _showMessage("Signup failed: ${e.message}", Colors.red);
    } catch (e) {
      _showMessage("Unexpected error: $e", Colors.red);
    } finally {
      setState(() => _loading = false);
    }
  }

  /// Step 2: Verify OTP
  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.isEmpty || _signupEmail == null) {
      _showMessage("Enter OTP", Colors.red);
      return;
    }

    try {
      final res = await Supabase.instance.client.auth.verifyOTP(
        type: OtpType.signup,
        token: otp,
        email: _signupEmail!,
      );

      if (res.session != null) {
        if (!mounted) return;

        _showMessage("Signup successful! You can now log in.", Colors.green);

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      } else {
        _showMessage("OTP verification failed", Colors.red);
      }
    } on AuthException catch (e) {
      _showMessage(e.message, Colors.red);
    } catch (e) {
      _showMessage("Unexpected error: $e", Colors.red);
    }
  }

  void _showMessage(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    super.dispose();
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
                    "Sign Up",
                    style: GoogleFonts.newsreader(
                      fontSize: 50,
                      fontWeight: FontWeight.bold,
                      color: const Color.fromARGB(255, 94, 93, 93),
                    ),
                  ),
                  const SizedBox(height: 30),

                  if (!_otpSent) ...[
                    _buildSignupForm(),
                  ] else ...[
                    _buildOtpForm(),
                  ],

                  const SizedBox(height: 22),
                  Text("Or sign up with",
                      style: GoogleFonts.newsreader(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87)),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                          radius: 28,
                          backgroundImage: const AssetImage("assets/google.png"),
                          backgroundColor: Colors.transparent),
                      const SizedBox(width: 30),
                      CircleAvatar(
                          radius: 28,
                          backgroundImage:
                              const AssetImage("assets/facebook.png"),
                          backgroundColor: Colors.transparent),
                      const SizedBox(width: 30),
                      CircleAvatar(
                          radius: 28,
                          backgroundImage: const AssetImage("assets/apple.png"),
                          backgroundColor: Colors.transparent),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                      );
                    },
                    child: Text("Already have an account? Login",
                        style: GoogleFonts.newsreader(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        )),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Signup form fields
  Widget _buildSignupForm() {
    return Column(
      children: [
        TextField(
          controller: _usernameController,
          style: GoogleFonts.newsreader(
              color: const Color.fromARGB(255, 94, 93, 93)),
          decoration: _inputDecoration("Username"),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          style: GoogleFonts.newsreader(
              color: const Color.fromARGB(255, 94, 93, 93)),
          decoration: _inputDecoration("Email Address"),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          style: GoogleFonts.newsreader(
              color: const Color.fromARGB(255, 94, 93, 93)),
          decoration: _inputDecoration("Password"),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _confirmPasswordController,
          obscureText: _obscurePassword,
          style: GoogleFonts.newsreader(
              color: const Color.fromARGB(255, 94, 93, 93)),
          decoration: _inputDecoration("Confirm Password"),
        ),
        Row(
          children: [
            Checkbox(
              value: _obscurePassword,
              onChanged: (value) {
                setState(() => _obscurePassword = value ?? true);
              },
            ),
            Text("Hide Password",
                style: GoogleFonts.newsreader(fontSize: 14)),
          ],
        ),
        const SizedBox(height: 15),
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
          onPressed: _loading ? null : _signUp,
          child: _loading
              ? const CircularProgressIndicator()
              : Text(
                  "Sign-Up",
                  style: GoogleFonts.newsreader(
                    fontSize: 30,
                    fontWeight: FontWeight.w600,
                    color: const Color.fromARGB(255, 69, 69, 69),
                  ),
                ),
        ),
      ],
    );
  }

  /// OTP verification form
  Widget _buildOtpForm() {
    return Column(
      children: [
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          style: GoogleFonts.newsreader(
              color: const Color.fromARGB(255, 94, 93, 93)),
          decoration: _inputDecoration("Enter OTP"),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _verifyOtp,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            side: const BorderSide(color: Color.fromARGB(0, 158, 158, 158)),
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            "Verify OTP",
            style: GoogleFonts.newsreader(
              fontSize: 30,
              fontWeight: FontWeight.w600,
              color: const Color.fromARGB(255, 69, 69, 69),
            ),
          ),
        ),
      ],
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
