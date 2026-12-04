import 'package:flutter/material.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/hero_visual_painter.dart';
import '../widgets/navbar_drawer.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await context.read<AuthProvider>().login(
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
          );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (r) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Unable to sign in right now. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openForgotPasswordModal() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      builder: (ctx) => _ForgotPasswordDialog(
        initialEmail: _emailCtrl.text.trim(),
        apiService: context.read<AuthProvider>().apiService,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/login', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/login'),
      body: HeroVisualBackground(
        intensity: 0.9,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassPanel(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    borderRadius: 24,
                    glowColor: AppColors.electric500,
                    borderColor: Colors.white.withValues(alpha: 0.12),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    AppColors.electric600
                                        .withValues(alpha: 0.22),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: const ResumindLogoIcon(
                                size: 56,
                                borderRadius: 17,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 4.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.space950,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                              child: const Text(
                                'CANDIDATE ACCESS',
                                style: TextStyle(
                                  color: AppColors.electric400,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Center(
                            child: Text(
                              'Welcome Back',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Center(
                            child: Text(
                              'Sign in to access your resumes, cover letters, live jobs, and ATS reports.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.slate400,
                                fontSize: 13.2,
                                height: 1.45,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (_errorMessage != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.rose500.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color:
                                      AppColors.rose500.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 1),
                                    child: Icon(
                                      LucideIcons.alertCircle,
                                      size: 17,
                                      color: AppColors.rose400,
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: const TextStyle(
                                        color: AppColors.rose400,
                                        fontSize: 12.6,
                                        height: 1.4,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],
                          const Text(
                            'Email Address',
                            style: TextStyle(
                              color: AppColors.slate200,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              hintText: 'you@example.com',
                              prefixIcon: Icon(
                                LucideIcons.mail,
                                size: 18,
                                color: AppColors.electric400,
                              ),
                            ),
                            validator: (val) {
                              final v = (val ?? '').trim();
                              if (v.isEmpty) {
                                return 'Please enter your email address';
                              }
                              if (!v.contains('@') || !v.contains('.')) {
                                return 'Please enter a valid email address';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Text(
                                'Password',
                                style: TextStyle(
                                  color: AppColors.slate200,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: _openForgotPasswordModal,
                                child: const Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    color: AppColors.electric400,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _handleLogin(),
                            decoration: InputDecoration(
                              hintText: 'Enter your password',
                              prefixIcon: const Icon(
                                LucideIcons.lock,
                                size: 18,
                                color: AppColors.electric400,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? LucideIcons.eyeOff
                                      : LucideIcons.eye,
                                  size: 18,
                                  color: AppColors.slate400,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Please enter your password';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                          Btn3D(
                            fullWidth: true,
                            isLoading: _submitting,
                            onPressed: _handleLogin,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(LucideIcons.logIn, size: 16),
                                SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Sign In to Candidate Hub',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  "Don't have an account? ",
                                  style: TextStyle(
                                    color: AppColors.slate400,
                                    fontSize: 13,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => Navigator.of(context)
                                      .pushReplacementNamed('/register'),
                                  child: const Text(
                                    'Create Free Account',
                                    style: TextStyle(
                                      color: AppColors.electric400,
                                      fontSize: 13,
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
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      const _AuthTrustNote(
                        icon: LucideIcons.shieldCheck,
                        text: 'Encrypted Session',
                      ),
                      const _AuthTrustNote(
                        icon: LucideIcons.sparkles,
                        text: 'Weekly AI Suite Included',
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pushNamed('/privacy'),
                        child: const Text(
                          'Privacy Policy',
                          style: TextStyle(
                            color: AppColors.electric400,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pushNamed('/terms'),
                        child: const Text(
                          'Terms',
                          style: TextStyle(
                            color: AppColors.electric400,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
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

class _ForgotPasswordDialog extends StatefulWidget {
  final String initialEmail;
  final ApiService apiService;

  const _ForgotPasswordDialog({
    required this.initialEmail,
    required this.apiService,
  });

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _emailCtrl;
  final _tokenCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _stepReset = false;
  bool _loading = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _tokenCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendRequest() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _statusMessage = 'Please enter a valid email address.';
        _isError = true;
      });
      return;
    }
    setState(() {
      _loading = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final msg = await widget.apiService.forgotPassword(email);
      if (!mounted) return;
      setState(() {
        _statusMessage = msg;
        _isError = false;
        _stepReset = true;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = e.message;
        _isError = true;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitReset() async {
    final token = _tokenCtrl.text.trim();
    final pass = _newPassCtrl.text;
    if (token.isEmpty) {
      setState(() {
        _statusMessage = 'Please enter the reset token from your email.';
        _isError = true;
      });
      return;
    }
    if (pass.length < 6) {
      setState(() {
        _statusMessage = 'New password must be at least 6 characters.';
        _isError = true;
      });
      return;
    }
    setState(() {
      _loading = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final msg = await widget.apiService.resetPassword(
        token: token,
        password: pass,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = e.message;
        _isError = true;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: GlassPanel(
          padding: const EdgeInsets.all(20),
          borderRadius: 22,
          borderColor: AppColors.electric500.withValues(alpha: 0.35),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.keyRound,
                      size: 18,
                      color: AppColors.electric400,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _stepReset ? 'Reset Password' : 'Forgot Password',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        LucideIcons.x,
                        size: 18,
                        color: AppColors.slate400,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _stepReset
                      ? 'Enter the reset token from your email and choose a new password.'
                      : 'Enter your registered email to receive a password reset token.',
                  style: const TextStyle(
                    color: AppColors.slate400,
                    fontSize: 12.6,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                if (_statusMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: (_isError
                              ? AppColors.rose500
                              : AppColors.emerald500)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (_isError
                                ? AppColors.rose400
                                : AppColors.emerald400)
                            .withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: TextStyle(
                        color:
                            _isError ? AppColors.rose400 : AppColors.emerald400,
                        fontSize: 12.2,
                      ),
                    ),
                  ),
                ],
                if (!_stepReset) ...[
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Account Email',
                      hintText: 'you@example.com',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Btn3D(
                    fullWidth: true,
                    isLoading: _loading,
                    onPressed: _sendRequest,
                    child: const Text('Send Reset Instructions'),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _stepReset = true),
                      child: const Text(
                        'Already have a reset token?',
                        style: TextStyle(
                          color: AppColors.electric400,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: _tokenCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Reset Token',
                      hintText: 'Paste token from email',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _newPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                      hintText: 'Minimum 6 characters',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryGlassBtn(
                          label: 'Back',
                          height: 46,
                          fullWidth: true,
                          onPressed: () => setState(() => _stepReset = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Btn3D(
                          height: 46,
                          fullWidth: true,
                          isLoading: _loading,
                          onPressed: _submitReset,
                          child: const Text('Update Password'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthTrustNote extends StatelessWidget {
  final IconData icon;
  final String text;

  const _AuthTrustNote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.slate400),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: AppColors.slate400,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
