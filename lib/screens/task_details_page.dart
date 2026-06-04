// lib/screens/task_details_page.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../utils/translations.dart';

class TaskDetailsPage extends StatefulWidget {
  final String complaintId;
  final Map<String, dynamic> data;

  const TaskDetailsPage({
    super.key,
    required this.complaintId,
    required this.data,
  });

  @override
  State<TaskDetailsPage> createState() => _TaskDetailsPageState();
}

class _TaskDetailsPageState extends State<TaskDetailsPage> {
  String? selectedWorkerId;
  String? selectedWorkerName;
  bool isAssigning = false;

  // ── Theme ──────────────────────────────────────────────────
  static const _green900 = Color(0xFF1B5E20);
  static const _green700 = Color(0xFF2E7D32);
  static const _green500 = Color(0xFF388E3C);
  static const _green50  = Color(0xFFF1F8E9);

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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        final title   = widget.data["title"]       ?? "";
        final address = widget.data["address"]     ?? "";
        final status  = widget.data["status"]      ?? "";
        final image   = widget.data["imageBase64"] ?? "";

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F5),
          appBar: AppBar(
            backgroundColor: _green700,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Row(
              children: [
                const Icon(Icons.assignment_ind_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  t("assign_task"),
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
                // ── Complaint image ──────────────────────────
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

                // ── Complaint info card ──────────────────────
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
                              color: const Color(0xFFE53935).withOpacity(0.10),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFE53935),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _infoRow(Icons.location_on_outlined, address),
                      const SizedBox(height: 8),
                      _infoRow(Icons.tag_rounded,
                          "ID: ${widget.complaintId.substring(0, 8)}..."),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ── Assign section label ─────────────────────
                _sectionLabel(t("select_worker"), Icons.person_search_rounded),
                const SizedBox(height: 14),

                // ── Worker dropdown ──────────────────────────
                StreamBuilder(
                  stream: FirebaseFirestore.instance
                      .collection("workers")
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(color: _green700),
                      );
                    }

                    final workers = snapshot.data!.docs;
                    final availableWorkers = workers.where((doc) {
                      final data = doc.data();
                      return data["status"] == "idle" &&
                          address.contains(data["area"]);
                    }).toList();

                    if (availableWorkers.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: const Color(0xFFFB8C00).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                color: Color(0xFFFB8C00), size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                t("no_idle_workers"),
                                style: const TextStyle(
                                    fontSize: 13, color: Color(0xFF7B4F00)),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return Container(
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
                        child: DropdownButton<String>(
                          isExpanded: true,
                          hint: Text(t("select_worker"),
                              style: TextStyle(
                                  color: Colors.grey.shade500, fontSize: 14)),
                          value: selectedWorkerId,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded,
                              color: _green700),
                          items: availableWorkers.map((doc) {
                            final data = doc.data();
                            return DropdownMenuItem<String>(
                              value: doc.id,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: _green50,
                                    child: Text(
                                      (data["name"] ?? "?")[0].toUpperCase(),
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _green700),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(data["name"] ?? "",
                                          style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600)),
                                      Text(data["workerId"] ?? "",
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade500)),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedWorkerId = value;
                              final doc = availableWorkers
                                  .firstWhere((d) => d.id == value);
                              selectedWorkerName = doc.data()["name"] ?? "";
                            });
                          },
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),

                // ── Assign button ────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: isAssigning
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: _green700, strokeWidth: 2.5))
                      : ElevatedButton.icon(
                          onPressed: () async {
                            if (selectedWorkerId == null) {
                              _showSnack(t("select_worker_first"), isError: true);
                              return;
                            }

                            setState(() => isAssigning = true);

                            try {
                              await FirebaseFirestore.instance
                                  .collection("complaints")
                                  .doc(widget.complaintId)
                                  .update({
                                "status":              "assigned",
                                "assignedWorkerId":    selectedWorkerId,
                                "assignedWorkerName":  selectedWorkerName,
                              });

                              await FirebaseFirestore.instance
                                  .collection("workers")
                                  .doc(selectedWorkerId)
                                  .update({
                                "status":        "on_task",
                                "currentTaskId": widget.complaintId,
                              });

                              _showSnack(t("assigned_success"));
                              Navigator.pop(context);
                            } catch (e) {
                              _showSnack(t("assign_failed"), isError: true);
                            }

                            setState(() => isAssigning = false);
                          },
                          icon: const Icon(Icons.assignment_ind_rounded, size: 20),
                          label: Text(
                            t("assign_button"),
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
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
}