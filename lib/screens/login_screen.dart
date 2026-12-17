import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/subtle_background.dart';
import '../widgets/double_back_pop_scope.dart'; // Import wrapper
import 'welcome_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthService _auth = AuthService();
  
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message), 
        backgroundColor: Colors.redAccent, 
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _handleEmailLogin() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showError("Email dan password wajib diisi.");
      return;
    }
    setState(() => _isLoading = true);
    final user = await _auth.loginWithEmail(_emailController.text.trim(), _passwordController.text);
    
    if (!mounted) return;
    setState(() => _isLoading = false);
    
    if (user != null) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WelcomeScreen()));
    } else {
      _showError("Login gagal. Periksa kembali email dan password Anda.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return DoubleBackPopScope( // Bungkus Scaffold
      child: Scaffold(
        backgroundColor: AppColors.bgSoft,
        body: Stack(
          children: [
            const SubtleAnimatedBackground(),
            Center(
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 400, maxHeight: 500),
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        "SiKawan", 
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 52, 
                          fontWeight: FontWeight.w900, 
                          color: AppColors.blue600, 
                          letterSpacing: -2.5
                        ),
                      ).animate().fadeIn(duration: 800.ms).scale(curve: Curves.easeOutBack),
                      
                      const Text(
                        "Masuk ke Portal KKG", 
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black45, fontSize: 14, fontWeight: FontWeight.w500),
                      ).animate().fadeIn(delay: 400.ms),
                      
                      const SizedBox(height: 50),
                      
                      TextField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          hintText: 'Alamat Email',
                          prefixIcon: const Icon(Icons.alternate_email_rounded, size: 20),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                      ),
                      
                      const SizedBox(height: 16),
                      
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          prefixIcon: const Icon(Icons.lock_person_rounded, size: 20),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      
                      SiKawanButton(
                        text: "Masuk",
                        isLoading: _isLoading,
                        onPressed: _handleEmailLogin,
                      ),
                      
                      const SizedBox(height: 40),
                      
                      TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                        child: RichText(
                          text: TextSpan(
                            text: "Belum punya akun? ",
                            style: const TextStyle(color: Colors.grey, fontSize: 14),
                            children: [
                              TextSpan(
                                text: "Daftar Akun",
                                style: TextStyle(color: AppColors.blue600, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}