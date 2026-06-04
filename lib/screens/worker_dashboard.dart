// lib/screens/worker_dashboard.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'worker_tasks_screen.dart';
import '../utils/translations.dart';

class WorkerDashboard extends StatefulWidget {
  const WorkerDashboard({super.key});

  @override
  State<WorkerDashboard> createState() => _WorkerDashboardState();
}

class _WorkerDashboardState extends State<WorkerDashboard> {
  int selectedIndex = 0;

  // ── Theme ──────────────────────────────────────────────────
  static const _green900 = Color(0xFF1B5E20);
  static const _green700 = Color(0xFF2E7D32);
  static const _green500 = Color(0xFF388E3C);
  static const _green50  = Color(0xFFF1F8E9);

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
            automaticallyImplyLeading: false,
            title: Row(
              children: const [
                Icon(Icons.eco_rounded, color: Colors.white, size: 22),
                SizedBox(width: 8),
                Text(
                  "CleanCity",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.engineering_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 5),
                    Text(t("worker_badge"),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),

          // ── Body switches between Home and Profile ────────────
          body: selectedIndex == 0
              ? _buildHome(uid)
              : _buildProfile(uid),

          // ── Bottom nav --- only Home + Profile ─────────────────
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
              selectedItemColor: _green700,
              unselectedItemColor: Colors.grey,
              backgroundColor: Colors.white,
              currentIndex: selectedIndex,
              type: BottomNavigationBarType.fixed,
              selectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
              onTap: (index) => setState(() => selectedIndex = index),
              items: [
                BottomNavigationBarItem(
                    icon: const Icon(Icons.home_rounded), label: t("home")),
                BottomNavigationBarItem(
                    icon: const Icon(Icons.person_rounded), label: t("profile")),
              ],
            ),
          ),
        );
      },
    );
  }

  // ────────────────────────────────────────────────────────────
  // HOME TAB
  // ────────────────────────────────────────────────────────────

  Widget _buildHome(String uid) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("complaints")
          .where("assignedWorkerId", isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
              child: CircularProgressIndicator(color: _green700));
        }

        final docs      = snapshot.data!.docs;
        final total     = docs.length;
        final completed = docs.where((d) => d["status"] == "resolved").length;
        final pending   = docs.where((d) => d["status"] != "resolved").length;
        final urgentTasks = docs.where((d) => d["status"] != "resolved").toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Worker greeting banner
              _workerBanner(uid),
              const SizedBox(height: 24),

              // Search bar (UI only)
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: t("search_tasks"),
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: _green500, size: 20),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 16),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Stat cards
              Text(t("my_overview"),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _green900)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _statCard(t("total"),   total,     const Color(0xFF1565C0), Icons.assignment_rounded),
                  const SizedBox(width: 10),
                  _statCard(t("done"),    completed, _green500,               Icons.check_circle_outline_rounded),
                  const SizedBox(width: 10),
                  _statCard(t("pending"), pending,   const Color(0xFFE53935), Icons.hourglass_empty_rounded),
                ],
              ),
              const SizedBox(height: 28),

              // Urgent tasks header
              Row(
                children: [
                  Container(
                    width: 4, height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "${t("urgent_tasks")} (${urgentTasks.length})",
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _green900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (urgentTasks.isEmpty)
                _emptyState()
              else
                ...urgentTasks.map((doc) {
                  final data = doc.data();
                  return _taskCard(
                    data["title"] ?? "",
                    data["address"] ?? "",
                    data["createdAt"],
                  );
                }).toList(),

              const SizedBox(height: 16),

              // View all tasks button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => WorkerTasksScreen()),
                  ),
                  icon: const Icon(Icons.list_alt_rounded, size: 20),
                  label: Text(
                    t("view_all_tasks"),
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
            ],
          ),
        );
      },
    );
  }

  // ────────────────────────────────────────────────────────────
  // PROFILE TAB
  // ────────────────────────────────────────────────────────────

  Widget _buildProfile(String uid) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("workers")
          .doc(uid)
          .snapshots(),
      builder: (context, workerSnap) {
        if (!workerSnap.hasData) {
          return const Center(child: CircularProgressIndicator(color: _green700));
        }

        final w       = workerSnap.data!.data() ?? {};
        final name    = w["name"]     ?? "Worker";
        final email   = w["email"]    ?? "";
        final area    = w["area"]     ?? t("no_area_assigned");
        final phone   = w["phone"]    ?? "N/A";
        final wid     = w["workerId"] ?? "";
        final status  = w["status"]   ?? "idle";

        return StreamBuilder(
          stream: FirebaseFirestore.instance
              .collection("complaints")
              .where("assignedWorkerId", isEqualTo: uid)
              .snapshots(),
          builder: (context, compSnap) {
            final total    = compSnap.hasData ? compSnap.data!.docs.length : 0;
            final resolved = compSnap.hasData
                ? compSnap.data!.docs.where((d) => d["status"] == "resolved").length
                : 0;
            final ongoing  = compSnap.hasData
                ? compSnap.data!.docs.where((d) => d["status"] != "resolved").length
                : 0;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Profile card ─────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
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
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.white24,
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : "W",
                            style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(name,
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(wid,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: status == "idle"
                                    ? Colors.white24
                                    : const Color(0xFFFB8C00).withOpacity(0.6),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                status == "idle" ? t("available_status") : t("on_task_status"),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Work stats ───────────────────────────
                  Text(t("work_statistics"),
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _green900)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _profileStatCard(t("total_assigned"), total.toString(),
                          const Color(0xFF1565C0), Icons.assignment_rounded),
                      const SizedBox(width: 10),
                      _profileStatCard(t("completed"), resolved.toString(),
                          _green500, Icons.check_circle_outline_rounded),
                      const SizedBox(width: 10),
                      _profileStatCard(t("ongoing"), ongoing.toString(),
                          const Color(0xFFE53935), Icons.pending_actions_rounded),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Personal details ─────────────────────
                  Text(t("personal_details"),
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _green900)),
                  const SizedBox(height: 12),
                  _detailTile(Icons.badge_outlined,        t("worker_id_label"), wid),
                  const SizedBox(height: 10),
                  _detailTile(Icons.email_outlined,        t("email_label"),     email),
                  const SizedBox(height: 10),
                  _detailTile(Icons.phone_outlined,        t("phone_label"),     phone),
                  const SizedBox(height: 10),
                  _detailTile(Icons.location_on_outlined,  t("area_zone_label"), area),
                  const SizedBox(height: 10),
                  _detailTile(Icons.engineering_rounded,   t("role_label"),      t("role_worker")),
                  const SizedBox(height: 32),

                  // ── Logout ───────────────────────────────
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
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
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
          },
        );
      },
    );
  }

  // ── Worker banner ──────────────────────────────────────────
  Widget _workerBanner(String uid) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("workers")
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        final name = snapshot.hasData && snapshot.data!.exists
            ? snapshot.data!["name"] ?? "Worker"
            : "Worker";
        final area = snapshot.hasData && snapshot.data!.exists
            ? snapshot.data!["area"] ?? ""
            : "";

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2E7D32).withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white24,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : "W",
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("${t("hello_user")}$name 👋",
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            color: Colors.white70, size: 13),
                        const SizedBox(width: 4),
                        Text(area.isNotEmpty ? area : t("no_area_assigned"),
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white70)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Stat card (home) ───────────────────────────────────────
  Widget _statCard(String title, int value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 8),
            Text(value.toString(),
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(title, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  // ── Stat card (profile) ────────────────────────────────────
  Widget _profileStatCard(String title, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 4),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  // ── Detail tile (profile) ──────────────────────────────────
  Widget _detailTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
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
              color: _green50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _green700, size: 20),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Task card ──────────────────────────────────────────────
  Widget _taskCard(String title, String address, dynamic time) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE53935).withOpacity(0.2), width: 1),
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
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFE53935), size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text("URGENT",
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFE53935))),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Expanded(
                child: Text(address,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFB8C00).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(t("assigned").toUpperCase(),
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFB8C00))),
              ),
              Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 13, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text("Deadline: 2 to 3 days",
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Empty state ────────────────────────────────────────────
  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            Icon(Icons.check_circle_outline_rounded,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(t("no_tasks_found"),
                style: TextStyle(fontSize: 14, color: Colors.grey.shade400)),
          ],
        ),
      ),
    );
  }
}