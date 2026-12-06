import 'package:flutter/material.dart';
import '../models/job_model.dart';
import '../utils/constants.dart';
import '../utils/job_format.dart';
import '../utils/responsive.dart';

class JobCard extends StatelessWidget {
  final Job job;
  final VoidCallback onTap;

  const JobCard({super.key, required this.job, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = Responsive.of(context);

    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final secondaryColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final subtitle = [
      job.company,
      job.location,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' • ');

    final salary = JobFormat.salary(job);
    final posted = JobFormat.posted(job);

    return Padding(
      padding: r.symmetricPadding(horizontal: 16, vertical: 6),
      child: Material(
        color: isDark ? AppColors.darkCard : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(r.r(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(r.r(16)),
          onTap: onTap,
          child: Padding(
            padding: r.symmetricPadding(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        job.title,
                        style: TextStyle(
                          fontSize: r.sp(16),
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                    ),
                    if (job.matchScore != null) ...[
                      SizedBox(width: r.w(8)),
                      MatchBadge(score: job.matchScore!),
                    ],
                  ],
                ),
                if (subtitle.isNotEmpty) ...[
                  SizedBox(height: r.h(4)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: r.sp(13),
                      color: secondaryColor,
                    ),
                  ),
                ],
                if (salary != null || posted != null) ...[
                  SizedBox(height: r.h(6)),
                  Text(
                    [salary, posted].whereType<String>().join('  ·  '),
                    style: TextStyle(
                      fontSize: r.sp(12),
                      color: secondaryColor,
                    ),
                  ),
                ],
                if (job.matchReason != null &&
                    job.matchReason!.isNotEmpty) ...[
                  SizedBox(height: r.h(8)),
                  Text(
                    job.matchReason!,
                    style: TextStyle(
                      fontSize: r.sp(13),
                      color: textColor,
                      height: 1.3,
                    ),
                  ),
                ],
                if (job.missingSkills.isNotEmpty) ...[
                  SizedBox(height: r.h(6)),
                  Text(
                    'Missing: ${job.missingSkills.join(', ')}',
                    style: TextStyle(
                      fontSize: r.sp(12),
                      color: JobFormat.scoreColor(50),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MatchBadge extends StatelessWidget {
  final int score;

  const MatchBadge({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final color = JobFormat.scoreColor(score);

    return Container(
      padding: r.symmetricPadding(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(r.r(12)),
      ),
      child: Text(
        '$score% match',
        style: TextStyle(
          fontSize: r.sp(12),
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
