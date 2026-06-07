import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_providers.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final AnimationController _animationController;
  bool _isSignUp = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    final controller = ref.read(authControllerProvider.notifier);
    if (_isSignUp) {
      await controller.signUp(
        _emailController.text,
        _passwordController.text,
        fullName: _nameController.text,
        phone: _phoneController.text.replaceAll(RegExp(r'\D'), ''),
      );
    } else {
      await controller.signIn(_emailController.text, _passwordController.text);
    }

    if (!mounted) return;
    final state = ref.read(authControllerProvider);
    state.whenOrNull(
      error: (error, _) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF111827),
          content: Text(error.toString()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return Scaffold(
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              _PremiumBackground(progress: _animationController.value),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final media = MediaQuery.sizeOf(context);
                    final isWide =
                        constraints.maxWidth >= 900 && media.width >= 900;
                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide
                            ? 56
                            : media.width < 380
                            ? 16
                            : 22,
                        vertical: isWide
                            ? 42
                            : media.height < 720
                            ? 18
                            : 28,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight - (isWide ? 84 : 56),
                        ),
                        child: isWide
                            ? Row(
                                children: [
                                  const Expanded(
                                    flex: 11,
                                    child: _BrandingPanel(),
                                  ),
                                  const SizedBox(width: 56),
                                  Expanded(
                                    flex: 9,
                                    child: Align(
                                      alignment: Alignment.center,
                                      child: _AuthGlassCard(
                                        isSignUp: _isSignUp,
                                        isLoading: isLoading,
                                        formKey: _formKey,
                                        nameController: _nameController,
                                        phoneController: _phoneController,
                                        emailController: _emailController,
                                        passwordController: _passwordController,
                                        onSubmit: _submit,
                                        onToggle: () => setState(
                                          () => _isSignUp = !_isSignUp,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const _BrandingPanel(compact: true),
                                  const SizedBox(height: 28),
                                  _AuthGlassCard(
                                    isSignUp: _isSignUp,
                                    isLoading: isLoading,
                                    formKey: _formKey,
                                    nameController: _nameController,
                                    phoneController: _phoneController,
                                    emailController: _emailController,
                                    passwordController: _passwordController,
                                    onSubmit: _submit,
                                    onToggle: () =>
                                        setState(() => _isSignUp = !_isSignUp),
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PremiumBackground extends StatelessWidget {
  const _PremiumBackground({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BackgroundPainter(progress),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF070A1A),
              Color(0xFF17113B),
              Color(0xFF10234D),
              Color(0xFF061927),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  _BackgroundPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;

    const gap = 42.0;
    final offset = progress * gap;
    for (double x = -gap + offset; x < size.width; x += gap) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.18, size.height),
        gridPaint,
      );
    }
    for (double y = offset; y < size.height; y += gap) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y - size.width * 0.18),
        gridPaint,
      );
    }

    final glowPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x884F46E5), Color(0x6638BDF8), Color(0x0006B6D4)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 54);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          -size.width * 0.08,
          size.height * 0.12,
          size.width * 0.52,
          18,
        ),
        const Radius.circular(16),
      ),
      glowPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.56,
          size.height * 0.72,
          size.width * 0.48,
          16,
        ),
        const Radius.circular(16),
      ),
      glowPaint,
    );

    final particlePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 36; i++) {
      final phase = (progress + i * 0.073) % 1;
      final x = (math.sin(i * 13.91) * 0.5 + 0.5) * size.width;
      final y =
          ((math.cos(i * 9.17) * 0.5 + 0.5) * size.height + phase * 36) %
          size.height;
      final alpha = 0.10 + 0.12 * math.sin((phase * math.pi * 2) + i).abs();
      particlePaint.color = (i.isEven ? const Color(0xFF67E8F9) : Colors.white)
          .withValues(alpha: alpha);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 2.4, height: 2.4),
          const Radius.circular(1),
        ),
        particlePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BackgroundPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _BrandingPanel extends StatelessWidget {
  const _BrandingPanel({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        const _GlowingLogo(),
        SizedBox(height: compact ? 22 : 34),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Colors.white, Color(0xFFB9E6FF), Color(0xFF9EA8FF)],
          ).createShader(bounds),
          child: Text(
            'ID OCR Scanner',
            textAlign: compact ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 38 : 64,
              fontWeight: FontWeight.w900,
              height: 0.95,
              letterSpacing: 0,
            ),
          ),
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            'Sign in to scan Aadhaar and PAN cards securely.',
            textAlign: compact ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: compact ? 17 : 21,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (!compact) ...[
          const SizedBox(height: 34),
          const Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _TrustPill(icon: Icons.lock_outline, label: 'Supabase Auth'),
              _TrustPill(
                icon: Icons.document_scanner_outlined,
                label: 'ML OCR',
              ),
              _TrustPill(icon: Icons.shield_outlined, label: 'Secure Records'),
            ],
          ),
        ],
      ],
    );
  }
}

class _GlowingLogo extends StatelessWidget {
  const _GlowingLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8B5CF6), Color(0xFF2563EB), Color(0xFF06B6D4)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0xAA2563EB), blurRadius: 36, spreadRadius: 4),
          BoxShadow(color: Color(0x6606B6D4), blurRadius: 64, spreadRadius: 8),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 58,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.42)),
            ),
          ),
          const Icon(
            Icons.document_scanner_outlined,
            color: Colors.white,
            size: 42,
          ),
        ],
      ),
    );
  }
}

class _TrustPill extends StatelessWidget {
  const _TrustPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: const Color(0xFF67E8F9), size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthGlassCard extends StatelessWidget {
  const _AuthGlassCard({
    required this.isSignUp,
    required this.isLoading,
    required this.formKey,
    required this.nameController,
    required this.phoneController,
    required this.emailController,
    required this.passwordController,
    required this.onSubmit,
    required this.onToggle,
  });

  final bool isSignUp;
  final bool isLoading;
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final VoidCallback onSubmit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.095),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 44,
                  offset: Offset(0, 24),
                ),
              ],
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSignUp ? 'Create account' : 'Welcome back',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSignUp
                        ? 'Start extracting ID details in seconds.'
                        : 'Access your secure OCR workspace.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (isSignUp) ...[
                    _PremiumTextField(
                      controller: nameController,
                      label: 'Full name',
                      icon: Icons.person_outline,
                      textCapitalization: TextCapitalization.words,
                      validator: (value) {
                        if (value == null || value.trim().length < 3) {
                          return 'Enter your full name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _PremiumTextField(
                      controller: phoneController,
                      label: 'Phone number',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        final digits =
                            value?.replaceAll(RegExp(r'\D'), '') ?? '';
                        if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
                          return 'Enter a valid 10 digit phone number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  _PremiumTextField(
                    controller: emailController,
                    label: 'Email address',
                    icon: Icons.alternate_email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || !value.contains('@')) {
                        return 'Enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _PremiumTextField(
                    controller: passwordController,
                    label: 'Password',
                    icon: Icons.lock_outline,
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.length < 6) {
                        return 'Use at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  _GradientButton(
                    isLoading: isLoading,
                    label: isSignUp ? 'Sign Up' : 'Sign In',
                    onPressed: isLoading ? null : onSubmit,
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: TextButton(
                      onPressed: isLoading ? null : onToggle,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF67E8F9),
                      ),
                      child: Text(
                        isSignUp
                            ? 'Already have an account? Sign in'
                            : 'New here? Create an account',
                        style: const TextStyle(fontWeight: FontWeight.w800),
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

class _PremiumTextField extends StatelessWidget {
  const _PremiumTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textCapitalization: textCapitalization,
      validator: validator,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      cursorColor: const Color(0xFF67E8F9),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.62)),
        prefixIcon: Icon(icon, color: const Color(0xFF67E8F9)),
        errorStyle: const TextStyle(color: Color(0xFFFCA5A5)),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF67E8F9), width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFFCA5A5)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFFCA5A5), width: 1.4),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.isLoading,
    required this.label,
    required this.onPressed,
  });

  final bool isLoading;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: onPressed == null
            ? null
            : const LinearGradient(
                colors: [
                  Color(0xFF8B5CF6),
                  Color(0xFF2563EB),
                  Color(0xFF06B6D4),
                ],
              ),
        boxShadow: onPressed == null
            ? null
            : const [
                BoxShadow(
                  color: Color(0x772563EB),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
              ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.white.withValues(alpha: 0.08),
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(58),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
      ),
    );
  }
}
