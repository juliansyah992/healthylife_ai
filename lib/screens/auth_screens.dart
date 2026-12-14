import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/health_state.dart';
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
    if (_name.text.isEmpty || _email.text.isEmpty || _password.text.isEmpty) {
      showMessage(context, 'Harap isi semua kolom.');
      return;
    }
    if (_password.text != _confirm.text) {
      showMessage(context, 'Password tidak cocok.');
      return;
    }
    AuthService.registerUser(_email.text, _password.text, _name.text).then((_) {
      if (!mounted) return;
      HealthScope.of(context).updateProfile(name: _name.text, email: _email.text);
      Navigator.pushReplacement(
        context,
        SmoothPageRoute(builder: (_) => const ProfileSetupScreen()),
      );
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
    if (_email.text.isEmpty || _password.text.isEmpty) {
      showMessage(context, 'Masukkan email dan password.');
      return;
    }
    AuthService.loginUser(_email.text, _password.text).then((ok) {
      if (!mounted) return;
      if (ok) {
        AuthService.getUserProfile().then((profile) {
          if (!mounted) return;
          if (profile != null) {
            HealthScope.of(context).updateProfile(
              name: profile['name'] as String? ?? 'User',
              email: profile['email'] as String? ?? _email.text,
            );
          } else {
            HealthScope.of(context).updateProfile(email: _email.text);
          }
          Navigator.pushAndRemoveUntil(
            context,
            SmoothPageRoute(builder: (_) => const MainShell()),
            (_) => false,
          );
        });
      } else {
        showMessage(context, 'Email atau password salah.');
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

  void _handleSocialSignIn(Future<bool> Function() signInFunc) async {
    setState(() => _isLoading = true);
    try {
      final success = await signInFunc();
      if (!mounted) return;
      
      if (success) {
        final profile = await AuthService.getUserProfile();
        if (!mounted) return;
        
        if (profile != null) {
          HealthScope.of(context).updateProfile(
            name: profile['name'] as String? ?? 'User',
            email: profile['email'] as String? ?? '',
          );
        }
        
        Navigator.pushAndRemoveUntil(
          context,
          SmoothPageRoute(builder: (_) => const MainShell()),
          (_) => false,
        );
      } else {
        showMessage(context, 'Gagal login. Silakan coba lagi.');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Error: $e');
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
          label: 'Continue with Google',
          onTap: _isLoading ? null : () => _handleSocialSignIn(AuthService.signInWithGoogle),
          color: Colors.red.shade700,
          isLoading: _isLoading,
        ),
        const SizedBox(height: 10),
        _SocialButton(
          icon: Icons.facebook_rounded,
          label: 'Continue with Facebook',
          onTap: _isLoading ? null : () => _handleSocialSignIn(AuthService.signInWithFacebook),
          color: Colors.blue.shade800,
          isLoading: _isLoading,
        ),
        const SizedBox(height: 10),
        _SocialButton(
          icon: Icons.apple_rounded,
          label: 'Continue with Apple',
          onTap: _isLoading ? null : () => _handleSocialSignIn(AuthService.signInWithApple),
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
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final bool isLoading;

  const _SocialButton({
    required this.icon,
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
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(14),
            color: AppColors.surface,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(icon, color: color, size: 24),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
