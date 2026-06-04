// lib/screens/complaint_detail_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import '../utils/translations.dart';

class ComplaintDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const ComplaintDetailScreen({super.key, required this.data});

  static const _green900 = Color(0xFF1B5E20);
  static const _green700 = Color(0xFF2E7D32);
  static const _green500 = Color(0xFF388E3C);
  static const _green50  = Color(0xFFF1F8E9);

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
      case "resolved": return Icons.check_circle_rounded;
      case "assigned": return Icons.assignment_ind_rounded;
      default:         return Icons.hourglass_empty_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, lang, _) {
        final String? base64Image = data['imageBase64'];
        final String title        = data['title']   ?? t("no_title");
        final String status       = data['status']  ?? "unknown";
        final String address      = data['address'] ?? t("no_location_available");
        final Color  statusColor  = _statusColor(status);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F5),
          appBar: AppBar(
            backgroundColor: _green700,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              t("complaint_details"),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── IMAGE ─────────────────────────────────────
                base64Image != null && base64Image.isNotEmpty
                    ? Stack(
                        children: [
                          ClipRRect(
                            child: Image.memory(
                              base64Decode(base64Image),
                              height: 240,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          // Gradient fade at bottom of image
                          Positioned(
                            bottom: 0, left: 0, right: 0,
                            child: Container(
                              height: 60,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    const Color(0xFFF5F7F5).withOpacity(0.9),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        height: 160,
                        width: double.infinity,
                        color: _green50,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.image_not_supported_rounded,
                                size: 52, color: Colors.grey.shade300),
                            const SizedBox(height: 8),
                            Text(t("no_image_available"),
                                style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
                          ],
                        ),
                      ),

                // ── CONTENT CARD ──────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title + Status row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: _green900,
                                height: 1.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: statusColor.withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(_statusIcon(status), color: statusColor, size: 13),
                                const SizedBox(width: 5),
                                Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: statusColor,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // ── Info Cards ─────────────────────────
                      _infoCard(
                        icon: Icons.location_on_rounded,
                        iconColor: const Color(0xFF1565C0),
                        iconBg: const Color(0xFFE3F2FD),
                        label: t("location_info"),
                        value: address,
                      ),
                      const SizedBox(height: 12),
                      _infoCard(
                        icon: Icons.info_outline_rounded,
                        iconColor: _green700,
                        iconBg: _green50,
                        label: t("current_status"),
                        value: _statusLabel(status),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case "resolved": return t("status_resolved_msg");
      case "assigned": return t("status_assigned_msg");
      case "pending":  return t("status_pending_msg");
      default:         return t("status_unknown");
    }
  }

  Widget _infoCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                      letterSpacing: 0.3,
                    )),
                const SizedBox(height: 4),
                Text(value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _green900,
                      height: 1.4,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}