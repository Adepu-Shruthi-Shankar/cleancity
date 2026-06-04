// lib/screens/complaint_screen.dart

import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geocoding/geocoding.dart';
import '../utils/translations.dart';

class ComplaintScreen extends StatefulWidget {
  const ComplaintScreen({super.key});

  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {
  File? imageFile;
  String locationText   = "Choose Location";
  String selectedWaste  = "Plastic Waste";
  double? selectedLat;
  double? selectedLng;
  String? selectedAddress;
  bool isLoading = false;

  // ── Theme ──────────────────────────────────────────────────
  static const _green900 = Color(0xFF1B5E20);
  static const _green700 = Color(0xFF2E7D32);
  static const _green500 = Color(0xFF388E3C);
  static const _green50  = Color(0xFFF1F8E9);

  final List<String> wasteTypes = [
    "Plastic Waste",
    "Organic Waste",
    "Paper & Cardboard",
    "E-Waste",
    "Glass",
    "Street Dirt/Debris",
  ];

  // ── Waste type icons ───────────────────────────────────────
  IconData _wasteIcon(String type) {
    switch (type) {
      case "Plastic Waste":      return Icons.water_drop_outlined;
      case "Organic Waste":      return Icons.compost_outlined;
      case "Paper & Cardboard":  return Icons.newspaper_outlined;
      case "E-Waste":            return Icons.devices_outlined;
      case "Glass":              return Icons.wine_bar_outlined;
      default:                   return Icons.delete_sweep_outlined;
    }
  }

  // ── Pick image ─────────────────────────────────────────────
  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 40,  // ✅ compress to stay under Firestore 1MB limit
      maxWidth: 800,
    );
    if (picked != null) setState(() => imageFile = File(picked.path));
  }

  // ── Get current location ───────────────────────────────────
  Future<void> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) return;

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    List<Placemark> placemarks =
        await placemarkFromCoordinates(position.latitude, position.longitude);

    Placemark place = placemarks[0];
    String fullAddress =
        "${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.postalCode}, ${place.country}";

    setState(() {
      selectedLat     = position.latitude;
      selectedLng     = position.longitude;
      selectedAddress = fullAddress;
    });

    Navigator.pop(context);
  }

  // ── Location bottom sheet ──────────────────────────────────
  void openLocationPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final controller = TextEditingController();
        return Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  t("select_location_title"),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _green900,
                  ),
                ),
                const SizedBox(height: 16),
                // Search field
                TextField(
                  controller: controller,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: t("type_address"),
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    prefixIcon: const Icon(Icons.search, color: _green500, size: 20),
                    filled: true,
                    fillColor: _green50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _green500, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 12),
                // Current location tile
                _locationOptionTile(
                  icon: Icons.my_location_rounded,
                  iconColor: _green700,
                  bgColor: _green50,
                  title: t("use_current_location"),
                  subtitle: t("detect_gps"),
                  onTap: getCurrentLocation,
                ),
                const SizedBox(height: 8),
                // Manual entry tile
                _locationOptionTile(
                  icon: Icons.edit_location_alt_rounded,
                  iconColor: const Color(0xFF1565C0),
                  bgColor: const Color(0xFFE3F2FD),
                  title: t("use_typed_address"),
                  subtitle: t("enter_address_manually"),
                  onTap: () {
                    if (controller.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        _styledSnack(t("please_type_address"), isError: true),
                      );
                      return;
                    }
                    setState(() {
                      locationText    = controller.text;
                      selectedAddress = controller.text;
                    });
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _locationOptionTile({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Submit complaint ───────────────────────────────────────
  Future<void> submitComplaint() async {
    if (imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        _styledSnack(t("please_attach_image"), isError: true),
      );
      return;
    }

    if (selectedAddress == null && locationText == "Choose Location") {
      ScaffoldMessenger.of(context).showSnackBar(
        _styledSnack(t("please_select_location"), isError: true),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final user   = FirebaseAuth.instance.currentUser;
      final bytes  = await imageFile!.readAsBytes();
      final base64Image = base64Encode(bytes);

      await FirebaseFirestore.instance.collection("complaints").add({
        "userId":      user!.uid,
        "title":       selectedWaste,
        "status":      "pending",
        "latitude":    selectedLat,
        "longitude":   selectedLng,
        "address":     selectedAddress ?? locationText,
        "createdAt":   Timestamp.now(),
        "imageBase64": base64Image,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        _styledSnack(t("complaint_registered")),
      );

      Navigator.pop(context);
    } catch (e) {
      print("ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        _styledSnack(t("something_wrong_try"), isError: true),
      );
    }

    setState(() => isLoading = false);
  }

  SnackBar _styledSnack(String message, {bool isError = false}) {
    return SnackBar(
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
      backgroundColor: isError ? const Color(0xFFD32F2F) : _green700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    );
  }

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F5),
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.report_problem_outlined, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  t("register_complaint"),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            backgroundColor: _green700,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Section: Image ───────────────────────────────
                _sectionLabel(t("waste_image"), Icons.camera_alt_outlined),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: pickImage,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: imageFile == null ? _green50 : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: imageFile == null
                            ? _green500.withOpacity(0.4)
                            : Colors.transparent,
                        width: 2,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      ),
                      boxShadow: imageFile != null
                          ? [BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            )]
                          : [],
                    ),
                    child: imageFile == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 60, height: 60,
                                decoration: BoxDecoration(
                                  color: _green500.withOpacity(0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.add_photo_alternate_outlined,
                                    size: 30, color: _green700),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                t("tap_attach_image"),
                                style: const TextStyle(
                                  color: _green700,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                t("gallery_hint"),
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                              ),
                            ],
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.file(imageFile!, fit: BoxFit.cover),
                                Positioned(
                                  top: 10, right: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.edit, color: Colors.white, size: 12),
                                        const SizedBox(width: 4),
                                        Text(t("change"),
                                            style: const TextStyle(color: Colors.white, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 28),

                // ── Section: Location ────────────────────────────
                _sectionLabel(t("location_label"), Icons.location_on_outlined),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: openLocationPicker,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selectedAddress != null
                            ? _green500.withOpacity(0.5)
                            : Colors.grey.shade200,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: selectedAddress != null ? _green50 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.location_on_rounded,
                            color: selectedAddress != null ? _green700 : Colors.grey,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selectedAddress != null ? t("location_selected") : t("select_location"),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: selectedAddress != null ? _green900 : Colors.grey.shade600,
                                ),
                              ),
                              if (selectedAddress != null) ...[
                                const SizedBox(height: 3),
                                Text(
                                  selectedAddress!,
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.grey.shade400,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // ── Section: Waste type ──────────────────────────
                _sectionLabel(t("type_of_waste"), Icons.delete_outline_rounded),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButtonFormField<String>(
                      value: selectedWaste,
                      isExpanded: true,
                      decoration: const InputDecoration(border: InputBorder.none),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _green700),
                      items: wasteTypes.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Row(
                            children: [
                              Icon(_wasteIcon(type), color: _green700, size: 18),
                              const SizedBox(width: 10),
                              Text(type, style: const TextStyle(fontSize: 14)),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() => selectedWaste = value.toString()),
                    ),
                  ),
                ),
                const SizedBox(height: 36),

                // ── Submit button ────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: _green700,
                            strokeWidth: 2.5,
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: submitComplaint,
                          icon: const Icon(Icons.send_rounded, size: 20),
                          label: Text(
                            t("submit_complaint"),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _green700,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _green700, size: 18),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _green900,
          ),
        ),
      ],
    );
  }
}