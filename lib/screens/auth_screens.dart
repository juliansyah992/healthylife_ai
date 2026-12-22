import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/health_state.dart';
import '../utils/validators.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../widgets/common_widgets.dart';
import 'main_shell.dart';
import 'onboarding_screens.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WellnessBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      MotionReveal(
                        initialScale: 0.85,
                        offsetY: 10,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.primaryDark, AppColors.primary],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: AppTheme.glassShadow,
                          ),
                          child: const Icon(
                            Icons.spa_rounded,
                            size: 50,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      MotionReveal(
                        delayMs: 80,
                        child: Column(
                          children: [
                            Text(
                              'WELCOME TO',
                              style: AppTextStyles.overline,
                            ),
                            const SizedBox(height: 8),
                            Text('VYRA', style: AppTextStyles.display),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      MotionReveal(
                        delayMs: 140,
                        child: Text(
                          'Bangun keseimbangan nutrisi, hidrasi, olahraga, dan istirahat harian dalam satu ruang tenang yang personal.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMuted,
                        ),
                      ),
                      const SizedBox(height: 60),
                      MotionReveal(
                        delayMs: 200,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppButton(
                              label: 'Mulai Sekarang',
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  SmoothPageRoute(
                                    builder: (_) => const RegisterScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  SmoothPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                side: const BorderSide(color: AppColors.primary, width: 1.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'Sudah punya akun? Sign In',
                                style: TextStyle(
                                  color: AppColors.primaryText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidePass = true;
  bool _hideConfirm = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final nameError = InputValidators.validateName(_name.text);
    if (nameError != null) {
      showMessage(context, nameError);
      return;
    }
    final emailError = InputValidators.validateEmail(_email.text);
    if (emailError != null) {
      showMessage(context, emailError);
      return;
    }
    final passwordError = InputValidators.validatePassword(_password.text);
    if (passwordError != null) {
      showMessage(context, passwordError);
      return;
    }
    if (_password.text != _confirm.text) {
      showMessage(context, 'Password tidak cocok.');
      return;
    }
    AuthService.registerUser(_email.text, _password.text, _name.text).then((result) {
      if (!mounted) return;
      if (result.success) {
        HealthScope.of(context).updateProfile(
          name: _name.text.trim(),
          email: _email.text.trim(),
        );
        Navigator.pushReplacement(
          context,
          SmoothPageRoute(builder: (_) => const ProfileSetupScreen()),
        );
      } else {
        showMessage(context, result.message);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Sign Up',
      subtitle: 'Bergabung dengan VYRA untuk hidup lebih sehat.',
      children: [
        TextField(
          controller: _name,
          decoration: const InputDecoration(
            labelText: 'Nama lengkap',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: _hidePass,
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              icon: Icon(_hidePass ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _hidePass = !_hidePass),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _confirm,
          obscureText: _hideConfirm,
          decoration: InputDecoration(
            labelText: 'Konfirmasi Password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              icon: Icon(_hideConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
            ),
          ),
        ),
        const SizedBox(height: 24),
        AppButton(label: 'Sign Up', onPressed: _submit),
        const SizedBox(height: 24),
        const _SocialAuthSection(),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                SmoothPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text(
              'Sudah punya akun? Sign In',
              style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final emailError = InputValidators.validateEmail(_email.text);
    if (emailError != null) {
      showMessage(context, emailError);
      return;
    }
    if (_password.text.isEmpty) {
      showMessage(context, 'Password tidak boleh kosong.');
      return;
    }
    AuthService.loginUser(_email.text, _password.text).then((result) async {
      if (!mounted) return;
      if (result.success) {
        await HealthScope.of(context).syncFromFirestore(
          fallbackEmail: _email.text.trim(),
        );
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          SmoothPageRoute(builder: (_) => const MainShell()),
          (_) => false,
        );
      } else {
        showMessage(context, result.message);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Sign In',
      subtitle: 'Masuk ke akun VYRA Anda.',
      children: [
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: _hide,
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => showMessage(context, 'Fitur lupa password segera hadir.'),
            child: Text('Lupa password?', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 8),
        AppButton(label: 'Sign In', onPressed: _submit),
        const SizedBox(height: 24),
        const _SocialAuthSection(),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                SmoothPageRoute(builder: (_) => const RegisterScreen()),
              );
            },
            child: Text(
              'Belum punya akun? Sign Up',
              style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _SocialAuthSection extends StatefulWidget {
  const _SocialAuthSection();

  @override
  State<_SocialAuthSection> createState() => _SocialAuthSectionState();
}

class _SocialAuthSectionState extends State<_SocialAuthSection> {
  bool _isLoading = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      final result = await AuthService.signInWithGoogle();
      if (!mounted) return;

      if (!result.success) {
        showMessage(context, result.message);
        return;
      }

      await HealthScope.of(context).syncFromFirestore(
        fallbackEmail: result.email,
      );
      if (!mounted) return;

      final verified = await _showGoogleVerificationDialog(
        email: result.email ?? 'Akun Google',
        name: result.name ?? 'Pengguna VYRA',
        initialVerified: result.emailVerified,
      );
      if (!mounted || !verified) return;

      Navigator.pushAndRemoveUntil(
        context,
        SmoothPageRoute(
          builder: (_) =>
              result.isNewUser ? const ProfileSetupScreen() : const MainShell(),
        ),
        (_) => false,
      );
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Error tidak terduga: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<bool> _showGoogleVerificationDialog({
    required String email,
    required String name,
    required bool initialVerified,
  }) async {
    bool isVerified = initialVerified;
    bool isChecking = false;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Icon(
                    isVerified
                        ? Icons.verified_user_rounded
                        : Icons.mark_email_unread_rounded,
                    color: isVerified ? AppColors.primary : Colors.orange,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isVerified
                          ? 'Akun Google Terverifikasi'
                          : 'Verifikasi Akun Google',
                      style: AppTextStyles.title,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.title.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(email, style: AppTextStyles.caption),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isVerified
                          ? AppColors.primarySoft
                          : Colors.orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isVerified
                          ? 'Verifikasi masuk berhasil. Akun Google Anda siap digunakan di VYRA.'
                          : 'Email verifikasi telah dikirim ke $email. Buka Gmail Anda, klik tautan verifikasi, lalu tekan "Cek Status".',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                if (!isVerified) ...[
                  TextButton(
                    onPressed: isChecking
                        ? null
                        : () async {
                            setDialogState(() => isChecking = true);
                            final sent =
                                await AuthService.resendEmailVerification();
                            if (!ctx.mounted) return;
                            setDialogState(() => isChecking = false);
                            showMessage(
                              context,
                              sent
                                  ? 'Email verifikasi dikirim ulang ke $email.'
                                  : 'Gagal mengirim ulang verifikasi.',
                            );
                          },
                    child: const Text('Kirim Ulang'),
                  ),
                  ElevatedButton(
                    onPressed: isChecking
                        ? null
                        : () async {
                            setDialogState(() => isChecking = true);
                            final ok =
                                await AuthService.reloadAndCheckEmailVerified();
                            if (!ctx.mounted) return;
                            setDialogState(() {
                              isChecking = false;
                              isVerified = ok;
                            });
                            if (!ok) {
                              showMessage(
                                context,
                                'Email belum terverifikasi. Cek inbox/spam Gmail Anda.',
                              );
                            }
                          },
                    child: Text(isChecking ? 'Memeriksa...' : 'Cek Status'),
                  ),
                ] else ...[
                  ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const Text('Lanjutkan'),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
    return confirmed ?? false;
  }

  void _handleSocialSignInWithResult(
    Future<({bool success, String message})> Function() signInFunc,
  ) async {
    setState(() => _isLoading = true);
    try {
      final result = await signInFunc();
      if (!mounted) return;

      if (result.success) {
        await HealthScope.of(context).syncFromFirestore();
        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          SmoothPageRoute(builder: (_) => const MainShell()),
          (_) => false,
        );
      } else {
        showMessage(context, result.message);
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Error tidak terduga: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('Or continue with', style: AppTextStyles.caption.copyWith(fontSize: 12)),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 20),
        _SocialButton(
          icon: Icons.g_mobiledata_rounded,
          iconSize: 32,
          label: 'Continue with Google',
          onTap: _isLoading ? null : _handleGoogleSignIn,
          color: Colors.red.shade700,
          isLoading: _isLoading,
        ),
        const SizedBox(height: 10),
        _SocialButton(
          icon: Icons.facebook_rounded,
          label: 'Continue with Facebook',
          onTap: _isLoading ? null : () => _handleSocialSignInWithResult(AuthService.signInWithFacebook),
          color: Colors.blue.shade800,
          isLoading: _isLoading,
        ),
        const SizedBox(height: 10),
        _SocialButton(
          icon: Icons.apple_rounded,
          label: 'Continue with Apple',
          onTap: _isLoading ? null : () => _handleSocialSignInWithResult(AuthService.signInWithApple),
          color: AppColors.textPrimary,
          isLoading: _isLoading,
        ),
        const SizedBox(height: 10),
        _SocialButton(
          icon: Icons.phone_android_rounded,
          label: 'Continue with Phone',
          onTap: _isLoading ? null : () => showMessage(context, 'Fitur OTP segera hadir'),
          color: AppColors.primary,
          isLoading: _isLoading,
        ),
      ],
    );
  }
}


class _SocialButton extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final bool isLoading;

  const _SocialButton({
    required this.icon,
    this.iconSize = 22,
    required this.label,
    this.onTap,
    required this.color,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Opacity(
        opacity: isLoading ? 0.6 : 1.0,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(14),
            color: AppColors.surface,
          ),
          child: Center(
            child: SizedBox(
              width: 214,
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: Center(
                      child: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(icon, color: color, size: iconSize),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
