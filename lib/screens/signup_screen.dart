// lib/screens/signup_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/translations.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final phoneController = TextEditingController();
  final areaController = TextEditingController();
  final cityController = TextEditingController();
  final pincodeController = TextEditingController();
  bool isLoading = false;

  Future<void> signupUser() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      isLoading = true;
    });

    try {
      // ✅ CREATE USER IN AUTH
      UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final user = userCredential.user;

      // ✅ SAVE DATA USING UID (IMPORTANT)
      await FirebaseFirestore.instance
          .collection("users")
          .doc(user!.uid)
          .set({
        "name": nameController.text.trim(),
        "email": emailController.text.trim(),
        "phone": phoneController.text.trim(),
        "area": areaController.text.trim(),
        "city": cityController.text.trim(),
        "pincode": pincodeController.text.trim(),
        "role": "resident",
        "createdAt": Timestamp.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t("signup_successful"))),
      );

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String message = t("signup_failed");
      if (e.code == 'email-already-in-use') {
        message = t("email_already_exists");
      } else if (e.code == 'weak-password') {
        message = t("password_too_weak");
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t("error_occurred"))),
      );
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    phoneController.dispose();
    areaController.dispose();
    cityController.dispose();
    pincodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(t("signup_title")),
            backgroundColor: Colors.green,
          ),
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: ListView(
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(labelText: t("full_name")),
                    validator: (value) =>
                        value == null || value.isEmpty ? t("enter_name") : null,
                  ),
                  TextFormField(
                    controller: emailController,
                    decoration: InputDecoration(labelText: t("email")),
                    validator: (value) =>
                        value == null || !value.contains('@')
                            ? t("enter_valid_email2")
                            : null,
                  ),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: InputDecoration(labelText: t("password")),
                    validator: (value) =>
                        value == null || value.length < 6
                            ? t("min_6_chars")
                            : null,
                  ),
                  TextFormField(
                    controller: phoneController,
                    decoration: InputDecoration(labelText: t("phone_number")),
                    keyboardType: TextInputType.phone,
                    validator: (value) =>
                        value == null || value.length != 10
                            ? t("enter_valid_phone")
                            : null,
                  ),
                  TextFormField(
                    controller: areaController,
                    decoration: InputDecoration(labelText: t("area_village")),
                    validator: (value) =>
                        value == null || value.isEmpty ? t("enter_area") : null,
                  ),
                  TextFormField(
                    controller: cityController,
                    decoration: InputDecoration(labelText: t("city")),
                    validator: (value) =>
                        value == null || value.isEmpty ? t("enter_city") : null,
                  ),
                  TextFormField(
                    controller: pincodeController,
                    decoration: InputDecoration(labelText: t("pincode")),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        value == null || value.length != 6
                            ? t("enter_valid_pincode")
                            : null,
                  ),
                  const SizedBox(height: 30),
                  isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: signupUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.all(15),
                          ),
                          child: Text(t("register")),
                        ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}