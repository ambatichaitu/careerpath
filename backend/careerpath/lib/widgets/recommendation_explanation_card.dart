import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'score_breakdown_dialog.dart';

/// Compact, collapsed-by-default expandable panel explaining why a career role
/// was recommended based on actual normalized skill overlap and domain matching.
class RecommendationExplanationPanel extends StatefulWidget {
  final JobRole role;
  final UserProfile userProfile;

  const RecommendationExplanationPanel({
    super.key,
    required this.role,
    required this.userProfile,
  });

  @override
  State<RecommendationExplanationPanel> createState() =>
      _RecommendationExplanationPanelState();
}

class _RecommendationExplanationPanelState
    extends State<RecommendationExplanationPanel> {
  bool _isExpanded = false;
  bool _showAllMatched = false;
  bool _showAllMissing = false;

  static const int _initialSkillLimit = 6;

  @override
  void didUpdateWidget(covariant RecommendationExplanationPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.role.onetCode != widget.role.onetCode ||
        oldWidget.role.readinessScore != widget.role.readinessScore ||
        oldWidget.role.matchedSkills.length != widget.role.matchedSkills.length) {
      _showAllMatched = false;
      _showAllMissing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    final exp = role.resolveExplanation(widget.userProfile);
    final domainInfo = role.resolveDomainRelevance(widget.userProfile.interestDomain);
    final matched = role.uniqueMatchedSkills;
    final missingPriority = role.resolvedPriorityMissingSkills;

    final visibleMatched = _showAllMatched
        ? matched
        : matched.take(_initialSkillLimit).toList();
    final visibleMissing = _showAllMissing
        ? missingPriority
        : missingPriority.take(_initialSkillLimit).toList();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isExpanded
              ? AppTheme.primaryIndigo.withValues(alpha: 0.3)
              : AppTheme.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 16,
                    color: AppTheme.primaryIndigo,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Why is this recommended for you?',
                      style: AppTheme.fontBody(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryIndigo,
                      ),
                    ),
                  ),
                  Icon(
                    _isExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                    color: AppTheme.primaryIndigo,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded) ...[
            const Divider(height: 1, color: AppTheme.borderLight),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A. Personalized explanation
                  Text(
                    exp.headline,
                    style: AppTheme.fontBody(
                      fontSize: 12.5,
                      color: AppTheme.textPrimary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // D. Domain relevance badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: domainInfo.isFallbackMatch
                          ? AppTheme.accentAmber.withValues(alpha: 0.12)
                          : domainInfo.isDirectDomainMatch
                              ? AppTheme.secondaryTeal.withValues(alpha: 0.1)
                              : const Color(0xFFE2E8F0).withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          domainInfo.isFallbackMatch
                              ? Icons.explore_outlined
                              : domainInfo.isDirectDomainMatch
                                  ? Icons.verified_outlined
                                  : Icons.category_outlined,
                          size: 14,
                          color: domainInfo.isFallbackMatch
                              ? const Color(0xFF92400E)
                              : domainInfo.isDirectDomainMatch
                                  ? AppTheme.secondaryTeal
                                  : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            domainInfo.label,
                            style: AppTheme.fontBody(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: domainInfo.isFallbackMatch
                                  ? const Color(0xFF92400E)
                                  : domainInfo.isDirectDomainMatch
                                      ? AppTheme.secondaryTeal
                                      : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // B. Matching skills
                  Text(
                    'Matching skills (${matched.length})',
                    style: AppTheme.fontBody(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (matched.isEmpty)
                    Text(
                      'No matching confirmed skills yet for this career.',
                      style: AppTheme.fontBody(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    )
                  else ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: visibleMatched
                          .map(
                            (skill) => _SkillTag(
                              label: skill,
                              isMatched: true,
                            ),
                          )
                          .toList(),
                    ),
                    if (matched.length > _initialSkillLimit) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () =>
                            setState(() => _showAllMatched = !_showAllMatched),
                        child: Text(
                          _showAllMatched
                              ? 'Show fewer matched skills'
                              : '+${matched.length - _initialSkillLimit} more matched skills',
                          style: AppTheme.fontBody(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryIndigo,
                          ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),

                  // C. Missing skills
                  Text(
                    'Skills to develop (${missingPriority.length})',
                    style: AppTheme.fontBody(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (missingPriority.isEmpty)
                    Text(
                      role.resolvedCoverageAvailable
                          ? 'All currently listed technical skill requirements match your profile.'
                          : 'No specific technical skill requirements are listed for this role.',
                      style: AppTheme.fontBody(
                        fontSize: 11.5,
                        color: role.resolvedCoverageAvailable
                            ? const Color(0xFF065F46)
                            : AppTheme.textSecondary,
                      ),
                    )
                  else ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: visibleMissing
                          .map(
                            (item) => _SkillTag(
                              label: item.isInDemand
                                  ? '${item.skill} • High priority'
                                  : item.skill,
                              isMatched: false,
                            ),
                          )
                          .toList(),
                    ),
                    if (missingPriority.length > _initialSkillLimit) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () =>
                            setState(() => _showAllMissing = !_showAllMissing),
                        child: Text(
                          _showAllMissing
                              ? 'Show fewer skills to develop'
                              : '+${missingPriority.length - _initialSkillLimit} more skills to develop',
                          style: AppTheme.fontBody(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryIndigo,
                          ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),

                  // E. Recommended next step
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryIndigo.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.primaryIndigo.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recommended next step',
                          style: AppTheme.fontBody(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryIndigo,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          exp.nextStep,
                          style: AppTheme.fontBody(
                            fontSize: 12,
                            color: AppTheme.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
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
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'How is this score calculated?',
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
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SkillTag extends StatelessWidget {
  final String label;
  final bool isMatched;

  const _SkillTag({
    required this.label,
    required this.isMatched,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isMatched
            ? AppTheme.accentEmerald.withValues(alpha: 0.12)
            : AppTheme.accentAmber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isMatched
              ? AppTheme.accentEmerald.withValues(alpha: 0.3)
              : AppTheme.accentAmber.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isMatched
                ? Icons.check_circle_rounded
                : Icons.trending_up_rounded,
            size: 12,
            color: isMatched ? AppTheme.accentEmerald : const Color(0xFFB45309),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: AppTheme.fontBody(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isMatched
                    ? const Color(0xFF065F46)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
