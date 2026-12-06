import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_config.dart';
import '../theme/app_theme.dart';

/// Displays consolidated CareerPath overview and required third-party
/// occupational dataset attribution, license, adaptation disclosure, and notices.
Future<void> showAboutCareerPathDialog(BuildContext context) {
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
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.explore_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'About CareerPath & Data Sources',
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
                'CareerPath v${AppConfig.appVersion} • Personalized Career Guidance and Skill-Gap Analysis',
                style: AppTheme.fontBody(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryIndigo,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Occupational Dataset Attribution',
                style: AppTheme.fontHeading(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'CareerPath incorporates occupational and skill information from the O*NET® 28.0 Database by the U.S. Department of Labor, Employment and Training Administration (USDOL/ETA).',
                style: AppTheme.fontBody(
                  fontSize: 12.5,
                  color: AppTheme.textPrimary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Processing & Adaptation Disclosure: CareerPath processes, structures, and normalizes occupation titles, technical skill lists, in-demand flags, typical education requirements, and RIASEC interest classifications derived from the original dataset.',
                style: AppTheme.fontBody(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'License: Creative Commons Attribution 4.0 International (CC BY 4.0)',
                      style: AppTheme.fontBody(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _AttributionLink(
                      label: 'Original Dataset: onetcenter.org/database.html',
                      url: 'https://www.onetcenter.org/database.html',
                    ),
                    _AttributionLink(
                      label: 'O*NET Database License: onetcenter.org/license_db.html',
                      url: 'https://www.onetcenter.org/license_db.html',
                    ),
                    _AttributionLink(
                      label: 'CC BY 4.0 License: creativecommons.org/licenses/by/4.0',
                      url: 'https://creativecommons.org/licenses/by/4.0/',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Trademark & Non-Endorsement Notice: O*NET® is a trademark of the U.S. Department of Labor, Employment and Training Administration (USDOL/ETA). Use of O*NET® data does not imply endorsement, sponsorship, or certification by USDOL/ETA or the National Center for O*NET Development.',
                style: AppTheme.fontBody(
                  fontSize: 11.5,
                  color: AppTheme.textMuted,
                  height: 1.4,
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
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}

class _AttributionLink extends StatelessWidget {
  final String label;
  final String url;

  const _AttributionLink({required this.label, required this.url});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            const Icon(Icons.open_in_new_rounded, size: 13, color: AppTheme.primaryIndigo),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: AppTheme.fontBody(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryIndigo,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
