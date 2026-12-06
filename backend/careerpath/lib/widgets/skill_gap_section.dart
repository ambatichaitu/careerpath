import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'score_breakdown_dialog.dart';

enum SkillGapFilter { all, matched, missing }

/// Enhanced Skill-Gap Analysis section displaying canonical skill coverage,
/// weighted-vs-unweighted metric comparison, local filters, matched strengths,
/// evidence-based learning priorities, and next-step actions.
class SkillGapSection extends StatefulWidget {
  final JobRole role;
  final UserProfile userProfile;
  final VoidCallback onExploreRoadmap;
  final VoidCallback onExploreCourses;

  const SkillGapSection({
    super.key,
    required this.role,
    required this.userProfile,
    required this.onExploreRoadmap,
    required this.onExploreCourses,
  });

  @override
  State<SkillGapSection> createState() => _SkillGapSectionState();
}

class _SkillGapSectionState extends State<SkillGapSection> {
  SkillGapFilter _activeFilter = SkillGapFilter.all;

  @override
  void didUpdateWidget(covariant SkillGapSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.role.onetCode != widget.role.onetCode ||
        oldWidget.role.roleId != widget.role.roleId) {
      _activeFilter = SkillGapFilter.all;
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    final matchedDetails = role.resolvedMatchedDetails;
    final missingDetails = role.resolvedPriorityMissingSkills;
    final matchedCount = role.resolvedMatchedCount;
    final missingCount = role.resolvedMissingCount;
    final totalRequired = role.resolvedTotalRequiredCount;
    final coveragePct = role.resolvedSkillCoveragePercent;
    final coverageAvailable = role.resolvedCoverageAvailable;
    final domainInfo = role.resolveDomainRelevance(widget.userProfile.interestDomain);

    final double coverageFraction =
        (coverageAvailable && coveragePct != null) ? (coveragePct / 100.0).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Overview & Coverage Summary Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderLight),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Skill-Gap Analysis',
                style: AppTheme.fontHeading(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Target Career: ${role.title}',
                style: AppTheme.fontBody(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryIndigo,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                domainInfo.label,
                style: AppTheme.fontBody(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: domainInfo.isFallbackMatch
                      ? const Color(0xFF92400E)
                      : AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 14),

              // Coverage vs Weighted Score distinction cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 340;
                  final coverageCard = _OverviewMetricBox(
                    title: 'Skill Coverage',
                    value: role.formattedSkillCoverage,
                    subtitle: coverageAvailable
                        ? '$matchedCount of $totalRequired unique required skills'
                        : 'No O*NET technical requirements listed',
                    accentColor: coverageAvailable
                        ? AppTheme.accentEmerald
                        : AppTheme.textMuted,
                    icon: Icons.pie_chart_outline_rounded,
                  );
                  final weightedCard = _OverviewMetricBox(
                    title: 'Weighted Match Score',
                    value: '${role.readinessScore}%',
                    subtitle: 'In-demand 1.5x • Standard 1.0x',
                    accentColor: AppTheme.primaryIndigo,
                    icon: Icons.analytics_outlined,
                  );

                  if (compact) {
                    return Column(
                      children: [
                        coverageCard,
                        const SizedBox(height: 8),
                        weightedCard,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: coverageCard),
                      const SizedBox(width: 10),
                      Expanded(child: weightedCard),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),

              // Info button explaining distinction between Skill Coverage & Match Score
              Tooltip(
                message: 'Compare weighted match score vs unweighted skill coverage',
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => showScoreBreakdownDialog(context, role),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 15,
                          color: AppTheme.primaryIndigo,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Why Skill Coverage and Weighted Score can differ',
                            style: AppTheme.fontBody(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryIndigo,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Segmented Skill Coverage Bar Visualization (zero external chart dependency)
              if (coverageAvailable) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Matched ($matchedCount)',
                        style: AppTheme.fontBody(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF065F46),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Missing ($missingCount)',
                        textAlign: TextAlign.right,
                        style: AppTheme.fontBody(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 12,
                    child: Row(
                      children: [
                        if (coverageFraction > 0)
                          Expanded(
                            flex: (coverageFraction * 1000).round().clamp(1, 1000),
                            child: Container(color: AppTheme.accentEmerald),
                          ),
                        if (coverageFraction < 1)
                          Expanded(
                            flex: ((1.0 - coverageFraction) * 1000)
                                .round()
                                .clamp(1, 1000),
                            child: Container(
                              color: AppTheme.accentAmber.withValues(alpha: 0.45),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Skill coverage is unavailable because this O*NET occupation record currently lists 0 technical skill requirements.',
                    style: AppTheme.fontBody(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Numerical summary pills
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CountPill(
                    label: '$totalRequired Required',
                    bgColor: const Color(0xFFF1F5F9),
                    fgColor: AppTheme.textPrimary,
                    icon: Icons.list_alt_rounded,
                  ),
                  _CountPill(
                    label: '$matchedCount Matched',
                    bgColor: const Color(0xFFD1FAE5),
                    fgColor: const Color(0xFF065F46),
                    icon: Icons.check_circle_rounded,
                  ),
                  _CountPill(
                    label: '$missingCount Missing',
                    bgColor: const Color(0xFFFEF3C7),
                    fgColor: const Color(0xFF92400E),
                    icon: Icons.trending_up_rounded,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. Local Skill Filters (no backend calls)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('All Skills ($totalRequired)'),
              selected: _activeFilter == SkillGapFilter.all,
              onSelected: (_) =>
                  setState(() => _activeFilter = SkillGapFilter.all),
              selectedColor: AppTheme.primaryIndigo.withValues(alpha: 0.14),
              labelStyle: AppTheme.fontBody(
                fontSize: 12,
                fontWeight: _activeFilter == SkillGapFilter.all
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: _activeFilter == SkillGapFilter.all
                    ? AppTheme.primaryIndigo
                    : AppTheme.textSecondary,
              ),
            ),
            ChoiceChip(
              label: Text('Matched ($matchedCount)'),
              selected: _activeFilter == SkillGapFilter.matched,
              onSelected: (_) =>
                  setState(() => _activeFilter = SkillGapFilter.matched),
              selectedColor: AppTheme.accentEmerald.withValues(alpha: 0.16),
              labelStyle: AppTheme.fontBody(
                fontSize: 12,
                fontWeight: _activeFilter == SkillGapFilter.matched
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: _activeFilter == SkillGapFilter.matched
                    ? const Color(0xFF065F46)
                    : AppTheme.textSecondary,
              ),
            ),
            ChoiceChip(
              label: Text('Missing ($missingCount)'),
              selected: _activeFilter == SkillGapFilter.missing,
              onSelected: (_) =>
                  setState(() => _activeFilter = SkillGapFilter.missing),
              selectedColor: AppTheme.accentAmber.withValues(alpha: 0.18),
              labelStyle: AppTheme.fontBody(
                fontSize: 12,
                fontWeight: _activeFilter == SkillGapFilter.missing
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: _activeFilter == SkillGapFilter.missing
                    ? const Color(0xFF92400E)
                    : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 3. Matched Skills Section: Your Existing Strengths
        if (_activeFilter == SkillGapFilter.all ||
            _activeFilter == SkillGapFilter.matched) ...[
          Text(
            'Your Existing Strengths (${matchedDetails.length})',
            style: AppTheme.fontHeading(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (matchedDetails.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Text(
                'No matched technical skills were identified yet. Start with the learning priorities below and follow your roadmap to build your strengths.',
                style: AppTheme.fontBody(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: matchedDetails.map((item) {
                final badgeSuffix = item.isInDemand ? ' • In-Demand' : '';
                return Container(
                  constraints: const BoxConstraints(maxWidth: 320),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: Color(0xFF065F46),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${item.skill} — Matched$badgeSuffix',
                          style: AppTheme.fontBody(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF065F46),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 20),
        ],

        // 4. Missing Skills Section: Skills You Need to Develop
        if (_activeFilter == SkillGapFilter.all ||
            _activeFilter == SkillGapFilter.missing) ...[
          Text(
            'Skills You Need to Develop (${missingDetails.length})',
            style: AppTheme.fontHeading(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            role.resolvedPriorityExplanation,
            style: AppTheme.fontBody(
              fontSize: 12,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          if (missingDetails.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Text(
                'No missing skills were identified from the current career requirements. Note: matching listed O*NET tools does not by itself confirm overall job readiness—continue building projects and interview practice.',
                style: AppTheme.fontBody(
                  fontSize: 12.5,
                  color: const Color(0xFF065F46),
                  height: 1.4,
                ),
              ),
            )
          else
            Column(
              children: missingDetails.map((item) {
                final isHigh = item.priorityLabel.toLowerCase().contains('high');
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isHigh
                          ? AppTheme.accentAmber.withValues(alpha: 0.5)
                          : AppTheme.borderLight,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        isHigh
                            ? Icons.star_rounded
                            : Icons.add_circle_outline_rounded,
                        size: 18,
                        color: isHigh
                            ? const Color(0xFFD97706)
                            : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.skill,
                              style: AppTheme.fontBody(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _MiniStatusBadge(
                                  label: item.priorityLabel,
                                  bgColor: isHigh
                                      ? const Color(0xFFFEF3C7)
                                      : const Color(0xFFF1F5F9),
                                  fgColor: isHigh
                                      ? const Color(0xFF92400E)
                                      : AppTheme.textSecondary,
                                ),
                                const _MiniStatusBadge(
                                  label: 'Missing',
                                  bgColor: Color(0xFFF8FAFC),
                                  fgColor: AppTheme.textMuted,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (role.courses.isNotEmpty)
                        TextButton(
                          onPressed: widget.onExploreCourses,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            minimumSize: Size.zero,
                          ),
                          child: Text(
                            'Courses',
                            style: AppTheme.fontBody(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryIndigo,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 16),
        ],

        // 5. Recommended Learning Priorities Summary: What Should You Learn Next?
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryIndigo.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.primaryIndigo.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What Should You Learn Next?',
                style: AppTheme.fontHeading(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                missingDetails.isNotEmpty
                    ? (role.resolvedHasPriorityDifferentiation
                        ? 'Priority list ranked by supported O*NET importance weights (not a mandatory learning sequence):'
                        : 'Top listed requirements in neutral order (relative priority weights unavailable in O*NET):')
                    : 'All listed technical requirements are covered—focus on applied projects and interview prep.',
                style: AppTheme.fontBody(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              if (missingDetails.isNotEmpty) ...[
                const SizedBox(height: 10),
                ...missingDetails.take(5).toList().asMap().entries.map((entry) {
                  final rank = entry.key + 1;
                  final item = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryIndigo,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Text(
                            '$rank',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${item.skill} (${item.priorityLabel})',
                            style: AppTheme.fontBody(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onExploreRoadmap,
                  icon: const Icon(Icons.route_rounded, size: 17),
                  label: const Text(
                    'Explore Your Learning Roadmap',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OverviewMetricBox extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color accentColor;
  final IconData icon;

  const _OverviewMetricBox({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accentColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.fontBody(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTheme.fontHeading(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTheme.fontBody(
              fontSize: 10.5,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;
  final IconData icon;

  const _CountPill({
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTheme.fontBody(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatusBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _MiniStatusBadge({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTheme.fontBody(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fgColor,
        ),
      ),
    );
  }
}
