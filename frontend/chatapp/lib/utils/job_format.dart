import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/job_model.dart';

class JobFormat {
  static final NumberFormat _compact = NumberFormat.compact();

  static Color scoreColor(int score) {
    if (score >= 80) return const Color(0xFF2E7D32);
    if (score >= 50) return const Color(0xFFEF6C00);
    return const Color(0xFFC62828);
  }

  static String scoreLabel(int score) {
    if (score >= 80) return 'Strong match';
    if (score >= 50) return 'Partial match';
    return 'Weak match';
  }

  static String? salary(Job job) {
    final min = job.salaryMin;
    final max = job.salaryMax;

    if (min == null && max == null) return null;

    if (min != null && max != null && min != max) {
      return '${_compact.format(min)} – ${_compact.format(max)} / year';
    }

    return '${_compact.format(min ?? max)} / year';
  }

  static String? posted(Job job) {
    final created = job.created;

    if (created == null) return null;

    final days = DateTime.now().difference(created).inDays;

    if (days <= 0) return 'Posted today';
    if (days == 1) return 'Posted yesterday';
    if (days < 30) return 'Posted $days days ago';

    return 'Posted ${DateFormat('d MMM yyyy').format(created)}';
  }

  static String? contract(Job job) {
    switch (job.contractTime) {
      case 'full_time':
        return 'Full-time';
      case 'part_time':
        return 'Part-time';
      default:
        return null;
    }
  }
}
