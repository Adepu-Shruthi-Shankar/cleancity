// lib/screens/worker_tasks_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';

import 'worker_task_details.dart';
import '../utils/translations.dart';

class WorkerTasksScreen extends StatefulWidget {
  const WorkerTasksScreen({super.key});

  @override
  State<WorkerTasksScreen> createState() => _WorkerTasksScreenState();
}

class _WorkerTasksScreenState extends State<WorkerTasksScreen> {
  String selectedFilter = "All";

  // ── Theme ──────────────────────────────────────────────────
  static const _green900 = Color(0xFF1B5E20);
  static const _green700 = Color(0xFF2E7D32);
  static const _green500 = Color(0xFF388E3C);
  static const _green50  = Color(0xFFF1F8E9);

  Color _statusColor(String status) {
    switch (status) {
      case "resolved": return _green500;
      case "assigned": return const Color(0xFFFB8C00);
      default:         return const Color(0xFFE53935);
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case "resolved": return Icons.check_circle_outline_rounded;
      case "assigned": return Icons.assignment_ind_outlined;
      default:         return Icons.hourglass_empty_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F5),
          appBar: AppBar(
            backgroundColor: _green700,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Row(
              children: [
                const Icon(Icons.list_alt_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  t("my_tasks"),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              // ── Filter pills ─────────────────────────────────
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                child: Row(
                  children: ["All", "Pending", "Completed"].map((f) {
                    final isActive = selectedFilter == f;
                    String displayLabel = f;
                    if (f == "All")       displayLabel = t("all_filter");
                    if (f == "Pending")   displayLabel = t("pending_wt");
                    if (f == "Completed") displayLabel = t("completed_wt");

                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => selectedFilter = f),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isActive ? _green700 : _green50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            displayLabel,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isActive ? Colors.white : _green700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              // ── Task list ────────────────────────────────────
              Expanded(
                child: StreamBuilder(
                  stream: FirebaseFirestore.instance
                      .collection("complaints")
                      .where("assignedWorkerId", isEqualTo: uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(color: _green700),
                      );
                    }

                    final docs = snapshot.data!.docs;
                    final filtered = docs.where((doc) {
                      final status = doc["status"];
                      if (selectedFilter == "Pending")   return status != "resolved";
                      if (selectedFilter == "Completed") return status == "resolved";
                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_rounded,
                                size: 56, color: Colors.grey.shade300),
                            const SizedBox(height: 14),
                            Text(
                              t("no_tasks_found"),
                              style: TextStyle(
                                  fontSize: 14, color: Colors.grey.shade400),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      itemCount: filtered.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Text(
                              "${filtered.length} ${filtered.length != 1 ? t("tasks_found_plural") : t("task_found_singular")}",
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }

                        final doc  = filtered[index - 1];
                        final data = doc.data();

                        return GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WorkerTaskDetails(
                                complaintId: doc.id,
                                data: data,
                              ),
                            ),
                          ),
                          child: _taskCard(data),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _taskCard(Map<String, dynamic> data) {
    final status = data["status"] ?? "";
    final color  = _statusColor(status);
    final image  = data["imageBase64"] ?? "";

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
          // Image
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              bottomLeft: Radius.circular(16),
            ),
            child: image != ""
                ? Image.memory(
                    base64Decode(image),
                    width: 90, height: 90,
                    fit: BoxFit.cover,
                  )
                : Container(
                    width: 90, height: 90,
                    color: _green50,
                    child: const Icon(Icons.image_outlined,
                        color: _green500, size: 32),
                  ),
          ),

          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data["title"] ?? "",
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: _green900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 12, color: Colors.grey),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          data["address"] ?? "",
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(_statusIcon(status), color: color, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: Colors.grey, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}