class UserProfile {
  final String email;
  final String name;
  final int academicYear;
  final String interestDomain;
  final List<String> skills;
  final String collegeName;
  final String branch;
  final int? graduationYear;
  final bool onboardingCompleted;

  UserProfile({
    required this.email,
    required this.name,
    required this.academicYear,
    required this.interestDomain,
    required this.skills,
    this.collegeName = '',
    this.branch = '',
    this.graduationYear,
    this.onboardingCompleted = false,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    int parsedYear = 1;
    final rawYear = json['academic_year'];
    if (rawYear is int) {
      parsedYear = rawYear;
    } else if (rawYear is String) {
      parsedYear = int.tryParse(rawYear) ?? 1;
    }

    List<String> parsedSkills = [];
    if (json['student_skills'] is List) {
      parsedSkills = (json['student_skills'] as List).map((e) => e.toString()).toList();
    } else if (json['skills'] is List) {
      parsedSkills = (json['skills'] as List).map((e) => e.toString()).toList();
    }

    String domain = 'Software';
    if (json['interests'] is List && (json['interests'] as List).isNotEmpty) {
      domain = (json['interests'] as List).first.toString();
    } else if (json['interest_domain'] != null) {
      domain = json['interest_domain'].toString();
    }

    return UserProfile(
      email: json['email'] ?? '',
      name: json['full_name'] ?? json['name'] ?? 'Student',
      academicYear: parsedYear,
      interestDomain: domain,
      skills: parsedSkills,
      collegeName: json['college_name'] ?? '',
      branch: json['branch'] ?? '',
      graduationYear: json['graduation_year'] as int?,
      onboardingCompleted: json['onboarding_completed'] ?? (parsedSkills.isNotEmpty),
    );
  }

  Map<String, dynamic> toJson() => {
    'email': email,
    'full_name': name,
    'name': name,
    'academic_year': academicYear,
    'interest_domain': interestDomain,
    'skills': skills,
    'student_skills': skills,
    'college_name': collegeName,
    'branch': branch,
    if (graduationYear != null) 'graduation_year': graduationYear,
    'onboarding_completed': onboardingCompleted,
  };

  UserProfile copyWith({
    String? email,
    String? name,
    int? academicYear,
    String? interestDomain,
    List<String>? skills,
    String? collegeName,
    String? branch,
    int? graduationYear,
    bool? onboardingCompleted,
  }) {
    return UserProfile(
      email: email ?? this.email,
      name: name ?? this.name,
      academicYear: academicYear ?? this.academicYear,
      interestDomain: interestDomain ?? this.interestDomain,
      skills: skills ?? this.skills,
      collegeName: collegeName ?? this.collegeName,
      branch: branch ?? this.branch,
      graduationYear: graduationYear ?? this.graduationYear,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}

String normalizeSkillForDisplayKey(String skill) {
  const aliases = <String, String>{
    'python3': 'python',
    'py': 'python',
    'js': 'javascript',
    'ts': 'typescript',
    'node': 'node.js',
    'nodejs': 'node.js',
    'reactjs': 'react',
    'react.js': 'react',
    'nextjs': 'next.js',
    'postgres': 'postgresql',
    'pgsql': 'postgresql',
    'cplusplus': 'c++',
    'cpp': 'c++',
    'c#': 'c sharp',
    'csharp': 'c sharp',
    'k8s': 'kubernetes',
    'golang': 'go',
    'aws': 'amazon web services',
    'gcp': 'google cloud platform',
    'azure': 'microsoft azure',
    'html5': 'html',
    'css3': 'css',
    'xhtml': 'html',
    'sklearn': 'scikit-learn',
    'scikit learn': 'scikit-learn',
    'dotnet': '.net',
    '.net core': '.net',
    '.net framework': '.net',
    'dot net': '.net',
    'powerbi': 'power bi',
    'power-bi': 'power bi',
    'ml': 'machine learning',
  };
  final cleaned = skill.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return aliases[cleaned] ?? cleaned;
}

List<String> deduplicateSkillsList(List<String> skills) {
  final seen = <String>{};
  final out = <String>[];
  for (final skill in skills) {
    final trimmed = skill.trim();
    if (trimmed.isEmpty) continue;
    final key = normalizeSkillForDisplayKey(trimmed);
    if (key.isNotEmpty && seen.add(key)) {
      out.add(trimmed);
    }
  }
  return out;
}

class SkillDetailItem {
  final String skill;
  final String status;
  final String priorityLabel;
  final String? importanceLabel;
  final int? priorityRank;
  final double weight;
  final bool isInDemand;
  final String? reason;

  const SkillDetailItem({
    required this.skill,
    required this.status,
    this.priorityLabel = 'Standard Priority',
    this.importanceLabel,
    this.priorityRank,
    this.weight = 1.0,
    this.isInDemand = false,
    this.reason,
  });

  factory SkillDetailItem.fromJson(Map<String, dynamic> json) {
    final rawWeight = json['weight'];
    final parsedWeight = rawWeight is num
        ? rawWeight.toDouble()
        : double.tryParse(rawWeight?.toString() ?? '') ?? 1.0;

    return SkillDetailItem(
      skill: json['skill']?.toString() ?? '',
      status: json['status']?.toString() ?? 'missing',
      priorityLabel: json['priority_label']?.toString() ?? 'Standard Priority',
      importanceLabel: json['importance_label']?.toString(),
      priorityRank: json['priority_rank'] is int
          ? json['priority_rank'] as int
          : int.tryParse(json['priority_rank']?.toString() ?? ''),
      weight: parsedWeight,
      isInDemand: json['is_in_demand'] == true,
      reason: json['reason']?.toString(),
    );
  }
}

class DomainRelevanceInfo {
  final String status;
  final String label;
  final String detail;
  final bool isDirectDomainMatch;
  final bool isFallbackMatch;
  final String? selectedDomain;

  const DomainRelevanceInfo({
    required this.status,
    required this.label,
    required this.detail,
    this.isDirectDomainMatch = false,
    this.isFallbackMatch = false,
    this.selectedDomain,
  });

  factory DomainRelevanceInfo.fromJson(Map<String, dynamic> json) {
    return DomainRelevanceInfo(
      status: json['status']?.toString() ?? 'all_domains',
      label: json['label']?.toString() ?? 'General career catalog match',
      detail: json['detail']?.toString() ?? '',
      isDirectDomainMatch: json['is_direct_domain_match'] == true,
      isFallbackMatch: json['is_fallback_match'] == true,
      selectedDomain: json['selected_domain']?.toString(),
    );
  }
}

class ScoreBreakdownInfo {
  final String formula;
  final double inDemandWeight;
  final double standardWeight;
  final double? matchedSkillWeight;
  final double? totalRequiredSkillWeight;
  final int weightedScorePercent;
  final double? skillCoveragePercent;
  final bool usesInterestsForFilteringOnly;
  final bool usesMachineLearning;
  final String summary;
  final List<String> notes;

  const ScoreBreakdownInfo({
    required this.formula,
    this.inDemandWeight = 1.5,
    this.standardWeight = 1.0,
    this.matchedSkillWeight,
    this.totalRequiredSkillWeight,
    required this.weightedScorePercent,
    this.skillCoveragePercent,
    this.usesInterestsForFilteringOnly = true,
    this.usesMachineLearning = false,
    required this.summary,
    this.notes = const [],
  });

  factory ScoreBreakdownInfo.fromJson(Map<String, dynamic> json) {
    double? toDoubleOrNull(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString());
    }

    return ScoreBreakdownInfo(
      formula: json['formula']?.toString() ??
          'round((matched_skill_weight / total_required_skill_weight) * 100)',
      inDemandWeight: toDoubleOrNull(json['in_demand_weight']) ?? 1.5,
      standardWeight: toDoubleOrNull(json['standard_weight']) ?? 1.0,
      matchedSkillWeight: toDoubleOrNull(json['matched_skill_weight']),
      totalRequiredSkillWeight: toDoubleOrNull(json['total_required_skill_weight']),
      weightedScorePercent: json['weighted_score_percent'] is int
          ? json['weighted_score_percent'] as int
          : int.tryParse(json['weighted_score_percent']?.toString() ?? '') ?? 0,
      skillCoveragePercent: toDoubleOrNull(json['skill_coverage_percent']),
      usesInterestsForFilteringOnly: json['uses_interests_for_filtering_only'] != false,
      usesMachineLearning: json['uses_machine_learning'] == true,
      summary: json['summary']?.toString() ?? '',
      notes: (json['notes'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
    );
  }
}

class RecommendationExplanationInfo {
  final String headline;
  final String domainStatus;
  final String domainLabel;
  final String domainDetail;
  final String nextStep;
  final int matchedCount;
  final int missingCount;
  final int totalRequiredSkills;
  final String edgeCase;

  const RecommendationExplanationInfo({
    required this.headline,
    required this.domainStatus,
    required this.domainLabel,
    required this.domainDetail,
    required this.nextStep,
    required this.matchedCount,
    required this.missingCount,
    required this.totalRequiredSkills,
    required this.edgeCase,
  });

  factory RecommendationExplanationInfo.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v) => v is int ? v : int.tryParse(v?.toString() ?? '') ?? 0;

    return RecommendationExplanationInfo(
      headline: json['headline']?.toString() ?? '',
      domainStatus: json['domain_status']?.toString() ?? 'all_domains',
      domainLabel: json['domain_label']?.toString() ?? '',
      domainDetail: json['domain_detail']?.toString() ?? '',
      nextStep: json['next_step']?.toString() ?? '',
      matchedCount: parseInt(json['matched_count']),
      missingCount: parseInt(json['missing_count']),
      totalRequiredSkills: parseInt(json['total_required_skills']),
      edgeCase: json['edge_case']?.toString() ?? 'partial_match',
    );
  }
}

class JobRole {
  final int? roleId;
  final String onetCode;
  final String title;
  final String description;
  final String typicalEducation;
  final int readinessScore;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final List<String> essentialSkills;
  final List<String> inDemandSkills;
  final List<String> recommendedNextSkills;
  final String? domain;
  final String? explanation;
  final List<String> roadmap;
  final List<CourseItem> courses;
  final List<InternshipItem> internships;
  final List<String> interviewQuestions;
  final bool isFallbackMatch;

  // Backward-compatible Explainable Recommendations & Skill-Gap optional fields
  final int? totalRequiredSkills;
  final int? matchedSkillCount;
  final int? missingSkillCount;
  final double? skillCoveragePercent;
  final bool? coverageAvailable;
  final double? matchedSkillWeight;
  final double? totalRequiredSkillWeight;
  final List<SkillDetailItem> matchedSkillDetails;
  final List<SkillDetailItem> priorityMissingSkills;
  final bool? hasPriorityDifferentiation;
  final String? priorityExplanation;
  final DomainRelevanceInfo? domainRelevance;
  final ScoreBreakdownInfo? scoreBreakdown;
  final RecommendationExplanationInfo? recommendationExplanation;

  List<String> get technicalSkills => [...matchedSkills, ...missingSkills];

  JobRole({
    this.roleId,
    required this.onetCode,
    required this.title,
    required this.description,
    required this.typicalEducation,
    required this.readinessScore,
    required this.matchedSkills,
    required this.missingSkills,
    required this.essentialSkills,
    required this.inDemandSkills,
    this.recommendedNextSkills = const [],
    this.domain,
    this.explanation,
    required this.roadmap,
    required this.courses,
    required this.internships,
    required this.interviewQuestions,
    this.isFallbackMatch = false,
    this.totalRequiredSkills,
    this.matchedSkillCount,
    this.missingSkillCount,
    this.skillCoveragePercent,
    this.coverageAvailable,
    this.matchedSkillWeight,
    this.totalRequiredSkillWeight,
    this.matchedSkillDetails = const [],
    this.priorityMissingSkills = const [],
    this.hasPriorityDifferentiation,
    this.priorityExplanation,
    this.domainRelevance,
    this.scoreBreakdown,
    this.recommendationExplanation,
  });

  List<String> get uniqueMatchedSkills => deduplicateSkillsList(matchedSkills);
  List<String> get uniqueMissingSkills => deduplicateSkillsList(missingSkills);

  int get resolvedMatchedCount => matchedSkillCount ?? uniqueMatchedSkills.length;
  int get resolvedMissingCount => missingSkillCount ?? uniqueMissingSkills.length;
  int get resolvedTotalRequiredCount =>
      totalRequiredSkills ?? (resolvedMatchedCount + resolvedMissingCount);

  bool get resolvedCoverageAvailable =>
      coverageAvailable ?? (resolvedTotalRequiredCount > 0);

  double? get resolvedSkillCoveragePercent {
    if (!resolvedCoverageAvailable || resolvedTotalRequiredCount <= 0) {
      return null;
    }
    if (skillCoveragePercent != null) {
      return skillCoveragePercent;
    }
    final pct = (resolvedMatchedCount / resolvedTotalRequiredCount) * 100.0;
    return (pct * 10).round() / 10.0;
  }

  String get formattedSkillCoverage {
    final pct = resolvedSkillCoveragePercent;
    if (pct == null) return 'Unavailable';
    if (pct == pct.roundToDouble()) {
      return '${pct.round()}%';
    }
    return '${pct.toStringAsFixed(1)}%';
  }

  bool get resolvedHasPriorityDifferentiation {
    if (hasPriorityDifferentiation != null) return hasPriorityDifferentiation!;
    final inDemandSet = inDemandSkills.map(normalizeSkillForDisplayKey).toSet();
    final combined = [...uniqueMatchedSkills, ...uniqueMissingSkills];
    return inDemandSet.isNotEmpty &&
        combined.any((s) => inDemandSet.contains(normalizeSkillForDisplayKey(s)));
  }

  String get resolvedPriorityExplanation {
    if (priorityExplanation != null && priorityExplanation!.isNotEmpty) {
      return priorityExplanation!;
    }
    if (resolvedHasPriorityDifferentiation) {
      return 'Prioritized using in-demand skill flags and scoring weights: In-Demand skills (1.5x weight) appear first ahead of Standard technical skills (1.0x weight).';
    }
    return 'Relative learning priority is unavailable because all listed skills carry equal weight (1.0x) for this role. Missing skills are listed alphabetically.';
  }

  List<SkillDetailItem> get resolvedMatchedDetails {
    if (matchedSkillDetails.isNotEmpty) return matchedSkillDetails;
    final inDemandSet = inDemandSkills.map(normalizeSkillForDisplayKey).toSet();
    final hasDiff = resolvedHasPriorityDifferentiation;
    return uniqueMatchedSkills.map((s) {
      final isInDemand = inDemandSet.contains(normalizeSkillForDisplayKey(s));
      return SkillDetailItem(
        skill: s,
        status: 'matched',
        weight: isInDemand ? 1.5 : 1.0,
        isInDemand: isInDemand,
        importanceLabel: hasDiff
            ? (isInDemand ? 'In-Demand (1.5x)' : 'Standard (1.0x)')
            : 'Equal Weight (1.0x)',
      );
    }).toList();
  }

  List<SkillDetailItem> get resolvedPriorityMissingSkills {
    if (priorityMissingSkills.isNotEmpty) return priorityMissingSkills;
    final inDemandSet = inDemandSkills.map(normalizeSkillForDisplayKey).toSet();
    final hasDiff = resolvedHasPriorityDifferentiation;
    final items = uniqueMissingSkills.map((s) {
      final isInDemand = hasDiff && inDemandSet.contains(normalizeSkillForDisplayKey(s));
      return SkillDetailItem(
        skill: s,
        status: 'missing',
        priorityLabel: hasDiff
            ? (isInDemand ? 'High Priority' : 'Standard Priority')
            : 'Equal Weight',
        weight: isInDemand ? 1.5 : 1.0,
        isInDemand: isInDemand,
        reason: hasDiff
            ? (isInDemand
                ? 'In-demand skill requirement (1.5x score weight)'
                : 'Required technical skill (1.0x score weight)')
            : 'Equal weight technical requirement (no in-demand differentiation for this role)',
      );
    }).toList();

    items.sort((a, b) {
      final weightCmp = b.weight.compareTo(a.weight);
      if (weightCmp != 0) return weightCmp;
      return a.skill.toLowerCase().compareTo(b.skill.toLowerCase());
    });
    return items;
  }

  DomainRelevanceInfo resolveDomainRelevance(String studentDomain) {
    if (domainRelevance != null) return domainRelevance!;
    final cleanDomain = studentDomain.trim();
    if (isFallbackMatch) {
      return DomainRelevanceInfo(
        status: 'fallback',
        label: 'Broader catalog exploration result',
        detail: cleanDomain.isNotEmpty
            ? "Shown as a general occupational catalog suggestion because no roles matched '$cleanDomain' directly."
            : 'Shown from the general occupational catalog ranked by your skills.',
        isDirectDomainMatch: false,
        isFallbackMatch: true,
        selectedDomain: cleanDomain,
      );
    }
    if (cleanDomain.isNotEmpty && cleanDomain.toLowerCase() != 'all') {
      return DomainRelevanceInfo(
        status: 'direct_match',
        label: 'Matches your selected $cleanDomain domain filter',
        detail: 'Evaluated under your $cleanDomain career interest.',
        isDirectDomainMatch: true,
        isFallbackMatch: false,
        selectedDomain: cleanDomain,
      );
    }
    return const DomainRelevanceInfo(
      status: 'all_domains',
      label: 'General career catalog match',
      detail: 'Evaluated across the occupational career catalog.',
    );
  }

  RecommendationExplanationInfo resolveExplanation(UserProfile profile) {
    if (recommendationExplanation != null &&
        recommendationExplanation!.headline.isNotEmpty) {
      return recommendationExplanation!;
    }
    final dom = resolveDomainRelevance(profile.interestDomain);
    final matched = uniqueMatchedSkills;
    final missing = resolvedPriorityMissingSkills.map((e) => e.skill).toList();
    final total = resolvedTotalRequiredCount;

    String headline;
    String nextStep;
    String edgeCase;

    if (total == 0) {
      edgeCase = 'incomplete_role_requirements';
      headline =
          'The occupational profile for $title has incomplete technical skill requirements, so weighted overlap cannot be scored.';
      nextStep =
          'Review the typical education ($typicalEducation) and description before selecting this career.';
    } else if (profile.skills.isEmpty) {
      edgeCase = 'no_student_skills';
      headline =
          'You have not yet added skills that match $title. Explore the recommended learning roadmap to begin developing the required skills.';
      final topTwo = missing.take(2).join(' and ');
      nextStep = topTwo.isNotEmpty
          ? 'Start by developing $topTwo to build foundational alignment for this career.'
          : 'Explore the learning roadmap to get started.';
    } else if (matched.isEmpty) {
      edgeCase = 'no_matching_skills';
      headline =
          'None of your recorded skills currently align with the $total listed requirements for $title.';
      final topTwo = missing.take(2).join(' and ');
      nextStep = topTwo.isNotEmpty
          ? 'Start by developing $topTwo to begin building alignment for this career.'
          : 'Explore foundational courses to start preparing.';
    } else if (missing.isEmpty) {
      edgeCase = 'full_match';
      headline =
          'All $total listed technical requirements for $title align with your existing ${matched.take(3).join(', ')} skills.';
      nextStep =
          'All listed technical tools are covered. Focus on projects and interview practice.';
    } else {
      edgeCase = isFallbackMatch ? 'fallback_match' : 'partial_match';
      final preview = matched.take(3).join(', ');
      final extra = matched.length > 3 ? ' (+${matched.length - 3} more)' : '';
      headline =
          'Your existing $preview$extra skills align with ${matched.length} of $total technical requirements for $title.';
      final topTwo = missing.take(2).join(' and ');
      nextStep = 'Start by developing $topTwo to improve your preparation for this career.';
    }

    return RecommendationExplanationInfo(
      headline: headline,
      domainStatus: dom.status,
      domainLabel: dom.label,
      domainDetail: dom.detail,
      nextStep: nextStep,
      matchedCount: matched.length,
      missingCount: missing.length,
      totalRequiredSkills: total,
      edgeCase: edgeCase,
    );
  }

  ScoreBreakdownInfo resolveScoreBreakdown() {
    if (scoreBreakdown != null && scoreBreakdown!.summary.isNotEmpty) {
      return scoreBreakdown!;
    }
    final cov = resolvedSkillCoveragePercent;
    final hasWeights =
        matchedSkillWeight != null && totalRequiredSkillWeight != null && totalRequiredSkillWeight! > 0;
    final summary = hasWeights
        ? 'Matched weight ${_fmtWeight(matchedSkillWeight!)} / Total required weight ${_fmtWeight(totalRequiredSkillWeight!)} = $readinessScore% weighted skill match.'
        : 'Calculated deterministically from normalized skill alignment ($readinessScore%).';
    return ScoreBreakdownInfo(
      formula: 'round((matched_skill_weight / total_required_skill_weight) * 100)',
      matchedSkillWeight: matchedSkillWeight,
      totalRequiredSkillWeight: totalRequiredSkillWeight,
      weightedScorePercent: readinessScore,
      skillCoveragePercent: cov,
      summary: summary,
      notes: const [
        'Computed deterministically from normalized skill overlap between your confirmed skills and role technical requirements.',
        'In-demand required skills carry 1.5x weight; standard technical skills carry 1.0x weight.',
        'Selected career domain interests filter displayed roles and do not add bonus points to the numerical score.',
        'A higher match score reflects skill alignment only and does not guarantee employment or career success.',
      ],
    );
  }

  static String _fmtWeight(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  factory JobRole.fromJson(Map<String, dynamic> json) {
    int parsedScore = 0;
    if (json['readiness_score'] != null) {
      parsedScore = json['readiness_score'] is int
          ? json['readiness_score']
          : int.tryParse(json['readiness_score'].toString()) ?? 0;
    } else if (json['match_score'] != null) {
      parsedScore = json['match_score'] is int
          ? json['match_score']
          : int.tryParse(json['match_score'].toString()) ?? 0;
    }

    int? parsedRoleId;
    if (json['role_id'] != null) {
      parsedRoleId = json['role_id'] is int
          ? json['role_id']
          : int.tryParse(json['role_id'].toString());
    }

    int? parseOptionalInt(dynamic val) {
      if (val == null) return null;
      if (val is int) return val;
      return int.tryParse(val.toString());
    }

    double? parseOptionalDouble(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString());
    }

    return JobRole(
      roleId: parsedRoleId,
      onetCode: json['onet_code'] ?? 'N/A',
      title: json['title'] ?? 'Role Title',
      description: json['description'] ?? '',
      domain: json['domain'] ?? json['career_domain'] ?? '',
      typicalEducation: json['typical_education'] ?? json['education_requirements'] ?? "Bachelor's Degree",
      readinessScore: parsedScore,
      matchedSkills: (json['matched_skills'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      missingSkills: (json['missing_skills'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      essentialSkills: (json['essential_skills'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      inDemandSkills: (json['in_demand_skills'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      recommendedNextSkills: (json['recommended_next_skills'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      explanation: json['explanation'] as String?,
      roadmap: (json['roadmap'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      courses: (json['courses_and_certs'] as List<dynamic>?)?.map((e) => CourseItem.fromJson(e)).toList() ??
               (json['learning_resources'] as List<dynamic>?)?.map((e) => CourseItem.fromJson(e)).toList() ?? [],
      internships: (json['internships'] as List<dynamic>?)?.map((e) => InternshipItem.fromJson(e)).toList() ?? [],
      interviewQuestions: (json['interview_questions'] as List<dynamic>?)?.map((e) => e is Map ? (e['question_text'] ?? e.toString()).toString() : e.toString()).toList() ?? [],
      isFallbackMatch: json['is_fallback_match'] == true,
      totalRequiredSkills: parseOptionalInt(json['total_required_skills']),
      matchedSkillCount: parseOptionalInt(json['matched_skill_count']),
      missingSkillCount: parseOptionalInt(json['missing_skill_count']),
      skillCoveragePercent: parseOptionalDouble(json['skill_coverage_percent']),
      coverageAvailable: json['coverage_available'] is bool ? json['coverage_available'] as bool : null,
      matchedSkillWeight: parseOptionalDouble(json['matched_skill_weight']),
      totalRequiredSkillWeight: parseOptionalDouble(json['total_required_skill_weight']),
      matchedSkillDetails: (json['matched_skill_details'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(SkillDetailItem.fromJson)
              .toList() ??
          const [],
      priorityMissingSkills: (json['priority_missing_skills'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(SkillDetailItem.fromJson)
              .toList() ??
          const [],
      hasPriorityDifferentiation:
          json['has_priority_differentiation'] is bool ? json['has_priority_differentiation'] as bool : null,
      priorityExplanation: json['priority_explanation'] as String?,
      domainRelevance: json['domain_relevance'] is Map<String, dynamic>
          ? DomainRelevanceInfo.fromJson(json['domain_relevance'] as Map<String, dynamic>)
          : null,
      scoreBreakdown: json['score_breakdown'] is Map<String, dynamic>
          ? ScoreBreakdownInfo.fromJson(json['score_breakdown'] as Map<String, dynamic>)
          : null,
      recommendationExplanation: json['recommendation_explanation'] is Map<String, dynamic>
          ? RecommendationExplanationInfo.fromJson(
              json['recommendation_explanation'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class CourseItem {
  final String skill;
  final String courseTitle;
  final String platform;
  final String certification;
  final String searchUrl;
  final bool isSearchLink;

  CourseItem({
    required this.skill,
    required this.courseTitle,
    required this.platform,
    required this.certification,
    required this.searchUrl,
    this.isSearchLink = false,
  });

  factory CourseItem.fromJson(Map<String, dynamic> json) {
    return CourseItem(
      skill: json['skill'] ?? '',
      courseTitle: json['course_title'] ?? json['title'] ?? '',
      platform: json['platform'] ?? 'Coursera / edX',
      certification: json['certification'] ?? json['certification_name'] ?? '',
      searchUrl: json['search_url'] ?? json['external_url'] ?? '',
      isSearchLink: json['is_search_link'] == true,
    );
  }
}

class InternshipItem {
  final String role;
  final String type;
  final String applyUrl;
  final String? source;
  final String? eligibility;
  final bool isSearchLink;

  InternshipItem({
    required this.role,
    required this.type,
    required this.applyUrl,
    this.source,
    this.eligibility,
    this.isSearchLink = false,
  });

  factory InternshipItem.fromJson(Map<String, dynamic> json) {
    return InternshipItem(
      role: json['role'] ?? json['role_title'] ?? '',
      type: json['type'] ?? json['description'] ?? '',
      applyUrl: json['apply_url'] ?? json['application_url'] ?? '',
      source: json['source_platform'] ?? json['source'],
      eligibility: json['eligibility'],
      isSearchLink: json['is_search_link'] == true || json['is_curated_search'] == true,
    );
  }
}

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<dynamic>? suggestedRoles;
  final List<String>? quickReplies;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.suggestedRoles,
    this.quickReplies,
  });
}
