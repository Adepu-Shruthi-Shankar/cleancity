// lib/screens/worker_task_details.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import 'dart:convert';
import '../utils/translations.dart';

class WorkerTaskDetails extends StatefulWidget {
  final String complaintId;
  final Map<String, dynamic> data;

  const WorkerTaskDetails({
    super.key,
    required this.complaintId,
    required this.data,
  });

  @override
  State<WorkerTaskDetails> createState() => _WorkerTaskDetailsState();
}

class _WorkerTaskDetailsState extends State<WorkerTaskDetails> {
  File? selectedImage;
  final picker = ImagePicker();
  bool isLoading = false;

  // ── Theme ──────────────────────────────────────────────────
  static const _green900 = Color(0xFF1B5E20);
  static const _green700 = Color(0xFF2E7D32);
  static const _green500 = Color(0xFF388E3C);
  static const _green50  = Color(0xFFF1F8E9);

  Future<void> pickImage() async {
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 40,   // ✅ compress to ~40% --- keeps under Firestore 1MB limit
      maxWidth: 800,      // ✅ cap width so base64 stays small
    );
    if (picked != null) setState(() => selectedImage = File(picked.path));
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white, size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: isError ? const Color(0xFFD32F2F) : _green700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case "resolved":    return _green500;
      case "in_progress": return const Color(0xFF1565C0);
      case "assigned":    return const Color(0xFFFB8C00);
      default:            return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        final title   = widget.data["title"]       ?? "";
        final address = widget.data["address"]     ?? "";
        final image   = widget.data["imageBase64"] ?? "";

        // Use StreamBuilder so status updates live without needing pop/push
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection("complaints")
              .doc(widget.complaintId)
              .snapshots(),
          builder: (context, snapshot) {
            final status = snapshot.hasData && snapshot.data!.exists
                ? (snapshot.data!["status"] ?? "")
                : widget.data["status"] ?? "";

            return Scaffold(
              backgroundColor: const Color(0xFFF5F7F5),
              appBar: AppBar(
                backgroundColor: _green700,
                elevation: 0,
                iconTheme: const IconThemeData(color: Colors.white),
                title: Row(
                  children: [
                    const Icon(Icons.task_alt_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      t("task_details_title"),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Complaint image ────────────────────────
                    if (image != "") ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.memory(
                          base64Decode(image),
                          width: double.infinity,
                          height: 200,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // ── Info card ──────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title + status badge
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: _green900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: _statusColor(status).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  status.toUpperCase().replaceAll("_", " "),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _statusColor(status),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Address
                          _infoRow(Icons.location_on_outlined, address),
                          const SizedBox(height: 10),

                          // Complaint ID
                          _infoRow(Icons.tag_rounded,
                              "ID: ${widget.complaintId.substring(0, 8)}..."),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Progress steps ─────────────────────────
                    _sectionLabel("Task Progress", Icons.linear_scale_rounded),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          _stepDot("Assigned",    status == "assigned" || status == "in_progress" || status == "resolved"),
                          _stepLine(status == "in_progress" || status == "resolved"),
                          _stepDot("In Progress", status == "in_progress" || status == "resolved"),
                          _stepLine(status == "resolved"),
                          _stepDot("Resolved",    status == "resolved"),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── Action: Start Work (assigned) ──────────
                    if (status == "assigned") ...[
                      _sectionLabel("Action Required", Icons.play_circle_outline_rounded),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: isLoading ? null : () async {
                            setState(() => isLoading = true);
                            await FirebaseFirestore.instance
                                .collection("complaints")
                                .doc(widget.complaintId)
                                .update({"status": "in_progress"});
                            setState(() => isLoading = false);
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 22),
                          label: const Text("Start Work",
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1565C0),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ],

                    // ── Action: Upload proof + Complete (in_progress) ──
                    if (status == "in_progress") ...[
                      _sectionLabel(t("upload_proof"), Icons.camera_alt_outlined),
                      const SizedBox(height: 14),

                      // Proof image picker
                      GestureDetector(
                        onTap: pickImage,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 160,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: selectedImage == null ? _green50 : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selectedImage == null
                                  ? _green500.withOpacity(0.4)
                                  : Colors.transparent,
                              width: 2,
                            ),
                            boxShadow: selectedImage != null
                                ? [BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  )]
                                : [],
                          ),
                          child: selectedImage == null
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 52, height: 52,
                                      decoration: BoxDecoration(
                                        color: _green500.withOpacity(0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.add_photo_alternate_outlined,
                                          size: 26, color: _green700),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(t("upload_proof"),
                                        style: const TextStyle(
                                            color: _green700,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14)),
                                    const SizedBox(height: 4),
                                    Text(t("gallery_hint"),
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade400)),
                                  ],
                                )
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.file(selectedImage!, fit: BoxFit.cover),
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
                                                  style: const TextStyle(
                                                      color: Colors.white, fontSize: 11)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Mark complete button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: isLoading
                            ? const Center(
                                child: CircularProgressIndicator(
                                    color: _green700, strokeWidth: 2.5))
                            : ElevatedButton.icon(
                                onPressed: () async {
                                  if (selectedImage == null) {
                                    _showSnack(t("upload_proof_first"), isError: true);
                                    return;
                                  }
                                  setState(() => isLoading = true);

                                  // ✅ selectedImage already compressed at pick time
                                  final bytes = await selectedImage!.readAsBytes();
                                  final base64Image = base64Encode(bytes);
                                  final uid = FirebaseAuth.instance.currentUser!.uid;

                                  // 🔥 Update complaint → resolved
                                  await FirebaseFirestore.instance
                                      .collection("complaints")
                                      .doc(widget.complaintId)
                                      .update({
                                    "status": "resolved",
                                    "proofImage": base64Image,
                                  });

                                  // 🔥 Update worker → idle
                                  await FirebaseFirestore.instance
                                      .collection("workers")
                                      .doc(uid)
                                      .update({
                                    "status": "idle",
                                    "currentTaskId": "",
                                  });

                                  _showSnack(t("resolved_success"));
                                  setState(() => isLoading = false);
                                  Navigator.pop(context);
                                },
                                icon: const Icon(Icons.check_circle_outline_rounded, size: 22),
                                label: Text(t("mark_resolved"),
                                    style: const TextStyle(
                                        fontSize: 15, fontWeight: FontWeight.w700)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _green700,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                              ),
                      ),
                    ],

                    // ── Resolved state ─────────────────────────
                    if (status == "resolved") ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: _green50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _green500.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                color: _green500, size: 28),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t("resolved_success"),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: _green900)),
                                  const SizedBox(height: 3),
                                  Text(t("status_resolved_msg"),
                                      style: const TextStyle(
                                          fontSize: 12, color: Colors.grey)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _sectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _green700, size: 18),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _green900)),
      ],
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
        ),
      ],
    );
  }

  Widget _stepDot(String label, bool isActive) {
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 28, height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? _green700 : Colors.grey.shade200,
            boxShadow: isActive
                ? [BoxShadow(
                    color: _green700.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )]
                : [],
          ),
          child: Icon(
            isActive ? Icons.check_rounded : Icons.circle_outlined,
            size: 14,
            color: isActive ? Colors.white : Colors.grey,
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
              color: isActive ? _green700 : Colors.grey,
            )),
      ],
    );
  }

  Widget _stepLine(bool isActive) {
    return Expanded(
      child: Container(
        height: 3,
        margin: const EdgeInsets.only(bottom: 22),
        decoration: BoxDecoration(
          color: isActive ? _green500 : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}