import 'package:careerpath/models/models.dart';
import 'package:careerpath/screens/dashboard_screen.dart';
import 'package:careerpath/screens/role_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

JobRole _buildDetailedRole({
  bool isFallback = false,
  bool includeBackendMeta = true,
  List<String> matched = const ['Python', 'SQL'],
  List<String> missing = const ['Docker', 'Kubernetes', 'Terraform'],
  List<String> inDemand = const ['Python', 'Docker'],
  int score = 55,
  double? coveragePct = 40.0,
}) {
  return JobRole.fromJson({
    'role_id': 10,
    'onet_code': '15-1252.00',
    'title': 'Software Systems Architects & Infrastructure Engineers',
    'description': 'Architect scalable distributed cloud and software systems.',
    'domain': 'Investigative',
    'typical_education': "Bachelor's Degree in Computer Science or Software Engineering",
    'readiness_score': score,
    'matched_skills': matched,
    'missing_skills': missing,
    'essential_skills': const ['Critical Thinking'],
    'in_demand_skills': inDemand,
    'recommended_next_skills': missing,
    'explanation': 'Career Profile Match: $score%.',
    'roadmap': const ['[Skill-Personalized] Practice Docker containers.'],
    'courses_and_certs': const [
      {
        'skill': 'Docker',
        'course_title': 'Explore Docker Courses',
        'platform': 'Coursera Search',
        'certification': 'Recommended focus: Docker',
        'search_url': 'https://www.coursera.org/search?query=Docker',
        'is_search_link': true,
      }
    ],
    'internships': const [],
    'interview_questions': const ['Explain containerization.'],
    'is_fallback_match': isFallback,
    if (includeBackendMeta) ...{
      'total_required_skills': matched.length + missing.length,
      'matched_skill_count': matched.length,
      'missing_skill_count': missing.length,
      'skill_coverage_percent': coveragePct,
      'coverage_available': (matched.length + missing.length) > 0,
      'matched_skill_weight': 2.5,
      'total_required_skill_weight': 6.0,
      'has_priority_differentiation': inDemand.isNotEmpty,
      'priority_explanation': inDemand.isNotEmpty
          ? 'Prioritized using in-demand skill flags and scoring weights: In-Demand skills (1.5x weight) appear ahead of Standard skills (1.0x).'
          : 'Relative learning priority is unavailable because all skills carry equal 1.0x weight.',
      'domain_relevance': {
        'status': isFallback ? 'fallback' : 'direct_match',
        'label': isFallback
            ? 'Broader catalog exploration result'
            : 'Matches your selected Software career domain',
        'detail': isFallback ? 'Shown from general catalog.' : 'Matches domain.',
        'is_direct_domain_match': !isFallback,
        'is_fallback_match': isFallback,
      },
      'score_breakdown': {
        'formula': 'round((matched_skill_weight / total_required_skill_weight) * 100)',
        'in_demand_weight': 1.5,
        'standard_weight': 1.0,
        'matched_skill_weight': 2.5,
        'total_required_skill_weight': 6.0,
        'weighted_score_percent': score,
        'skill_coverage_percent': coveragePct,
        'uses_interests_for_filtering_only': true,
        'uses_machine_learning': false,
        'summary': 'Matched weight 2.5 / Total required weight 6 = $score% weighted skill match.',
        'notes': const [
          'Computed deterministically from normalized skill overlap.',
          'In-demand required skills carry 1.5x weight; standard technical skills carry 1.0x weight.',
          'Selected career interests filter roles only and do not guarantee employment.',
        ],
      },
      'recommendation_explanation': {
        'headline': isFallback
            ? 'Your Python and SQL skills align with 2 of 5 technical requirements. Shown as a broader catalog suggestion.'
            : 'Your existing Python and SQL skills align with 2 of 5 requirements in Software.',
        'domain_status': isFallback ? 'fallback' : 'direct_match',
        'domain_label': isFallback
            ? 'Broader catalog exploration result'
            : 'Matches your selected Software career domain',
        'domain_detail': '',
        'next_step': 'Start by developing Docker (high-priority in-demand requirement) next.',
        'matched_count': matched.length,
        'missing_count': missing.length,
        'total_required_skills': matched.length + missing.length,
        'edge_case': isFallback ? 'fallback_match' : 'partial_match',
      },
    },
  });
}

Future<void> _scrollToWidget(WidgetTester tester, Finder finder) async {
  // Drag first so off-screen items enter viewport, then center away from FAB.
  for (var i = 0; i < 6; i++) {
    if (finder.evaluate().isNotEmpty) {
      final box = tester.renderObject(finder) as RenderBox;
      final topLeft = box.localToGlobal(Offset.zero);
      if (topLeft.dy >= 80 && topLeft.dy <= 440) {
        break;
      }
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
  }
}

void main() {
  final defaultProfile = UserProfile(
    email: 'student@pathfinder.edu',
    name: 'Ananya',
    academicYear: 3,
    interestDomain: 'Software',
    skills: const ['Python', 'SQL'],
    onboardingCompleted: true,
  );

  testWidgets('Stage 11: Dashboard recommendation explanation is collapsed initially and expands/collapses cleanly',
      (WidgetTester tester) async {
    final role = _buildDetailedRole();
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(userProfile: defaultProfile, roles: [role]),
      ),
    );
    await tester.pumpAndSettle();

    // Initially collapsed: prompt visible, detailed explanation body hidden
    expect(find.text('Why is this recommended for you?'), findsOneWidget);
    expect(find.text('Matching skills (2)'), findsNothing);
    expect(find.text('Recommended next step'), findsNothing);

    // Expand explanation in-place without navigating away
    await _scrollToWidget(tester, find.text('Why is this recommended for you?'));
    await tester.tap(find.text('Why is this recommended for you?'));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.byType(RoleDetailScreen), findsNothing);
    expect(find.text('Matching skills (2)'), findsOneWidget);
    expect(find.text('Skills to develop (3)'), findsOneWidget);
    expect(find.text('Recommended next step'), findsOneWidget);
    expect(find.text('How is this score calculated?'), findsOneWidget);
    expect(find.textContaining('Docker • High priority'), findsOneWidget);

    // Collapse back cleanly
    await tester.tap(find.text('Why is this recommended for you?'));
    await tester.pumpAndSettle();
    expect(find.text('Matching skills (2)'), findsNothing);
  });

  testWidgets('Stage 11: Score breakdown dialog opens with exact formula and fallback badge is accurate',
      (WidgetTester tester) async {
    final fallbackRole = _buildDetailedRole(isFallback: true, score: 42, coveragePct: 40.0);
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          userProfile: defaultProfile.copyWith(interestDomain: 'Quantum'),
          roles: [fallbackRole],
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Fallback role clearly labeled and never described as direct domain match
    await _scrollToWidget(tester, find.text('Broader catalog exploration result'));
    expect(find.text('Broader catalog exploration result'), findsOneWidget);

    await _scrollToWidget(tester, find.text('Score info'));
    await tester.tap(find.text('Score info'));
    await tester.pumpAndSettle();

    expect(find.text('How is your match score calculated?'), findsOneWidget);
    expect(find.textContaining('Matched Skill Weight / Total Required Weight'), findsOneWidget);
    expect(find.text('Weighted Match Score'), findsOneWidget);
    expect(find.text('Skill Coverage'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('How is your match score calculated?'), findsNothing);
  });

  testWidgets('Stage 11: Enhanced Skill-Gap overview, local filters, priorities, and roadmap scroll work',
      (WidgetTester tester) async {
    final role = _buildDetailedRole(
      score: 60,
      coveragePct: 40.0,
      matched: const ['Python', 'SQL'],
      missing: const ['Docker', 'Kubernetes', 'Terraform'],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RoleDetailScreen(role: role, userProfile: defaultProfile),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your Skill-Gap Analysis'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('60%'), findsWidgets);
    expect(find.text('5 Required'), findsOneWidget);
    expect(find.text('2 Matched'), findsOneWidget);
    expect(find.text('3 Missing'), findsOneWidget);

    expect(find.text('Your Existing Strengths (2)'), findsOneWidget);
    expect(find.text('Skills You Need to Develop (3)'), findsOneWidget);
    expect(find.text('High Priority'), findsOneWidget);
    expect(find.text('Standard Priority'), findsWidgets);

    // Filter to Matched only -> Missing section hides immediately without network calls
    final matchedChip = find.widgetWithText(ChoiceChip, 'Matched (2)');
    await tester.ensureVisible(matchedChip);
    await tester.tap(matchedChip);
    await tester.pumpAndSettle();
    expect(find.text('Your Existing Strengths (2)'), findsOneWidget);
    expect(find.text('Skills You Need to Develop (3)'), findsNothing);

    // Filter to Missing only -> Strengths hides immediately
    final missingChip = find.widgetWithText(ChoiceChip, 'Missing (3)');
    await tester.ensureVisible(missingChip);
    await tester.tap(missingChip);
    await tester.pumpAndSettle();
    expect(find.text('Your Existing Strengths (2)'), findsNothing);
    expect(find.text('Skills You Need to Develop (3)'), findsOneWidget);

    // Explore Your Learning Roadmap section is visible
    expect(find.text('What Should You Learn Next?'), findsOneWidget);
    expect(find.text('Explore Your Learning Roadmap'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stage 11: Missing optional API fields, zero requirements, long skill names, and zero missing state render safely',
      (WidgetTester tester) async {
    // Case A: Legacy JobRole without optional extended JSON fields + long skill name + 0 missing skills
    final fullLegacyRole = JobRole(
      roleId: 99,
      onetCode: '15-2051.00',
      title: 'Applied Machine Learning Research & Production Infrastructure Specialist',
      description: 'Develop ML systems.',
      typicalEducation: "Master's Degree",
      readinessScore: 100,
      matchedSkills: const [
        'Extremely Long Enterprise Distributed Computing Framework Architecture Skill Name',
      ],
      missingSkills: const [],
      essentialSkills: const [],
      inDemandSkills: const [],
      roadmap: const ['Continue portfolio depth'],
      courses: const [],
      internships: const [],
      interviewQuestions: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RoleDetailScreen(role: fullLegacyRole, userProfile: defaultProfile),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('100%'), findsWidgets);
    expect(
      find.textContaining('No missing skills were identified from the current career requirements'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    // Case B: Incomplete career with 0 required technical skills -> displays Unavailable coverage
    final incompleteRole = _buildDetailedRole(
      matched: const [],
      missing: const [],
      inDemand: const [],
      score: 0,
      coveragePct: null,
      includeBackendMeta: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RoleDetailScreen(role: incompleteRole, userProfile: defaultProfile),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.textContaining('currently lists 0 technical skill requirements'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stage 11: Responsive Dashboard & RoleDetail layouts render with zero overflow across 320px, 390px, 768px, 1280px',
      (WidgetTester tester) async {
    final role = _buildDetailedRole();
    final widths = <double>[320, 390, 768, 1280];

    for (final width in widths) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(userProfile: defaultProfile, roles: [role]),
        ),
      );
      await tester.pumpAndSettle();
      await _scrollToWidget(tester, find.text('Why is this recommended for you?'));
      await tester.tap(find.text('Why is this recommended for you?'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Dashboard overflow at width $width');

      final capturedErrors = <FlutterErrorDetails>[];
      final prevHandler = FlutterError.onError;
      FlutterError.onError = capturedErrors.add;
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: RoleDetailScreen(role: role, userProfile: defaultProfile),
          ),
        );
        await tester.pumpAndSettle();
      } finally {
        FlutterError.onError = prevHandler;
      }
      expect(
        capturedErrors.map((e) => e.toString()).join('\n'),
        isEmpty,
        reason: 'RoleDetail overflow at width $width',
      );
      expect(tester.takeException(), isNull, reason: 'RoleDetail overflow at width $width');
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Stage 12: Dashboard & RoleDetail hide repetitive O*NET badges while About dialog preserves required attribution',
      (WidgetTester tester) async {
    final role = _buildDetailedRole();

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(userProfile: defaultProfile, roles: [role]),
      ),
    );
    await tester.pumpAndSettle();

    // Repetitive UI badges/strings removed from main Dashboard card/hero
    expect(find.text('O*NET Verified'), findsNothing);
    expect(find.textContaining('O*NET database matches'), findsNothing);
    expect(find.textContaining('O*NET'), findsNothing);

    // Open consolidated About & Data Sources attribution dialog from AppBar info button
    await tester.tap(find.byTooltip('About CareerPath & Data Sources'));
    await tester.pumpAndSettle();

    expect(find.text('About CareerPath & Data Sources'), findsOneWidget);
    expect(find.textContaining('O*NET® 28.0 Database'), findsOneWidget);
    expect(find.textContaining('U.S. Department of Labor, Employment and Training Administration'), findsWidgets);
    expect(find.textContaining('Creative Commons Attribution 4.0 International'), findsOneWidget);
    expect(find.textContaining('onetcenter.org/license_db.html'), findsOneWidget);
    expect(find.textContaining('Processing & Adaptation Disclosure'), findsOneWidget);
    expect(find.textContaining('Trademark & Non-Endorsement Notice'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('About CareerPath & Data Sources'), findsNothing);
  });
}
