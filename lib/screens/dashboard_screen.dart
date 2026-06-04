// lib/screens/dashboard_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'complaint_screen.dart';
import 'complaint_detail_screen.dart';
import '../utils/translations.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;
  String name = "";
  String role = "";
  int pending = 0;
  int warning = 0;
  int resolved = 0;

  // ── Theme colors ───────────────────────────────────────────
  static const _green900 = Color(0xFF1B5E20);
  static const _green700 = Color(0xFF2E7D32);
  static const _green500 = Color(0xFF388E3C);
  static const _green50  = Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    fetchUserData();
    fetchComplaintStats();
  }

  Future<void> fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection("users").doc(user.uid).get();

    if (doc.exists) {
      setState(() {
        name = doc['name'];
        role = doc['role'];
      });
    }
  }

  void fetchComplaintStats() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    FirebaseFirestore.instance
        .collection("complaints")
        .where("userId", isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      int p = 0, w = 0, r = 0;
      for (var doc in snapshot.docs) {
        final String status = (doc['status'] ?? '').toString().trim().toLowerCase();
        if (status == "pending")  p++;
        if (status == "warning" || status == "in progress" || status == "inprogress" || status == "in_progress") w++;
        if (status == "resolved") r++;
      }
      setState(() { pending = p; warning = w; resolved = r; });
    });
  }

  // ────────────────────────────────────────────────────────────
  // DASHBOARD TAB
  // ────────────────────────────────────────────────────────────

  Widget dashboardTab() {
    final user = FirebaseAuth.instance.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_green900, _green500],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: _green700.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.eco_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${t("welcome_user")}$name 👋",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t("keep_city_clean"),
                        style: const TextStyle(fontSize: 13, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Register button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ComplaintScreen()),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              label: Text(
                t("register_new_complaint"),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
          const SizedBox(height: 24),

          // Stat cards
          Row(
            children: [
              Expanded(child: _statusCard(t("pending"),      pending.toString(),  const Color(0xFFE53935), Icons.hourglass_empty_rounded)),
              const SizedBox(width: 10),
              Expanded(child: _statusCard("In Progress",     warning.toString(),  const Color(0xFFFB8C00), Icons.warning_amber_rounded)),
              const SizedBox(width: 10),
              Expanded(child: _statusCard(t("resolved"),     resolved.toString(), _green500,               Icons.check_circle_outline_rounded)),
            ],
          ),
          const SizedBox(height: 28),

          Text(
            t("recent_complaints"),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _green900),
          ),
          const SizedBox(height: 12),

          StreamBuilder(
            stream: FirebaseFirestore.instance
                .collection("complaints")
                .where("userId", isEqualTo: user?.uid)
                .orderBy("createdAt", descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator(color: _green700));
              }

              final docs = snapshot.data!.docs;

              if (docs.isEmpty) {
                return _emptyState(
                  icon: Icons.inbox_rounded,
                  message: t("no_complaints_tap"),
                );
              }

              return Column(
                children: docs.map((doc) => _complaintCard(doc.data())).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _complaintCard(Map<String, dynamic> data) {
    final status      = data['status'] ?? 'pending';
    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: data['imageBase64'] != null
              ? Image.memory(base64Decode(data['imageBase64']),
                  width: 54, height: 54, fit: BoxFit.cover)
              : Container(
                  width: 54, height: 54,
                  color: _green50,
                  child: const Icon(Icons.image_outlined, color: _green500)),
        ),
        title: Text(data['title'] ?? "",
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              (status == "warning" || status == "in_progress") ? "IN PROGRESS" : status.toUpperCase(),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor),
            ),
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ComplaintDetailScreen(data: data)),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // TRACKING TAB
  // ────────────────────────────────────────────────────────────

  Widget trackingTab() {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("complaints")
          .where("userId", isEqualTo: user?.uid)
          .orderBy("createdAt", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: _green700));
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return _emptyState(icon: Icons.track_changes_rounded,
              message: "No complaints to track yet.");
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(t("tracking_tab_title"),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _green900)),
            const SizedBox(height: 16),
            ...docs.map((doc) {
              final data      = doc.data();
              final status    = data['status'];
              int currentStep = 0;
              if (status == "pending")  currentStep = 0;
              if (status == "warning" || status == "in_progress")  currentStep = 1;
              if (status == "resolved") currentStep = 2;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.eco_rounded, color: _green500, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(data['title'] ?? "",
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15, color: _green900)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _statusColor(status).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            (status == "warning" || status == "in_progress") ? "IN PROGRESS" : status.toUpperCase(),
                            style: TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w700,
                                color: _statusColor(status)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _stepCircle("Received",    0, currentStep),
                        _line(currentStep >= 1),
                        _stepCircle("In Progress", 1, currentStep),
                        _line(currentStep >= 2),
                        _stepCircle("Resolved",    2, currentStep),
                      ],
                    ),
                    if (data['address'] != null) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(data['address'],
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),
          ],
        );
      },
    );
  }

  Widget _stepCircle(String text, int step, int currentStep) {
    final isActive = step <= currentStep;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 32, height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? _green700 : Colors.grey.shade200,
            boxShadow: isActive
                ? [BoxShadow(color: _green700.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))]
                : [],
          ),
          child: Icon(
            isActive ? Icons.check_rounded : Icons.circle_outlined,
            size: 16,
            color: isActive ? Colors.white : Colors.grey,
          ),
        ),
        const SizedBox(height: 6),
        Text(text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
              color: isActive ? _green700 : Colors.grey,
            )),
      ],
    );
  }

  Widget _line(bool active) {
    return Expanded(
      child: Container(
        height: 3,
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          color: active ? _green500 : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // 🔔 ALERTS / NOTIFICATIONS TAB
  // ────────────────────────────────────────────────────────────

  Widget alertsTab() {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("complaints")
          .where("userId",  isEqualTo: user?.uid)
          .where("status",  isEqualTo: "resolved")
          .orderBy("createdAt", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: _green700));
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: const BoxDecoration(color: _green50, shape: BoxShape.circle),
                  child: const Icon(Icons.notifications_none_rounded,
                      size: 40, color: _green500),
                ),
                const SizedBox(height: 16),
                Text(t("alerts_tab_title"),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700, color: _green900)),
                const SizedBox(height: 8),
                Text(
                  t("no_alerts"),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: _green50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.notifications_active_rounded,
                      color: _green700, size: 20),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t("alerts_tab_title"),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700, color: _green900)),
                    Text("${docs.length} ${t("resolved")} complaint${docs.length != 1 ? 's' : ''}",
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Notification cards
            ...docs.map((doc) {
              final data            = doc.data();
              final title           = data['title']              ?? "Complaint";
              final address         = data['address']            ?? "";
              final proofImage      = data['proofImage']         ?? "";
              final complaintImage  = data['imageBase64']        ?? "";
              final workerName      = data['assignedWorkerName'] ?? "Worker";

              return _notificationCard(
                title:          title,
                address:        address,
                workerName:     workerName,
                proofImage:     proofImage,
                complaintImage: complaintImage,
              );
            }).toList(),
          ],
        );
      },
    );
  }

  Widget _notificationCard({
    required String title,
    required String address,
    required String workerName,
    required String proofImage,
    required String complaintImage,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _green700.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top green header strip ───────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_green900, _green500],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.check_rounded, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t("status_resolved_msg"),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        "${t("resolved_this_complaint").replaceFirst(RegExp(r'Resolved this'), 'Resolved by $workerName |')}",
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(t("resolved").toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          // ── Body ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title + address
                Text(title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: _green900)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 13, color: Colors.grey),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(address,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Images section ─────────────────────────
                Row(
                  children: [
                    // Before image (complaint)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 6, height: 6,
                                decoration: const BoxDecoration(
                                    color: Color(0xFFE53935), shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Text(t("before_label"),
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFE53935))),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: complaintImage != ""
                                ? Image.memory(
                                    base64Decode(complaintImage),
                                    height: 110,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    height: 110,
                                    color: Colors.grey.shade100,
                                    child: const Icon(Icons.image_outlined,
                                        color: Colors.grey, size: 32),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Arrow
                    Column(
                      children: [
                        const SizedBox(height: 20),
                        Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            color: _green50,
                            shape: BoxShape.circle,
                            border: Border.all(color: _green500.withOpacity(0.3)),
                          ),
                          child: const Icon(Icons.arrow_forward_rounded,
                              color: _green700, size: 14),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),

                    // After image (proof)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 6, height: 6,
                                decoration: const BoxDecoration(
                                    color: _green500, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Text(t("after_label"),
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: _green500)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: proofImage != ""
                                ? Image.memory(
                                    base64Decode(proofImage),
                                    height: 110,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    height: 110,
                                    color: _green50,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.image_not_supported_outlined,
                                            color: _green500, size: 28),
                                        const SizedBox(height: 4),
                                        Text(t("no_proof_uploaded"),
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                                fontSize: 10, color: _green700)),
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Worker info footer
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _green50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _green500.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: _green700,
                        child: Text(
                          workerName.isNotEmpty ? workerName[0].toUpperCase() : "W",
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(workerName,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _green900)),
                            Text(t("resolved_this_complaint"),
                                style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ),
                      const Icon(Icons.engineering_rounded,
                          color: _green700, size: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // PROFILE TAB
  // ────────────────────────────────────────────────────────────

  Widget profileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_green900, _green500],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: _green700.withOpacity(0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: const Icon(Icons.person_rounded, size: 44, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Text(name,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: _green900)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: _green50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _green500.withOpacity(0.4)),
            ),
            child: Text(role.toUpperCase(),
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: _green700)),
          ),
          const SizedBox(height: 32),
          _infoTile(Icons.email_outlined,       t("email_label"), FirebaseAuth.instance.currentUser?.email ?? ""),
          const SizedBox(height: 12),
          _infoTile(Icons.verified_user_outlined, t("role_label"), role),
          const SizedBox(height: 36),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: Text(t("sign_out"),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD32F2F),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: _green50, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: _green700, size: 20),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // HELPERS
  // ────────────────────────────────────────────────────────────

  static Color _statusColor(String status) {
    switch (status) {
      case "resolved":    return const Color(0xFF388E3C);
      case "warning":
      case "in_progress": return const Color(0xFFFB8C00);
      default:            return const Color(0xFFE53935);
    }
  }

  static Widget _statusCard(String title, String count, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
                color: color.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(count,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  static Widget _emptyState({required IconData icon, required String message}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(icon, size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 14),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade400, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // BUILD
  // ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        final pages = [
          dashboardTab(),
          trackingTab(),
          alertsTab(),
          profileTab(),
        ];

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F5),
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.eco_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 8),
                Text(t("cleancity"),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
              ],
            ),
            backgroundColor: _green700,
            elevation: 0,
            automaticallyImplyLeading: false,
          ),
          body: pages[selectedIndex],
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 16,
                    offset: const Offset(0, -4)),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: selectedIndex,
              selectedItemColor: _green700,
              unselectedItemColor: Colors.grey,
              backgroundColor: Colors.white,
              type: BottomNavigationBarType.fixed,
              selectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
              onTap: (index) => setState(() => selectedIndex = index),
              items: [
                BottomNavigationBarItem(
                    icon: const Icon(Icons.dashboard_rounded),     label: t("nav_dashboard")),
                BottomNavigationBarItem(
                    icon: const Icon(Icons.track_changes_rounded), label: t("nav_track")),
                BottomNavigationBarItem(
                    icon: const Icon(Icons.notifications_rounded), label: t("nav_alerts")),
                BottomNavigationBarItem(
                    icon: const Icon(Icons.person_rounded),        label: t("nav_profile")),
              ],
            ),
          ),
        );
      },
    );
  }
}