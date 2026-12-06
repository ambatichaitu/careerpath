import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../screens/dashboard_screen.dart';
import '../screens/email_verification_screen.dart';
import '../screens/login_screen.dart';
import '../screens/onboarding_wizard_screen.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'auth_config.dart';

/// Central Authentication Gate for CareerPath (Stage 3).
/// Listens to Firebase Auth state stream and routes accordingly:
/// - State A: Initializing -> Spinner
/// - State B: Unauthenticated -> LoginScreen
/// - State C: Authenticated but email not yet verified -> EmailVerificationScreen
/// - State D: Authenticated & verified:
///     - No profile / incomplete profile -> OnboardingWizardScreen
///     - Completed profile in Supabase -> DashboardScreen
///     - Backend unavailable -> Retry Screen with retry / sign-out
class AuthGate extends StatefulWidget {
  final AuthService? authService;

  const AuthGate({super.key, this.authService});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthService _authService;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      builder: (context, snapshot) {
        // State A: Authentication initializing
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppTheme.primaryIndigo),
            ),
          );
        }

        final user = snapshot.data;

        // State B: No authenticated user
        if (user == null) {
          return const LoginScreen();
        }

        final activeUser = _authService.currentUser ?? user;

        // State C: Authenticated but email not yet verified.
        // Strictly mandatory: unverified accounts are blocked at EmailVerificationScreen
        // and cannot access onboarding, dashboard, or career recommendations.
        // Google Sign-In users are automatically verified by Google's OAuth identity.
        if (!activeUser.emailVerified && AuthConfig.isEmailVerificationRequired) {
          return EmailVerificationScreen(
            onVerified: () => setState(() {}),
          );
        }

        // State D: Authenticated & verified student session loader
        return _StudentSessionLoader(
          key: ValueKey(activeUser.uid),
          user: activeUser,
          authService: _authService,
        );
      },
    );
  }
}

class _SessionPayload {
  final UserProfile profile;
  final List<JobRole> roles;
  final JobRole? selectedCareer;
  final bool needsOnboarding;

  _SessionPayload({
    required this.profile,
    required this.roles,
    this.selectedCareer,
    required this.needsOnboarding,
  });
}

class _StudentSessionLoader extends StatefulWidget {
  final User user;
  final AuthService authService;

  const _StudentSessionLoader({
    super.key,
    required this.user,
    required this.authService,
  });

  @override
  State<_StudentSessionLoader> createState() => _StudentSessionLoaderState();
}

class _StudentSessionLoaderState extends State<_StudentSessionLoader> {
  late Future<_SessionPayload> _future;
  Timer? _coldStartTimer;
  int _secondsElapsed = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _startTimer();
    setState(() {
      _future = _fetchSession();
    });
  }

  void _startTimer() {
    _coldStartTimer?.cancel();
    _secondsElapsed = 0;
    _coldStartTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (mounted) {
        setState(() {
          _secondsElapsed = t.tick;
        });
      }
    });
  }

  @override
  void dispose() {
    _coldStartTimer?.cancel();
    super.dispose();
  }

  Future<_SessionPayload> _fetchSession() async {
    final user = widget.user;
    try {
      final profile = await ApiService.getProfile();
      if (profile == null || !profile.onboardingCompleted) {
        final fallback = profile ??
            UserProfile(
              email: user.email ?? '',
              name: user.displayName?.isNotEmpty == true
                  ? user.displayName!
                  : 'Student',
              academicYear: 1,
              interestDomain: 'Software',
              skills: const [],
              onboardingCompleted: false,
            );
        return _SessionPayload(
          profile: fallback,
          roles: const [],
          needsOnboarding: true,
        );
      }

      final roles = await ApiService.recommendRoles(profile);
      return _SessionPayload(
        profile: profile,
        roles: roles,
        selectedCareer: ApiService.cachedSelectedCareer,
        needsOnboarding: false,
      );
    } catch (e) {
      // Re-throw so FutureBuilder catches backend error and shows Retry Screen
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_SessionPayload>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          final isColdStart = _secondsElapsed >= 4;
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: AppTheme.primaryIndigo),
                    const SizedBox(height: 24),
                    Text(
                      isColdStart
                          ? 'Connecting to CareerPath Cloud Server...'
                          : 'Loading CareerPath profile...',
                      textAlign: TextAlign.center,
                      style: AppTheme.fontHeading(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isColdStart
                          ? 'The cloud service is waking up from idle mode (${_secondsElapsed}s). This takes around 20-30 seconds on initial connection.'
                          : 'Preparing your personalized dashboard...',
                      textAlign: TextAlign.center,
                      style: AppTheme.fontBody(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        _coldStartTimer?.cancel();

        if (snapshot.hasError) {
          final err = snapshot.error;
          String title = 'Cloud Server Connection Notice';
          String message =
              'Unable to reach the CareerPath cloud server. If the service was idle, it may still be waking up. Please tap Retry Connection.';
          if (err is UnauthorizedException) {
            title = 'Session Expired';
            message =
                'Your authentication session has expired or is invalid. Please sign out and sign in again.';
          } else if (err is ForbiddenException) {
            title = 'Verification Required';
            message =
                'Access requires email verification. Please verify your email before accessing the dashboard.';
          } else if (err is ApiException && err.statusCode == 503) {
            title = 'Database Service Unavailable';
            message =
                'The API server is online, but the Supabase database is currently unreachable (HTTP 503). Details: ${err.message}';
          } else if (err is ApiException && err.statusCode != null) {
            title = 'Backend Request Error (HTTP ${err.statusCode})';
            message = err.message;
          }

          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off_rounded,
                        size: 56, color: AppTheme.accentRose),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: AppTheme.fontHeading(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: AppTheme.fontBody(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry Connection'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => widget.authService.signOut(),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final payload = snapshot.data!;
        if (payload.needsOnboarding) {
          return OnboardingWizardScreen(currentUser: payload.profile);
        } else {
          return DashboardScreen(
            userProfile: payload.profile,
            roles: payload.roles,
            selectedCareer: payload.selectedCareer,
          );
        }
      },
    );
  }
}
