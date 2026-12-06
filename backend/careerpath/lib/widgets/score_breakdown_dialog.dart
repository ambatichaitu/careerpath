import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// Displays an accurate, student-friendly explanation of how the deterministic
/// weighted skill-matching score and unweighted skill coverage are calculated.
Future<void> showScoreBreakdownDialog(BuildContext context, JobRole role) {
  final breakdown = role.resolveScoreBreakdown();
  final hasWeights = breakdown.matchedSkillWeight != null &&
      breakdown.totalRequiredSkillWeight != null &&
      breakdown.totalRequiredSkillWeight! > 0;

  return showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryIndigo.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.calculate_rounded,
                color: AppTheme.primaryIndigo,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'How is your match score calculated?',
                style: AppTheme.fontHeading(fontSize: 16.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                role.title,
                style: AppTheme.fontHeading(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryIndigo,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetricComparisonChip(
                    label: 'Weighted Match Score',
                    value: '${breakdown.weightedScorePercent}%',
                    color: AppTheme.primaryIndigo,
                  ),
                  _MetricComparisonChip(
                    label: 'Skill Coverage',
                    value: role.formattedSkillCoverage,
                    color: AppTheme.secondaryTeal,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weighted Score Formula',
                      style: AppTheme.fontBody(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Match Score = round((Matched Skill Weight / Total Required Weight) × 100)',
                      style: AppTheme.fontBody(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (hasWeights) ...[
                      const SizedBox(height: 6),
                      Text(
                        breakdown.summary,
                        style: AppTheme.fontBody(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryIndigo,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Key Details',
                style: AppTheme.fontHeading(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              ...breakdown.notes.map(
                (note) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 5),
                        child: Icon(Icons.circle, size: 6, color: AppTheme.primaryIndigo),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          note,
                          style: AppTheme.fontBody(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: const Text('Got it'),
          ),
        ],
      );
    },
  );
}

class _MetricComparisonChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricComparisonChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTheme.fontBody(fontSize: 10.5, color: AppTheme.textSecondary),
          ),
          Text(
            value,
            style: AppTheme.fontHeading(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
