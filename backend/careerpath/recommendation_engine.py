"""
CareerPath Recommendation & Skill Gap Analysis Engine (Stage 5)
Provides deterministic, explainable career role matching, skill gap classification,
RIASEC and domain filtering, and year-aware learning roadmaps based on O*NET datasets.
"""

import re
from typing import List, Dict, Any, Tuple, Optional

# Standard skill alias normalization dictionary
SKILL_ALIASES: Dict[str, str] = {
    "python3": "python",
    "py": "python",
    "js": "javascript",
    "ts": "typescript",
    "node": "node.js",
    "nodejs": "node.js",
    "reactjs": "react",
    "react.js": "react",
    "nextjs": "next.js",
    "postgres": "postgresql",
    "pgsql": "postgresql",
    "cplusplus": "c++",
    "cpp": "c++",
    "c#": "c sharp",
    "csharp": "c sharp",
    "k8s": "kubernetes",
    "golang": "go",
    "autocad": "autocad",
    "auto cad": "autocad",
    "solidworks": "solidworks",
    "solid works": "solidworks",
    "aws": "amazon web services",
    "gcp": "google cloud platform",
    "azure": "microsoft azure",
    "html5": "html",
    "css3": "css",
    "xhtml": "html",
    "sklearn": "scikit-learn",
    "scikit learn": "scikit-learn",
    "dotnet": ".net",
    ".net core": ".net",
    ".net framework": ".net",
    "dot net": ".net",
    "tsql": "transact-sql",
    "t-sql": "transact-sql",
    "plsql": "oracle pl/sql",
    "pl/sql": "oracle pl/sql",
    "powerbi": "power bi",
    "power-bi": "power bi",
    "terraform": "ibm terraform",
    "ansible": "ansible software",
    "splunk": "splunk enterprise",
    "nessus": "tenable nessus",
    "ml": "machine learning",
}

COMPOUND_SKILL_SPLITS: Dict[str, List[str]] = {
    "html/css": ["HTML", "CSS"],
    "html / css": ["HTML", "CSS"],
    "html & css": ["HTML", "CSS"],
    "html and css": ["HTML", "CSS"],
    "c/c++": ["C", "C++"],
    "c / c++": ["C", "C++"],
}

RIASEC_CATEGORIES = {
    "realistic",
    "investigative",
    "artistic",
    "social",
    "enterprising",
    "conventional",
}

# Curated domain track -> verified O*NET SOC codes.
# Prevents broad substring matching across unrelated occupations and guarantees
# relevant roles for every track in OnboardingWizardScreen.
_SOFTWARE_SOC_CODES = {
    "15-1252.00", "15-1251.00", "15-1254.00", "15-1253.00",
    "15-1255.00", "15-1255.01", "15-1299.01", "15-1299.07",
    "15-1299.08", "15-1211.00", "15-1221.00", "15-1243.00",
    "15-1299.09", "11-3021.00",
}
_DATA_SOC_CODES = {
    "15-2051.00", "15-2051.01", "15-2051.02", "15-1243.01",
    "15-1242.00", "15-1243.00", "15-1221.00", "15-1211.00",
    "15-1211.01", "15-2031.00", "15-2041.00", "15-2041.01",
    "15-2099.01",
}
_CLOUD_DEVOPS_SOC_CODES = {
    "15-1299.08", "15-1244.00", "15-1241.00", "15-1299.05",
    "15-1252.00", "15-1254.00", "15-1242.00", "15-1243.00",
    "15-1299.01", "15-1231.00", "15-1299.09",
}
_CYBERSECURITY_SOC_CODES = {
    "15-1212.00", "15-1299.04", "15-1299.05", "15-1299.06",
    "15-1241.00", "15-1244.00", "15-1231.00", "15-1299.08",
    "11-3021.00",
}
_MECHANICAL_SOC_CODES = {
    "17-2141.00", "17-2141.01", "17-2141.02", "17-2199.05",
    "17-2199.08", "17-2011.00", "17-2112.03", "17-2121.00",
    "17-2131.00", "17-3013.00", "17-3027.00", "17-3024.00",
    "17-3024.01",
}
_CIVIL_SOC_CODES = {
    "17-2051.00", "17-2051.01", "17-2051.02", "17-2081.00",
    "17-2151.00", "17-3011.00", "17-3022.00", "17-2111.02",
}
_ELECTRONICS_SOC_CODES = {
    "17-2071.00", "17-2072.00", "17-2061.00", "17-2072.01",
    "17-2199.05", "17-2199.06", "17-2199.07", "17-2199.08",
    "17-2199.10", "17-2199.11", "15-1241.01",
}

DOMAIN_ROLE_MAP: Dict[str, set] = {
    "software": _SOFTWARE_SOC_CODES,
    "software engineering": _SOFTWARE_SOC_CODES,
    "computer science": _SOFTWARE_SOC_CODES,
    "cs": _SOFTWARE_SOC_CODES,
    "web development": _SOFTWARE_SOC_CODES,
    "data": _DATA_SOC_CODES,
    "data science": _DATA_SOC_CODES,
    "ai": _DATA_SOC_CODES,
    "ai & ml": _DATA_SOC_CODES,
    "machine learning": _DATA_SOC_CODES,
    "analytics": _DATA_SOC_CODES,
    "cloud & devops": _CLOUD_DEVOPS_SOC_CODES,
    "cloud": _CLOUD_DEVOPS_SOC_CODES,
    "devops": _CLOUD_DEVOPS_SOC_CODES,
    "cloud engineering": _CLOUD_DEVOPS_SOC_CODES,
    "cybersecurity": _CYBERSECURITY_SOC_CODES,
    "cyber security": _CYBERSECURITY_SOC_CODES,
    "security": _CYBERSECURITY_SOC_CODES,
    "information security": _CYBERSECURITY_SOC_CODES,
    "infosec": _CYBERSECURITY_SOC_CODES,
    "mechanical": _MECHANICAL_SOC_CODES,
    "mechanical engineering": _MECHANICAL_SOC_CODES,
    "civil": _CIVIL_SOC_CODES,
    "civil engineering": _CIVIL_SOC_CODES,
    "electronics": _ELECTRONICS_SOC_CODES,
    "electrical": _ELECTRONICS_SOC_CODES,
    "ece": _ELECTRONICS_SOC_CODES,
    "eee": _ELECTRONICS_SOC_CODES,
    "hardware": _ELECTRONICS_SOC_CODES,
}

def expand_student_skills(student_skills: List[str]) -> List[str]:
    """Expands known compound skill tokens (e.g., HTML/CSS) into individual skills."""
    expanded: List[str] = []
    for skill in student_skills or []:
        if not skill:
            continue
        cleaned = re.sub(r"\s+", " ", skill.strip())
        parts = COMPOUND_SKILL_SPLITS.get(cleaned.lower())
        if parts:
            expanded.extend(parts)
        else:
            expanded.append(cleaned)
    return expanded

def normalize_skill(name: str) -> str:
    """Normalizes skill string for consistent matching and deduplication."""
    if not name:
        return ""
    clean = name.strip().lower()
    clean = re.sub(r"\s+", " ", clean)
    return SKILL_ALIASES.get(clean, clean)

def is_skill_match(student_skill: str, role_skill: str) -> bool:
    """
    Checks if a student's confirmed skill matches a required role skill.
    Supports exact match, canonical aliases, compound splits ('HTML/CSS'),
    and word-boundary inclusion without single-letter or Java/JavaScript false positives.
    """
    r_norm = normalize_skill(role_skill)
    if not r_norm or not student_skill:
        return False

    for token in expand_student_skills([student_skill]):
        s_norm = normalize_skill(token)
        if not s_norm:
            continue

        if s_norm == r_norm:
            return True

        # Avoid false positives for very short skill strings (e.g., 'c', 'r')
        if len(s_norm) <= 1:
            continue

        # Standalone boundary match (e.g. 'sql' in 'structured query language sql',
        # '.net' in 'microsoft .net framework', 'c++' in 'visual c++'),
        # while preventing 'java' matching 'javascript'
        pattern = r"(?<![a-z0-9])" + re.escape(s_norm) + r"(?![a-z0-9])"
        if re.search(pattern, r_norm):
            return True

    return False

def build_roadmap(title: str, missing_skills: List[str], year: int) -> List[str]:
    """Builds year-aware structured learning roadmap combining skill-gap personalization and academic-year milestones."""
    if missing_skills:
        skill_focus = ", ".join(missing_skills[:3])
        gap_clause = f"prioritizing missing role skills: {skill_focus}"
    else:
        skill_focus = f"advanced {title} architecture & production systems"
        gap_clause = f"building deeper mastery in {skill_focus}"

    if year <= 1:
        return [
            "[Foundation Template] Year 1 Fundamentals: Build core algorithmic problem-solving and programming basics.",
            f"[Skill-Personalized] Intro to Tooling: Get hands-on with {skill_focus}.",
            "[Career Readiness Template] Join engineering clubs, participate in beginner hackathons, and set up a clean GitHub profile.",
        ]
    elif year == 2:
        return [
            f"[Skill-Personalized] Year 2 Core Tooling: Build 2-3 applied portfolio projects {gap_clause}.",
            "[Foundation Template] Data Structures & Object-Oriented Design: Solve weekly coding challenges and push to GitHub.",
            "[Career Readiness Template] Complete guided certifications and prepare your resume for junior-year internships.",
        ]
    elif year == 3:
        return [
            f"[Skill-Personalized] Year 3 Skill Gap Closure: Target practical projects and credentials {gap_clause}.",
            f"[Career Readiness Template] Capstone Execution: Develop an end-to-end applied project tailored to {title}.",
            "[Career Readiness Template] Apply for summer internships once your Career Profile Match crosses 50%.",
        ]
    else:
        return [
            f"[Skill-Personalized] Final Year Placement Prep: Master technical interview rounds focusing on {skill_focus}.",
            "[Foundation Template] System Design & Past Candidate Questions: Practice problem solving and mock peer interviews.",
            "[Career Readiness Template] Resume ATS Optimization: Align your bullet points with top in-demand role keywords.",
        ]

def prioritize_skills_to_learn(missing_skills: List[str], in_demand_skills: List[str]) -> List[str]:
    """Prioritizes missing skills: in-demand role skills first, followed by general technical skills."""
    in_demand_set = {normalize_skill(s) for s in in_demand_skills if s}
    high_priority = []
    normal_priority = []

    for s in missing_skills:
        if normalize_skill(s) in in_demand_set:
            high_priority.append(s)
        else:
            normal_priority.append(s)

    return high_priority + normal_priority

def _format_skill_list_phrase(
    skills: List[str],
    limit: int = 3,
    include_remaining: bool = True,
) -> str:
    """Formats up to `limit` skills into a natural comma/and phrase with optional remainder note."""
    if not skills:
        return ""
    shown = [s.strip() for s in skills[:limit] if s and s.strip()]
    if not shown:
        return ""
    if len(shown) == 1:
        base = shown[0]
    elif len(shown) == 2:
        base = f"{shown[0]} and {shown[1]}"
    else:
        base = f"{', '.join(shown[:-1])}, and {shown[-1]}"
    remaining = len(skills) - len(shown)
    if include_remaining and remaining > 0:
        return f"{base} (+{remaining} more)"
    return base


class RecommendationEngine:
    @staticmethod
    def _build_domain_relevance(
        role: Dict[str, Any],
        interest_domain: Optional[str],
        is_fallback_match: bool,
    ) -> Dict[str, Any]:
        """Builds structured domain-fit metadata without conflating domain filtering with score weight."""
        clean_domain = (interest_domain or "").strip()
        lower_domain = clean_domain.lower()

        if is_fallback_match:
            return {
                "status": "fallback",
                "label": "Broader catalog exploration result",
                "detail": (
                    f"Shown as a general occupational catalog suggestion ranked by your skills because "
                    f"no roles matched your '{clean_domain}' filter directly."
                    if clean_domain
                    else "Shown from the general occupational career catalog ranked by your skills."
                ),
                "is_direct_domain_match": False,
                "is_fallback_match": True,
                "selected_domain": clean_domain or None,
            }

        if not clean_domain or lower_domain == "all":
            return {
                "status": "all_domains",
                "label": "General career catalog match",
                "detail": "Evaluated across all career domains in the occupational catalog.",
                "is_direct_domain_match": False,
                "is_fallback_match": False,
                "selected_domain": clean_domain or None,
            }

        if RecommendationEngine._matches_domain(role, lower_domain):
            return {
                "status": "direct_match",
                "label": f"Matches your selected {clean_domain} career domain",
                "detail": f"This occupation belongs to the {clean_domain} domain filter.",
                "is_direct_domain_match": True,
                "is_fallback_match": False,
                "selected_domain": clean_domain,
            }

        return {
            "status": "broader_exploration",
            "label": "Alternative career exploration suggestion",
            "detail": (
                f"This occupation is outside your '{clean_domain}' domain filter and is presented "
                f"for broader career exploration."
            ),
            "is_direct_domain_match": False,
            "is_fallback_match": False,
            "selected_domain": clean_domain,
        }

    @staticmethod
    def match_role(
        role: Dict[str, Any],
        student_skills: List[str],
        academic_year: int = 1,
        role_index: Optional[int] = None,
        interest_domain: Optional[str] = None,
        is_fallback_match: bool = False,
    ) -> Dict[str, Any]:
        """
        Evaluates a single career role against a student's profile.
        Guarantees deterministic, bounded (0-100), and explainable match results.
        """
        req_skills = role.get("technical_skills", []) or []
        in_demand_skills = role.get("in_demand_skills", []) or []
        essential_skills = role.get("essential_skills", []) or []
        
        # Expand compound tokens (e.g. HTML/CSS) and deduplicate student skills via normalization
        unique_student_skills: List[str] = []
        seen_student_norms = set()
        for s in expand_student_skills(student_skills):
            if not s:
                continue
            norm = normalize_skill(s)
            if norm and norm not in seen_student_norms:
                seen_student_norms.add(norm)
                unique_student_skills.append(s.strip())

        matched_skills: List[str] = []
        missing_skills: List[str] = []

        total_weight = 0.0
        matched_weight = 0.0

        in_demand_norms = {normalize_skill(s) for s in in_demand_skills if s}

        # Canonical deduplicated skill tracking for Skill Coverage & Explanation consistency
        unique_matched_skills: List[str] = []
        unique_missing_skills: List[str] = []
        matched_skill_details: List[Dict[str, Any]] = []
        raw_missing_details: List[Dict[str, Any]] = []
        seen_req_norms = set()

        for r_skill in req_skills:
            if not r_skill:
                continue
            r_norm = normalize_skill(r_skill)
            # In-demand skills carry higher weighting (1.5x)
            weight = 1.5 if r_norm in in_demand_norms else 1.0
            total_weight += weight

            # Check if student possesses this skill
            is_matched = any(is_skill_match(st_skill, r_skill) for st_skill in unique_student_skills)
            if is_matched:
                matched_skills.append(r_skill)
                matched_weight += weight
            else:
                missing_skills.append(r_skill)

            if r_norm and r_norm not in seen_req_norms:
                seen_req_norms.add(r_norm)
                is_in_demand = r_norm in in_demand_norms
                if is_matched:
                    unique_matched_skills.append(r_skill)
                    matched_skill_details.append({
                        "skill": r_skill,
                        "status": "matched",
                        "weight": weight,
                        "is_in_demand": is_in_demand,
                    })
                else:
                    unique_missing_skills.append(r_skill)
                    raw_missing_details.append({
                        "skill": r_skill,
                        "status": "missing",
                        "weight": weight,
                        "is_in_demand": is_in_demand,
                    })

        # Calculate bounded weighted recommendation score
        if total_weight > 0.0:
            raw_score = (matched_weight / total_weight) * 100.0
            readiness_score = int(round(min(100.0, max(0.0, raw_score))))
        else:
            readiness_score = 0

        # Canonical unweighted skill coverage across unique required skills
        total_required_count = len(unique_matched_skills) + len(unique_missing_skills)
        matched_skill_count = len(unique_matched_skills)
        missing_skill_count = len(unique_missing_skills)
        coverage_available = total_required_count > 0
        skill_coverage_percent: Optional[float] = (
            round((matched_skill_count / total_required_count) * 100.0, 1)
            if coverage_available
            else None
        )

        # Evidence-based learning priority (only differentiate when O*NET in_demand_skills exist for this role)
        has_priority_differentiation = any(
            (normalize_skill(s) in in_demand_norms)
            for s in (unique_matched_skills + unique_missing_skills)
        )
        if has_priority_differentiation:
            sorted_missing_details = sorted(
                raw_missing_details,
                key=lambda item: (-float(item["weight"]), item["skill"].lower()),
            )
            priority_missing_skills = [
                {
                    "skill": item["skill"],
                    "status": "missing",
                    "priority_label": "High Priority" if item["is_in_demand"] else "Standard Priority",
                    "priority_rank": idx + 1,
                    "weight": item["weight"],
                    "is_in_demand": item["is_in_demand"],
                    "reason": (
                        "In-demand skill requirement (1.5x score weight)"
                        if item["is_in_demand"]
                        else "Required technical skill (1.0x score weight)"
                    ),
                }
                for idx, item in enumerate(sorted_missing_details)
            ]
            priority_explanation = (
                "Prioritized using in-demand skill flags and scoring weights: In-Demand skills (1.5x weight) "
                "are labeled High Priority ahead of Standard technical skills (1.0x weight), with alphabetical tie-breaking. "
                "This reflects relative importance rather than a mandatory learning prerequisite sequence."
            )
        else:
            sorted_missing_details = sorted(
                raw_missing_details,
                key=lambda item: item["skill"].lower(),
            )
            priority_missing_skills = [
                {
                    "skill": item["skill"],
                    "status": "missing",
                    "priority_label": "Equal Weight",
                    "priority_rank": idx + 1,
                    "weight": 1.0,
                    "is_in_demand": False,
                    "reason": "Equal weight technical requirement (no in-demand differentiation for this role)",
                }
                for idx, item in enumerate(sorted_missing_details)
            ]
            priority_explanation = (
                "Relative learning priority is unavailable for this role because its occupational record does not "
                "distinguish in-demand weights (all required technical skills carry equal 1.0x weight). "
                "Missing skills are shown in neutral alphabetical order."
            )

        for item in matched_skill_details:
            if has_priority_differentiation:
                item["importance_label"] = (
                    "In-Demand (1.5x)" if item["is_in_demand"] else "Standard (1.0x)"
                )
            else:
                item["importance_label"] = "Equal Weight (1.0x)"

        # Prioritize learning order (existing field preserved identically)
        recommended_next = prioritize_skills_to_learn(missing_skills, in_demand_skills)

        # Generate clear, explainable match explanation
        title = role.get("title", "Role")
        typical_education = role.get("typical_education", "Bachelor's Degree")
        domain_relevance = RecommendationEngine._build_domain_relevance(
            role=role,
            interest_domain=interest_domain,
            is_fallback_match=is_fallback_match,
        )

        if readiness_score == 0:
            if not unique_student_skills:
                explanation = f"Career Profile Match: 0%. No student skills recorded yet. Complete foundational courses to start preparing for {title}."
            else:
                explanation = f"Career Profile Match: 0%. None of your {len(unique_student_skills)} current skills directly overlap with {title}. Consider starting with foundational skills."
        elif readiness_score >= 70:
            explanation = f"Career Profile Match: {readiness_score}%. Strong alignment! You match {len(matched_skills)} of {len(req_skills)} required technical skills."
        elif readiness_score >= 40:
            top_gap = recommended_next[0] if recommended_next else "core tools"
            explanation = f"Career Profile Match: {readiness_score}%. Moderate match with {len(matched_skills)} skills matched. Bridging '{top_gap}' will significantly boost your readiness."
        else:
            top_gap = recommended_next[0] if recommended_next else "fundamental skills"
            explanation = f"Career Profile Match: {readiness_score}%. Early-stage match ({len(matched_skills)} of {len(req_skills)} skills). Focus on building '{top_gap}' first."

        if is_fallback_match and interest_domain:
            explanation = f"[General Catalog Fallback for '{interest_domain}'] " + explanation

        # Rich deterministic explanation breakdown & next-step guidance
        prioritized_missing_names = [p["skill"] for p in priority_missing_skills]
        top_missing_phrase = _format_skill_list_phrase(
            prioritized_missing_names, limit=2, include_remaining=False
        )
        domain_clause = ""
        if domain_relevance["status"] == "direct_match":
            domain_clause = f" This role belongs to your selected {domain_relevance['selected_domain']} career domain."
        elif domain_relevance["status"] == "fallback":
            domain_clause = (
                f" Because no roles matched '{domain_relevance['selected_domain']}' directly, "
                "this is shown as a broader catalog suggestion."
            )
        elif domain_relevance["status"] == "broader_exploration":
            domain_clause = (
                f" This role sits outside your '{domain_relevance['selected_domain']}' filter for broader exploration."
            )

        if not coverage_available:
            edge_case = "incomplete_role_requirements"
            headline = (
                f"The occupational profile for {title} currently has incomplete technical skill requirements, "
                "so weighted skill overlap cannot be calculated."
            )
            next_step = (
                f"Review the typical education ({typical_education}) and role description before choosing this path."
            )
        elif not unique_student_skills:
            edge_case = "no_student_skills"
            headline = (
                f"You have not yet added skills that match {title}. Explore the recommended learning roadmap "
                f"to begin developing the required skills.{domain_clause}"
            )
            next_step = (
                f"Start by developing {top_missing_phrase} to build foundational preparation for this career."
                if top_missing_phrase
                else "Explore the recommended learning roadmap to start building core role skills."
            )
        elif matched_skill_count == 0:
            edge_case = "no_matching_skills"
            headline = (
                f"None of your {len(unique_student_skills)} recorded skills currently align with the "
                f"{total_required_count} technical requirements listed for {title}.{domain_clause}"
            )
            next_step = (
                f"Start by developing {top_missing_phrase} to begin building alignment for this career."
                if top_missing_phrase
                else "Review the career roadmap to explore introductory skills."
            )
        elif missing_skill_count == 0:
            edge_case = "full_match"
            matched_phrase = _format_skill_list_phrase(unique_matched_skills, limit=3)
            headline = (
                f"All {total_required_count} listed technical requirements for {title} align with your "
                f"existing {matched_phrase} skills.{domain_clause}"
            )
            next_step = (
                "All listed technical skill requirements for this role align with your profile. "
                "Focus on applied projects and interview preparation."
            )
        else:
            edge_case = "fallback_match" if is_fallback_match else "partial_match"
            matched_phrase = _format_skill_list_phrase(unique_matched_skills, limit=3)
            headline = (
                f"Your existing {matched_phrase} skills align with {matched_skill_count} of "
                f"{total_required_count} technical requirements for {title}.{domain_clause}"
            )
            in_demand_top = [p for p in priority_missing_skills[:2] if p["is_in_demand"]]
            if has_priority_differentiation and in_demand_top:
                focus_names = _format_skill_list_phrase(
                    [p["skill"] for p in in_demand_top],
                    limit=2,
                    include_remaining=False,
                )
                noun = "requirement" if len(in_demand_top) == 1 else "requirements"
                next_step = (
                    f"Start by developing {focus_names} (high-priority in-demand {noun}) "
                    "to improve your preparation for this career."
                )
            else:
                next_step = (
                    f"Develop {top_missing_phrase} next to broaden your skill coverage for this career."
                    if top_missing_phrase
                    else "Continue building applied projects in your matched skills."
                )

        recommendation_explanation = {
            "headline": headline,
            "domain_status": domain_relevance["status"],
            "domain_label": domain_relevance["label"],
            "domain_detail": domain_relevance["detail"],
            "next_step": next_step,
            "matched_count": matched_skill_count,
            "missing_count": missing_skill_count,
            "total_required_skills": total_required_count,
            "edge_case": edge_case,
        }

        matched_w_round = round(matched_weight, 2)
        total_w_round = round(total_weight, 2)
        score_summary = (
            f"Matched weight {matched_w_round:g} / Total required weight {total_w_round:g} "
            f"= {readiness_score}% weighted skill match."
            if total_w_round > 0
            else "No required technical skill weights are available for this role (score defaults to 0%)."
        )
        score_breakdown = {
            "formula": "round((matched_skill_weight / total_required_skill_weight) * 100)",
            "in_demand_weight": 1.5,
            "standard_weight": 1.0,
            "matched_skill_weight": matched_w_round,
            "total_required_skill_weight": total_w_round,
            "weighted_score_percent": readiness_score,
            "skill_coverage_percent": skill_coverage_percent,
            "uses_interests_for_filtering_only": True,
            "uses_machine_learning": False,
            "summary": score_summary,
            "notes": [
                "Computed deterministically from normalized skill overlap (exact match, canonical aliases, compound splits like HTML/CSS, and word-boundary matches).",
                "In-demand required skills carry 1.5x weight; standard technical skills carry 1.0x weight.",
                "Selected career domain interests filter which occupations are displayed (or trigger general catalog fallback) and do not add bonus score points.",
                "Skill coverage measures unweighted matched required skills divided by unique required skills, so it can differ from the weighted match score.",
                "A higher score reflects technical skill alignment only and does not guarantee employment or career success.",
            ],
        }

        role_id = role.get("role_id") or (role_index if role_index is not None else 1)
        onet_code = role.get("onet_code", "N/A")

        # Dynamic roadmap based on missing skills and academic year
        roadmap = build_roadmap(title, recommended_next, academic_year)

        # Curated external course search links (explicitly marked as search queries)
        courses_and_certs = [
            {
                "skill": skill,
                "course_title": f"Explore {skill} Courses for {title}",
                "platform": "Coursera Search",
                "certification": f"Recommended focus: {skill}",
                "search_url": f"https://www.coursera.org/search?query={skill.replace(' ', '%20')}",
                "is_search_link": True,
            }
            for skill in recommended_next[:6]
        ]

        # External internship search query link (not a scraped live vacancy)
        internships = [
            {
                "role": f"{title} Intern",
                "type": "External Internship Search",
                "apply_url": f"https://www.linkedin.com/jobs/search/?keywords={title.replace(' ', '%20')}%20Intern",
                "source": "LinkedIn Job Search",
                "eligibility": f"Engineering Students (Year {academic_year}+)",
                "is_search_link": True,
                "is_live_verified_listing": False,
            }
        ]

        # Interview preparation questions
        top_in_demand = in_demand_skills[:3] or req_skills[:3]
        interview_questions = [
            f"How have you applied {skill} in a practical project or coursework problem?"
            for skill in top_in_demand
        ] + [
            "Explain how you prioritize system requirements when collaborating with team members.",
            "Walk us through an engineering trade-off you had to make in your recent academic project."
        ]

        return {
            "role_id": role_id,
            "onet_code": onet_code,
            "title": title,
            "description": role.get("description", ""),
            "domain": role.get("primary_interest", ""),
            "typical_education": typical_education,
            "readiness_score": readiness_score,
            "match_score": readiness_score,
            "matched_skills": matched_skills,
            "missing_skills": missing_skills,
            "essential_skills": essential_skills,
            "in_demand_skills": in_demand_skills,
            "foundational_skills": essential_skills,
            "recommended_next_skills": recommended_next[:5],
            "explanation": explanation,
            "roadmap": roadmap,
            "roadmap_is_template_guided": True,
            "is_fallback_match": is_fallback_match,
            "courses_and_certs": courses_and_certs,
            "internships": internships,
            "interview_questions": interview_questions,
            # Additive backward-compatible Explainable Recommendations & Enhanced Skill-Gap fields
            "total_required_skills": total_required_count,
            "matched_skill_count": matched_skill_count,
            "missing_skill_count": missing_skill_count,
            "skill_coverage_percent": skill_coverage_percent,
            "coverage_available": coverage_available,
            "matched_skill_weight": matched_w_round,
            "total_required_skill_weight": total_w_round,
            "matched_skill_details": matched_skill_details,
            "priority_missing_skills": priority_missing_skills,
            "has_priority_differentiation": has_priority_differentiation,
            "priority_explanation": priority_explanation,
            "domain_relevance": domain_relevance,
            "score_breakdown": score_breakdown,
            "recommendation_explanation": recommendation_explanation,
        }

    @staticmethod
    def _matches_domain(role: Dict[str, Any], interest_clean: str) -> bool:
        """Filters roles using curated track SOC codes, RIASEC category, or scoped title/interest match."""
        if not interest_clean or interest_clean == "all":
            return True

        onet_code = (role.get("onet_code") or "").strip()
        role_interest = (role.get("primary_interest") or "").strip().lower()
        role_title = (role.get("title") or "").strip().lower()

        if interest_clean in DOMAIN_ROLE_MAP:
            return onet_code in DOMAIN_ROLE_MAP[interest_clean]

        if interest_clean in RIASEC_CATEGORIES:
            return role_interest == interest_clean

        pattern = r"(?<![a-z0-9])" + re.escape(interest_clean) + r"(?![a-z0-9])"
        return bool(
            interest_clean in role_interest
            or re.search(pattern, role_title)
        )

    @classmethod
    def rank_roles(
        cls,
        roles: List[Dict[str, Any]],
        student_skills: List[str],
        interest_domain: Optional[str] = None,
        search_query: Optional[str] = None,
        academic_year: int = 1,
        limit: int = 30,
        offset: int = 0
    ) -> Tuple[List[Dict[str, Any]], int]:
        """
        Filters and deterministically ranks career roles based on student profile.
        Returns (ranked_roles_slice, total_matching_count).
        """
        search_clean = (search_query or "").strip().lower()
        interest_clean = (interest_domain or "").strip().lower()

        def _evaluate(apply_domain_filter: bool, mark_fallback: bool = False) -> List[Dict[str, Any]]:
            matches: List[Dict[str, Any]] = []
            for idx, role in enumerate(roles):
                role_title = role.get("title", "")
                role_desc = role.get("description", "")
                role_tech = role.get("technical_skills", [])

                if apply_domain_filter and not cls._matches_domain(role, interest_clean):
                    continue

                if search_clean:
                    search_match = (
                        search_clean in role_title.lower()
                        or search_clean in role_desc.lower()
                        or any(search_clean in s.lower() for s in role_tech)
                    )
                    if not search_match:
                        continue

                match_data = cls.match_role(
                    role=role,
                    student_skills=student_skills,
                    academic_year=academic_year,
                    role_index=idx + 1,
                    interest_domain=interest_domain,
                    is_fallback_match=mark_fallback,
                )
                matches.append(match_data)
            return matches

        evaluated = _evaluate(apply_domain_filter=True, mark_fallback=False)

        # Explicit labeled fallback only if a domain filter matched 0 roles and no search filter was given
        if not evaluated and interest_clean and interest_clean != "all" and not search_clean:
            evaluated = _evaluate(apply_domain_filter=False, mark_fallback=True)

        # Deterministic ranking:
        # 1. Primary: readiness_score (descending)
        # 2. Secondary: number of matched skills (descending)
        # 3. Tertiary: role title (alphabetical ascending)
        evaluated.sort(
            key=lambda r: (-r["readiness_score"], -len(r["matched_skills"]), r["title"])
        )

        total_count = len(evaluated)
        paged = evaluated[offset:offset + limit]
        return paged, total_count
