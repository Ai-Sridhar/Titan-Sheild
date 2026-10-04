import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import 'login_screen.dart';
import 'profile_setup_screen.dart';
import '../navigation/main_navigation.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _isChecking = false;
  bool _isResending = false;
  String? _statusMessage;

  Future<void> _checkVerificationStatus() async {
    setState(() {
      _isChecking = true;
      _statusMessage = null;
    });

    try {
      await AuthService.reloadUser();
      final user = AuthService.currentUser;

      if (!mounted) return;

      if (user != null && user.emailVerified) {
        final profileDone = await UserService.isProfileCompleted(user.uid);
        if (!mounted) return;

        if (!profileDone) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainNavigation()),
          );
        }
      } else {
        setState(() {
          _isChecking = false;
          _statusMessage = "Email is not verified yet. Please click the link sent to your inbox.";
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isChecking = false;
        _statusMessage = "Error checking verification status. Please try again.";
      });
    }
  }

  Future<void> _resendEmail() async {
    setState(() {
      _isResending = true;
      _statusMessage = null;
    });

    try {
      await AuthService.resendVerificationEmail();
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _statusMessage = "Verification link resent successfully! Check your inbox.";
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _statusMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Future<void> _handleLogout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = AuthService.currentUser?.email ?? "your email address";

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Email Verification"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.textSecondary),
            onPressed: _handleLogout,
            tooltip: "Logout",
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.12),
                    border: Border.all(color: AppColors.primary, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.mark_email_unread_outlined, size: 64, color: AppColors.primary),
                ),
                const SizedBox(height: 28),

                const Text(
                  "Verify Your Email",
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),

                Text(
                  "We have dispatched a verification link to:\n$userEmail",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),

                if (_statusMessage != null) ...[
                  CyberCard(
                    borderColor: _statusMessage!.contains("successfully") ? AppColors.safeGreen : AppColors.warningAmber,
                    backgroundColor: (_statusMessage!.contains("successfully") ? AppColors.safeGreen : AppColors.warningAmber).withValues(alpha: 0.1),
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      _statusMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _statusMessage!.contains("successfully") ? AppColors.safeGreen : AppColors.warningAmber,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                NeonButton(
                  text: "I'VE VERIFIED MY EMAIL",
                  icon: Icons.verified_user,
                  isLoading: _isChecking,
                  onPressed: _checkVerificationStatus,
                ),
                const SizedBox(height: 14),

                NeonButton(
                  text: "Resend Verification Email",
                  icon: Icons.refresh,
                  isOutlined: true,
                  isLoading: _isResending,
                  onPressed: _resendEmail,
                ),
                const SizedBox(height: 24),

                TextButton(
                  onPressed: _handleLogout,
                  child: const Text(
                    "Sign in with a different account",
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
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
