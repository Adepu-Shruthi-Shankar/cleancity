// lib/screens/admin_dashboard.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';

import 'task_details_page.dart';
import '../utils/translations.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int selectedIndex = 0;
  String selectedFilter = "All";

  // ── Theme ──────────────────────────────────────────────────
  static const _green900 = Color(0xFF1B5E20);
  static const _green700 = Color(0xFF2E7D32);
  static const _green500 = Color(0xFF388E3C);
  static const _green50  = Color(0xFFF1F8E9);

  // ── Helpers ────────────────────────────────────────────────
  Color _statusColor(String status) {
    switch (status) {
      case "resolved": return const Color(0xFF388E3C);
      case "assigned": return const Color(0xFF1565C0);
      case "pending":  return const Color(0xFFE53935);
      default:         return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case "resolved": return Icons.check_circle_outline_rounded;
      case "assigned": return Icons.assignment_ind_outlined;
      default:         return Icons.hourglass_empty_rounded;
    }
  }

  SnackBar _snack(String msg, {bool isError = false}) => SnackBar(
    content: Row(children: [
      Icon(isError ? Icons.error_outline : Icons.check_circle_outline,
          color: Colors.white, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(msg)),
    ]),
    backgroundColor: isError ? const Color(0xFFD32F2F) : _green700,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    margin: const EdgeInsets.all(16),
  );

  // ────────────────────────────────────────────────────────────
  // BUILD
  // ── Nav index → page index map ─────────────────────────────
  // Bottom nav: 0=Dashboard, 1=Complaints, 2=Reports
  // Full pages:  0=Dashboard, 1=Complaints, 2=Workers, 3=Tasks, 4=Reports
  static const _navToPage = [0, 1, 4];

  int get _currentNavIndex => _navToPage.indexOf(selectedIndex) < 0
      ? 0
      : _navToPage.indexOf(selectedIndex);

  // ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        final pages = [
          _buildDashboard(),   // 0
          _buildComplaints(),  // 1
          _buildWorkers(),     // 2  (accessed via Quick Actions only)
          _buildTasks(),       // 3  (accessed via Quick Actions only)
          _buildReports(),     // 4
        ];

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F5),
          appBar: AppBar(
            backgroundColor: _green700,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: Row(
              children: [
                const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 8),
                Text(
                  t("admin_title"),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
          body: pages[selectedIndex],
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _currentNavIndex,
              onTap: (i) => setState(() => selectedIndex = _navToPage[i]),
              selectedItemColor: _green700,
              unselectedItemColor: Colors.grey,
              backgroundColor: Colors.white,
              type: BottomNavigationBarType.fixed,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
              items: [
                BottomNavigationBarItem(icon: const Icon(Icons.dashboard_rounded), label: t("nav_dashboard")),
                BottomNavigationBarItem(icon: const Icon(Icons.report_rounded),    label: t("nav_complaints")),
                BottomNavigationBarItem(icon: const Icon(Icons.bar_chart_rounded), label: t("nav_reports")),
              ],
            ),
          ),
        );
      },
    );
  }

  // ────────────────────────────────────────────────────────────
  // 1. DASHBOARD TAB --- UNTOUCHED FROM ORIGINAL
  // ────────────────────────────────────────────────────────────

  Widget _buildDashboard() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection("complaints").snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: _green700));
        }

        final docs     = snapshot.data!.docs;
        final total    = docs.length;
        final pending  = docs.where((d) => d["status"] == "pending").length;
        final assigned = docs.where((d) => d["status"] == "assigned").length;
        final resolved = docs.where((d) => d["status"] == "resolved").length;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                      radius: 26,
                      backgroundColor: Colors.white24,
                      child: Icon(Icons.admin_panel_settings_rounded,
                          color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t("admin_dashboard"),
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                          const SizedBox(height: 4),
                          Text(t("manage_complaints_workers"),
                              style: const TextStyle(fontSize: 12, color: Colors.white70)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(t("overview"),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _green900)),
              const SizedBox(height: 14),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.2,
                children: [
                  _statCard(t("total"),    total.toString(),    const Color(0xFF1565C0), Icons.summarize_rounded),
                  _statCard(t("pending"),  pending.toString(),  const Color(0xFFE53935), Icons.hourglass_empty_rounded),
                  _statCard(t("assigned"), assigned.toString(), const Color(0xFFFB8C00), Icons.assignment_ind_rounded),
                  _statCard(t("resolved"), resolved.toString(), _green500,               Icons.check_circle_outline_rounded),
                ],
              ),
              const SizedBox(height: 24),
              Text(t("quick_actions"),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _green900)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _quickAction(Icons.assignment_rounded, t("manage_tasks"), () => setState(() => selectedIndex = 3))),
                  const SizedBox(width: 12),
                  Expanded(child: _quickAction(Icons.people_rounded, t("view_workers"), () => setState(() => selectedIndex = 2))),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statCard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const Spacer(),
          Text(value,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
          Text(title,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: _green50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _green500.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: _green700, size: 28),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: _green900)),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // 2. COMPLAINTS TAB --- UNTOUCHED
  // ────────────────────────────────────────────────────────────

  Widget _buildComplaints() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("complaints")
          .orderBy("createdAt", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: _green700));
        }

        final complaints = snapshot.data!.docs;

        if (complaints.isEmpty) {
          return _emptyState(Icons.inbox_rounded, t("no_complaints_yet"));
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          itemCount: complaints.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text("${t("all_complaints")} (${complaints.length})",
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _green900)),
              );
            }

            final data = complaints[index - 1].data() as Map<String, dynamic>;
            return _complaintCard(data);
          },
        );
      },
    );
  }

  Widget _complaintCard(Map<String, dynamic> data) {
    final status = data["status"] ?? "";
    final color  = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: data["imageBase64"] != null && data["imageBase64"] != ""
                ? Image.memory(base64Decode(data["imageBase64"]),
                    width: 56, height: 56, fit: BoxFit.cover)
                : Container(
                    width: 56, height: 56,
                    color: _green50,
                    child: const Icon(Icons.image_outlined, color: _green500)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data["title"] ?? "",
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text(data["address"] ?? "",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(status.toUpperCase(),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // 3. WORKERS TAB --- UNTOUCHED
  // ────────────────────────────────────────────────────────────

  Widget _buildWorkers() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(t("workers"),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _green900)),
              ElevatedButton.icon(
                onPressed: _showAddWorkerDialog,
                icon: const Icon(Icons.person_add_rounded, size: 16),
                label: Text(t("add_worker"),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green700,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _green700,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(child: Text(t("worker_id_col"),    style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 12))),
                Expanded(flex: 2, child: Text(t("name_col"),   style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 12))),
                Expanded(child: Text(t("status_col"), style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 12))),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder(
              stream: FirebaseFirestore.instance.collection("workers").snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: _green700));
                }

                final workers = snapshot.data!.docs;

                if (workers.isEmpty) {
                  return _emptyState(Icons.people_outline_rounded, t("no_workers_yet"));
                }

                return ListView.builder(
                  itemCount: workers.length,
                  itemBuilder: (context, index) {
                    final workerDoc    = workers[index];
                    final data         = workerDoc.data() as Map<String, dynamic>;
                    final workerStatus = data["status"] ?? "";
                    final currentTaskId = data["currentTaskId"] ?? "";

                    // If worker is marked on_task, check the complaint live
                    // and show idle if the task is already resolved
                    if (workerStatus == "on_task" && currentTaskId.isNotEmpty) {
                      return StreamBuilder(
                        stream: FirebaseFirestore.instance
                            .collection("complaints")
                            .doc(currentTaskId)
                            .snapshots(),
                        builder: (context, taskSnap) {
                          String effectiveStatus = workerStatus;
                          if (taskSnap.hasData && taskSnap.data!.exists) {
                            final taskStatus = taskSnap.data!["status"] ?? "";
                            if (taskStatus == "resolved") {
                              effectiveStatus = "idle";
                              // Auto-heal: reset worker status in Firestore
                              FirebaseFirestore.instance
                                  .collection("workers")
                                  .doc(workerDoc.id)
                                  .update({
                                "status": "idle",
                                "currentTaskId": "",
                              });
                            }
                          }

                          return _workerRow(
                            data["workerId"] ?? "",
                            data["name"] ?? "",
                            effectiveStatus,
                            currentTaskId,
                          );
                        },
                      );
                    }

                    return _workerRow(
                      data["workerId"] ?? "",
                      data["name"] ?? "",
                      workerStatus,
                      currentTaskId,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _workerRow(String id, String name, String status, String task) {
    Color color;
    switch (status) {
      case "idle":    color = _green500; break;
      case "on_task": color = const Color(0xFFFB8C00); break;
      case "offline": color = const Color(0xFFE53935); break;
      default:        color = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Expanded(child: Text(id, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: _green50,
                  child: Text(name.isNotEmpty ? name[0].toUpperCase() : "?",
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _green700)),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(status,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddWorkerDialog() {
    final nameController     = TextEditingController();
    final emailController    = TextEditingController();
    final passwordController = TextEditingController();
    final areaController     = TextEditingController();
    final phoneController    = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: _green50, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.person_add_rounded, color: _green700, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(t("add_worker"),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _green900)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _dialogField(nameController,     t("full_name_label"),     Icons.person_outline),
                  const SizedBox(height: 12),
                  _dialogField(emailController,    t("email_address_label"), Icons.email_outlined),
                  const SizedBox(height: 12),
                  _dialogField(passwordController, t("password_label"),      Icons.lock_outline, obscure: true),
                  const SizedBox(height: 12),
                  _dialogField(areaController,     t("area_zone"),           Icons.location_on_outlined),
                  const SizedBox(height: 12),
                  _dialogField(phoneController,    t("phone_number_label"),  Icons.phone_outlined),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey,
                            side: const BorderSide(color: Colors.grey),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          child: Text(t("cancel")),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final name     = nameController.text.trim();
                            final email    = emailController.text.trim();
                            final password = passwordController.text.trim();
                            final area     = areaController.text.trim();
                            final phone    = phoneController.text.trim();

                            if (name.isEmpty || email.isEmpty || password.isEmpty) return;

                            try {
                              final userCredential = await FirebaseAuth.instance
                                  .createUserWithEmailAndPassword(email: email, password: password);
                              final uid = userCredential.user!.uid;

                              final snapshot = await FirebaseFirestore.instance.collection("workers").get();
                              final count    = snapshot.docs.length + 1;
                              final workerId = "W${count.toString().padLeft(3, '0')}";

                              await FirebaseFirestore.instance.collection("workers").doc(uid).set({
                                "workerId":     workerId,
                                "name":         name,
                                "email":        email,
                                "area":         area,
                                "phone":        phone,
                                "role":         "worker",
                                "status":       "idle",
                                "currentTaskId": "",
                                "createdAt":    Timestamp.now(),
                              });

                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                _snack("${t("worker_added").replaceFirst(RegExp(r'!'), '')} $name!"),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                _snack("${t("error_prefix")}$e", isError: true),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _green700,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          child: Text(t("add"), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _dialogField(TextEditingController ctrl, String label, IconData icon,
      {bool obscure = false}) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        prefixIcon: Icon(icon, color: _green500, size: 20),
        filled: true,
        fillColor: _green50,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _green500, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // 4. TASKS TAB --- UNTOUCHED
  // ────────────────────────────────────────────────────────────

  Widget _buildTasks() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Row(
            children: [t("all_filter"), t("pending_filter"), t("assigned_filter"), t("resolved_filter")].map((f) {
              final isActive = selectedFilter == f ||
                  (f == t("all_filter") && selectedFilter == "All") ||
                  (f == t("pending_filter") && selectedFilter == "Pending") ||
                  (f == t("assigned_filter") && selectedFilter == "Assigned") ||
                  (f == t("resolved_filter") && selectedFilter == "Resolved");

              String rawFilter = f;
              if (f == t("all_filter")) rawFilter = "All";
              else if (f == t("pending_filter")) rawFilter = "Pending";
              else if (f == t("assigned_filter")) rawFilter = "Assigned";
              else if (f == t("resolved_filter")) rawFilter = "Resolved";

              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => selectedFilter = rawFilter),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: (selectedFilter == rawFilter) ? _green700 : _green50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(f,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: (selectedFilter == rawFilter) ? Colors.white : _green700,
                        )),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: FirebaseFirestore.instance.collection("complaints").snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator(color: _green700));
              }

              final docs     = snapshot.data!.docs;
              final pending  = docs.where((d) => (d["status"] ?? "") == "pending").toList();
              final assigned = docs.where((d) => (d["status"] ?? "") == "assigned").toList();
              final resolved = docs.where((d) => (d["status"] ?? "") == "resolved").toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  if (selectedFilter == "All" || selectedFilter == "Pending")
                    _buildSection(t("pending_tasks"), pending, "Pending"),
                  if (selectedFilter == "All" || selectedFilter == "Assigned")
                    _buildSection(t("assigned_tasks"), assigned, "Assigned"),
                  if (selectedFilter == "All" || selectedFilter == "Resolved")
                    _buildSection(t("resolved_tasks"), resolved, "Resolved"),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSection(String title, List docs, String rawType) {
    if (docs.isEmpty) return const SizedBox();

    final color = rawType == "Pending"
        ? const Color(0xFFE53935)
        : rawType == "Assigned"
            ? const Color(0xFF1565C0)
            : _green500;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Container(
                width: 4, height: 18,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text("$title (${docs.length})",
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
        ),
        ...docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return _taskCard(
            data["title"] ?? "",
            data["address"] ?? "",
            data["status"] ?? "",
            data["imageBase64"] ?? "",
            doc.id,
          );
        }).toList(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _taskCard(String title, String address, String status, String image, String id) {
    final color = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: image != ""
                ? Image.memory(base64Decode(image), width: 56, height: 56, fit: BoxFit.cover)
                : Container(
                    width: 56, height: 56,
                    color: _green50,
                    child: const Icon(Icons.image_outlined, color: _green500)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 3),
                Text(address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(status.toUpperCase(),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
                ),
              ],
            ),
          ),
          if (status == "pending") ...[
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TaskDetailsPage(
                    complaintId: id,
                    data: {
                      "title": title,
                      "address": address,
                      "imageBase64": image,
                      "status": status,
                    },
                  ),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _green700,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(t("assign"), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // 5. REPORTS TAB
  // FIX 1: Export CSV + Export PDF buttons removed
  // FIX 2: Bar chart SizedBox height 160→170, Padding bottom:4 added
  // ────────────────────────────────────────────────────────────

  Widget _buildReports() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection("complaints").snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: _green700));
        }

        final docs     = snapshot.data!.docs;
        final total    = docs.length;
        final pending  = docs.where((d) => d["status"] == "pending").length;
        final assigned = docs.where((d) => d["status"] == "assigned").length;
        final resolved = docs.where((d) => d["status"] == "resolved").length;
        final maxVal   = [pending, assigned, resolved].reduce((a, b) => a > b ? a : b);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _reportCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _reportSectionTitle(t("complaint_stats"), Icons.pie_chart_outline_rounded),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _miniStatBox(t("total"),    total.toString(),    const Color(0xFF1565C0))),
                        const SizedBox(width: 10),
                        Expanded(child: _miniStatBox(t("pending"),  pending.toString(),  const Color(0xFFE53935))),
                        const SizedBox(width: 10),
                        Expanded(child: _miniStatBox(t("assigned"), assigned.toString(), const Color(0xFFFB8C00))),
                        const SizedBox(width: 10),
                        Expanded(child: _miniStatBox(t("resolved"), resolved.toString(), _green500)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _reportCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _reportSectionTitle(t("status_breakdown"), Icons.bar_chart_rounded),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 170,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _bar(t("pending"),  pending,  const Color(0xFFE53935), maxVal),
                          _bar(t("assigned"), assigned, const Color(0xFFFB8C00), maxVal),
                          _bar(t("resolved"), resolved, _green500,               maxVal),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _reportCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _reportSectionTitle(t("activity_logs"), Icons.list_alt_rounded),
                    const SizedBox(height: 12),
                    _logItem(t("total_complaints_created"), total.toString()),
                    _logItem(t("tasks_assigned"),           assigned.toString()),
                    _logItem(t("tasks_resolved"),           resolved.toString()),
                    _logItem(t("tasks_pending"),            pending.toString()),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _reportCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: child,
    );
  }

  Widget _reportSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _green700, size: 18),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _green900)),
      ],
    );
  }

  Widget _miniStatBox(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _bar(String label, int value, Color color, int maxVal) {
    final barH = maxVal == 0 ? 0.0 : (value / maxVal) * 120.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(value.toString(),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          width: 44,
          height: barH.clamp(8.0, 120.0),
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            boxShadow: [
              BoxShadow(color: color.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _logItem(String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _green50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, color: Colors.black87)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _green700)),
        ],
      ),
    );
  }

  // ── Shared ─────────────────────────────────────────────────
  Widget _emptyState(IconData icon, String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 14),
          Text(msg, style: TextStyle(color: Colors.grey.shade400, fontSize: 14)),
        ],
      ),
    );
  }
}