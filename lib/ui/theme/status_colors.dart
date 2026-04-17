// lib/ui/theme/status_colors.dart
import 'package:flutter/material.dart';

class StatusColors {
  static const present = Color(0xFF2E7D32);
  static const absent  = Color(0xFFC62828);
  static const warning = Color(0xFFF57F17);
  static const primary = Color(0xFF1565C0);

  static Color forStatus(String status) {
    switch (status) {
      case 'present': return present;
      case 'absent':  return absent;
      case 'late':    return warning;
      case 'excused': return primary;
      default:        return Colors.grey;
    }
  }

  static Color bgForStatus(String status) {
    switch (status) {
      case 'present': return const Color(0xFFE8F5E9);
      case 'absent':  return const Color(0xFFFFEBEE);
      case 'late':    return const Color(0xFFFFF3E0);
      case 'excused': return const Color(0xFFE3F2FD);
      default:        return Colors.grey.shade100;
    }
  }

  static String labelRu(String status) {
    switch (status) {
      case 'present': return 'П';
      case 'absent':  return 'О';
      case 'late':    return 'З';
      case 'excused': return 'У';
      default:        return '—';
    }
  }
}
