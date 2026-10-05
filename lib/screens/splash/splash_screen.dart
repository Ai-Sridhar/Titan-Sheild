import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/colors.dart';
import '../../core/utils/startup_timer.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../auth/login_screen.dart';
import '../auth/email_verification_screen.dart';
import '../auth/profile_setup_screen.dart';
import '../navigation/main_navigation.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StartupTimer.markFirstFrame();
      _checkAuthStateAndNavigate();
    });
  }

  void _checkAuthStateAndNavigate() async {
    // Stage 2: Fast authentication state verification without artificial delay (Part 1)
    if (!mounted) return;

    final user = AuthService.currentUser;

    if (user == null) {
      StartupTimer.markAuthRestore();
      StartupTimer.markFirstUsableScreen("LoginScreen");
      // Not logged in -> Login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    StartupTimer.markAuthRestore();

    // Fast non-blocking reload check with strict timeout to prevent startup stalls
    try {
      await user.reload().timeout(const Duration(milliseconds: 1200));
    } catch (_) {}

    if (!user.emailVerified) {
      if (!mounted) return;
      StartupTimer.markFirstUsableScreen("EmailVerificationScreen");
      // Logged in but email unverified -> Email Verification Screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const EmailVerificationScreen()),
      );
      return;
    }

    // Email is verified, check profile completion with timeout
    bool profileDone = true;
    try {
      profileDone = await UserService.isProfileCompleted(user.uid)
          .timeout(const Duration(milliseconds: 1500), onTimeout: () => true);
    } catch (_) {
      profileDone = true;
    }

    if (!mounted) return;

    if (!profileDone) {
      StartupTimer.markFirstUsableScreen("ProfileSetupScreen");
      // First-time user setup needed
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
      );
    } else {
      StartupTimer.markFirstUsableScreen("MainNavigation (Home)");
      // Fully registered and verified user -> Home
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Shield Logo with Glow
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.primary, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 28,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.security,
                    size: 72,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 28),

                // App Title
                const Text(
                  AppConstants.appName,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),

                // Tagline
                const Text(
                  AppConstants.appTagline,
                  style: TextStyle(
                    color: AppColors.primaryNeon,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 48),

                // Loading Spinner
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  "Initializing TitanShield Cyber Defense Engine...",
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}