// lib/screens/login_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'dashboard_screen.dart';
import 'admin_dashboard.dart';
import 'worker_dashboard.dart';
import '../utils/translations.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool isLoading = false;
  bool _obscurePassword = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> loginUser() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        // ── STEP 1: Check ADMINS collection (new separate collection) ──
        final adminDoc = await FirebaseFirestore.instance
            .collection("admins")
            .doc(user.uid)
            .get();

        if (adminDoc.exists) {
          print("DEBUG: Admin found in admins collection");
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const AdminDashboard()));
          return;
        }

        // ── STEP 2: Check WORKERS collection ──
        final workerDoc = await FirebaseFirestore.instance
            .collection("workers")
            .doc(user.uid)
            .get();

        if (workerDoc.exists) {
          print("DEBUG: Worker found in workers collection");
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const WorkerDashboard()));
          return;
        }

        // ── STEP 3: Check USERS collection (residents only) ──
        final userDoc = await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get();

        if (userDoc.exists && userDoc.data() != null) {
          final role = userDoc.data()!["role"] ?? "";
          print("DEBUG ROLE (users): $role");

          if (role == "resident") {
            Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => const DashboardScreen()));
            return;
          }
        }

        // ── STEP 4: Nothing matched ──
        _showSnack(t("role_not_found"), isError: true);
      }
    } on FirebaseAuthException catch (e) {
      String message = t("login_failed");
      if (e.code == 'user-not-found') message = t("no_account_email");
      if (e.code == 'wrong-password')  message = t("incorrect_password");
      _showSnack(message, isError: true);
    } catch (e) {
      _showSnack(t("something_wrong"), isError: true);
    }

    setState(() => isLoading = false);
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white, size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor:
            isError ? const Color(0xFFD32F2F) : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1B5E20), Color(0xFF2E7D32), Color(0xFF388E3C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // ── Logo ────────────────────────────
                          Container(
                            width: 90, height: 90,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.4), width: 2),
                            ),
                            child: const Icon(Icons.eco_rounded,
                                size: 48, color: Colors.white),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            "CleanCity",
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t("waste_monitoring"),
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withOpacity(0.8),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 40),

                          // ── White card ───────────────────────
                          Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t("welcome_back"),
                                      style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1B5E20))),
                                  const SizedBox(height: 4),
                                  Text(t("sign_in_account"),
                                      style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey[500])),
                                  const SizedBox(height: 28),

                                  // Email field
                                  TextFormField(
                                    controller: emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    style: const TextStyle(fontSize: 15),
                                    decoration: InputDecoration(
                                      labelText: t("email_address"),
                                      labelStyle: TextStyle(
                                          color: Colors.grey[600], fontSize: 14),
                                      prefixIcon: const Icon(Icons.email_outlined,
                                          color: Color(0xFF388E3C), size: 20),
                                      filled: true,
                                      fillColor: const Color(0xFFF1F8E9),
                                      border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: BorderSide.none),
                                      focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(
                                              color: Color(0xFF388E3C), width: 1.5)),
                                      errorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(
                                              color: Color(0xFFD32F2F))),
                                      focusedErrorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(
                                              color: Color(0xFFD32F2F), width: 1.5)),
                                      contentPadding: const EdgeInsets.symmetric(
                                          vertical: 16, horizontal: 16),
                                    ),
                                    validator: (value) =>
                                        value == null || !value.contains('@')
                                            ? t("enter_valid_email")
                                            : null,
                                  ),
                                  const SizedBox(height: 16),

                                  // Password field
                                  TextFormField(
                                    controller: passwordController,
                                    obscureText: _obscurePassword,
                                    style: const TextStyle(fontSize: 15),
                                    decoration: InputDecoration(
                                      labelText: t("password"),
                                      labelStyle: TextStyle(
                                          color: Colors.grey[600], fontSize: 14),
                                      prefixIcon: const Icon(
                                          Icons.lock_outline_rounded,
                                          color: Color(0xFF388E3C), size: 20),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          color: Colors.grey[500], size: 20,
                                        ),
                                        onPressed: () => setState(() =>
                                            _obscurePassword = !_obscurePassword),
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFF1F8E9),
                                      border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: BorderSide.none),
                                      focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(
                                              color: Color(0xFF388E3C), width: 1.5)),
                                      errorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(
                                              color: Color(0xFFD32F2F))),
                                      focusedErrorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(
                                              color: Color(0xFFD32F2F), width: 1.5)),
                                      contentPadding: const EdgeInsets.symmetric(
                                          vertical: 16, horizontal: 16),
                                    ),
                                    validator: (value) =>
                                        value == null || value.length < 6
                                            ? t("min_6_chars")
                                            : null,
                                  ),
                                  const SizedBox(height: 28),

                                  // Sign In button
                                  SizedBox(
                                    width: double.infinity,
                                    height: 52,
                                    child: isLoading
                                        ? const Center(
                                            child: CircularProgressIndicator(
                                              color: Color(0xFF2E7D32),
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : ElevatedButton(
                                            onPressed: loginUser,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFF2E7D32),
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14)),
                                            ),
                                            child: Text(
                                              t("sign_in"),
                                              style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.5),
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            t("cleancity_rights"),
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.5)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}