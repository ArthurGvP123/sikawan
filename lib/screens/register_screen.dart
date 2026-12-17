import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/subtle_background.dart';
import '../widgets/double_back_pop_scope.dart'; // Import wrapper
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  final String? preFillEmail;
  final String? preFillName;
  final bool isGoogleRedirect;

  const RegisterScreen({
    super.key, 
    this.preFillEmail, 
    this.preFillName, 
    this.isGoogleRedirect = false
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _instansiController = TextEditingController();
  final _passwordController = TextEditingController();
  
  final AuthService _auth = AuthService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    if (widget.preFillEmail != null) _emailController.text = widget.preFillEmail!;
    if (widget.preFillName != null) _nameController.text = widget.preFillName!;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _instansiController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (_emailController.text.isEmpty || 
        _passwordController.text.isEmpty || 
        _instansiController.text.isEmpty || 
        _nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Harap lengkapi semua data!"))
      );
      return;
    }

    setState(() => _isLoading = true);

    final user = await _auth.registerAccount(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      name: _nameController.text.trim(),
      institution: _instansiController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (user != null) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const HomeScreen()), 
        (Route<dynamic> route) => false
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Pendaftaran gagal. Silakan coba lagi."))
      );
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
                  constraints: const BoxConstraints(maxWidth: 420, maxHeight: 680),
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        "Daftar Akun", 
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 40, 
                          fontWeight: FontWeight.w900, 
                          color: AppColors.blue600, 
                          letterSpacing: -2.0
                        ),
                      ).animate().fadeIn().slideY(begin: 0.1, end: 0),
                      
                      const Text(
                        "Lengkapi data profil Anda", 
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black45, fontSize: 13),
                      ),
                      
                      const SizedBox(height: 40),

                      TextField(
                        controller: _nameController, 
                        decoration: InputDecoration(
                          hintText: 'Nama Lengkap', 
                          prefixIcon: const Icon(Icons.person_pin_rounded, size: 18),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      TextField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          hintText: 'Email',
                          prefixIcon: const Icon(Icons.email_rounded, size: 18),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      TextField(
                        controller: _instansiController, 
                        decoration: InputDecoration(
                          hintText: 'Instansi', 
                          prefixIcon: const Icon(Icons.school_rounded, size: 18),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          prefixIcon: const Icon(Icons.key_rounded, size: 18),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                      
                      const SizedBox(height: 40),
                      
                      SiKawanButton(
                        text: "Daftar",
                        isLoading: _isLoading,
                        onPressed: _handleRegister,
                      ),
                      
                      const SizedBox(height: 20),
                      
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Batal dan Kembali", 
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 13)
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