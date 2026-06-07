import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/responsive.dart';
import '../../auth/providers/auth_providers.dart';
import '../../id_scanner/screens/history_screen.dart';
import '../../id_scanner/screens/ocr_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openScanner() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const OcrScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authRepositoryProvider).currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFF060817),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              _HomeBackground(progress: _controller.value),
              SafeArea(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  child: _selectedIndex == 0
                      ? _HomeTab(
                          key: const ValueKey('home'),
                          progress: _controller.value,
                          user: user,
                          onCreate: _openScanner,
                        )
                      : _selectedIndex == 1
                      ? const HistoryScreen(key: ValueKey('records'))
                      : ProfileScreen(
                          key: const ValueKey('profile'),
                          user: user,
                        ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _GlassBottomNav(
        selectedIndex: _selectedIndex,
        onChanged: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({
    super.key,
    required this.progress,
    required this.user,
    required this.onCreate,
  });

  final double progress;
  final User? user;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < 600;
    final padding = Responsive.pagePadding(context);
    final displayName = _profileName(user);

    return Padding(
      padding: EdgeInsets.fromLTRB(padding, padding, padding, 18),
      child: Column(
        children: [
          _TopHeader(
            progress: progress,
            title: 'Welcome${displayName == null ? '' : ', $displayName'}',
            subtitle: 'Your secure document intelligence workspace',
          ),
          const Spacer(),
          _GlassHeroCard(
            progress: progress,
            compact: compact,
            onCreate: onCreate,
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.user});

  final User? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = Responsive.pagePadding(context);
    
    final name = _profileName(user) ?? 'Not provided';
    final email = user?.email ?? 'Not provided';
    final mobile = _profileMobile(user) ?? 'Not provided';

    return Padding(
      padding: EdgeInsets.fromLTRB(padding, padding, padding, 18),
      child: Column(
        children: [
          _TopHeader(
            progress: 0,
            title: 'Profile',
            subtitle: 'Supabase authenticated account details',
          ),
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 620),
                padding: EdgeInsets.all(Responsive.panelPadding(context)),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x77000000), blurRadius: 42, offset: Offset(0, 24)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _AvatarBadge(),
                    const SizedBox(height: 22),
                    _ProfileRow(icon: Icons.person_outline, label: 'Name', value: name),
                    _ProfileRow(icon: Icons.mail_outline, label: 'Email', value: email),
                    _ProfileRow(icon: Icons.phone_outlined, label: 'Mobile', value: mobile),
                    const SizedBox(height: 30),
                    OutlinedButton.icon(
                      onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

       


class _TopHeader extends StatelessWidget {
  const _TopHeader({
    required this.progress,
    required this.title,
    required this.subtitle,
  });

  final double progress;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _SmallLogo(progress: progress),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.62),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HomeBackground extends StatelessWidget {
  const _HomeBackground({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _HomeBackgroundPainter(progress),
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF060817),
              Color(0xFF170B3D),
              Color(0xFF111E55),
              Color(0xFF041E2E),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeBackgroundPainter extends CustomPainter {
  _HomeBackgroundPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final scanPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          const Color(0xFF67E8F9).withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..strokeWidth = 1.2;

    for (var i = 0; i < 5; i++) {
      final y = ((progress + i * 0.22) % 1) * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 48), scanPaint);
    }

    final iconPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (var i = 0; i < 9; i++) {
      final x = (math.sin(i * 11.7) * 0.5 + 0.5) * size.width;
      final y =
          ((math.cos(i * 8.3) * 0.5 + 0.5) * size.height) +
          math.sin((progress * math.pi * 2) + i) * 18;
      final rect = Rect.fromCenter(
        center: Offset(x, y.clamp(0, size.height)),
        width: 44 + (i % 3) * 12,
        height: 32 + (i % 2) * 10,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        iconPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HomeBackgroundPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _GlassHeroCard extends StatelessWidget {
  const _GlassHeroCard({
    required this.progress,
    required this.compact,
    required this.onCreate,
  });

  final double progress;
  final bool compact;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final titleSize = compact ? 36.0 : 52.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(compact ? 28 : 34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 760),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 22 : 42,
            vertical: compact ? 30 : 46,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(compact ? 28 : 34),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x77000000),
                blurRadius: 48,
                offset: Offset(0, 28),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _GlowingLogo(progress: progress),
              const SizedBox(height: 24),
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Colors.white, Color(0xFFB9E6FF), Color(0xFFA78BFA)],
                ).createShader(bounds),
                child: Text(
                  'ID OCR Scanner',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: titleSize,
                    fontWeight: FontWeight.w900,
                    height: 0.98,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Securely scan, extract & store your important documents',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: compact ? 16 : 19,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 34),
              _CreateButton(progress: progress, onPressed: onCreate),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallLogo extends StatelessWidget {
  const _SmallLogo({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final lift = math.sin(progress * math.pi) * 3;

    return Transform.translate(
      offset: Offset(0, -lift),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [Color(0xFF8B5CF6), Color(0xFF2563EB), Color(0xFF06B6D4)],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x882563EB), blurRadius: 24),
          ],
        ),
        child: const Icon(Icons.document_scanner_outlined, color: Colors.white),
      ),
    );
  }
}

class _GlowingLogo extends StatelessWidget {
  const _GlowingLogo({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final lift = math.sin(progress * math.pi) * 8;

    return Transform.translate(
      offset: Offset(0, -lift),
      child: Container(
        width: 104,
        height: 104,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF8B5CF6), Color(0xFF2563EB), Color(0xFF06B6D4)],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0xAA2563EB), blurRadius: 36),
            BoxShadow(color: Color(0x7706B6D4), blurRadius: 58),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 64,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
              ),
            ),
            const Icon(
              Icons.document_scanner_outlined,
              color: Colors.white,
              size: 46,
            ),
            Positioned(
              right: 22,
              bottom: 20,
              child: Icon(
                Icons.shield_outlined,
                color: Colors.white.withValues(alpha: 0.9),
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.progress, required this.onPressed});

  final double progress;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scale = 1 + math.sin(progress * math.pi) * 0.018;

    return Transform.scale(
      scale: scale,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFF8B5CF6), Color(0xFF2563EB), Color(0xFF06B6D4)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x992563EB),
              blurRadius: 30,
              offset: Offset(0, 16),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Create your personalized doc'),
          style: ElevatedButton.styleFrom(
            elevation: 0,
            shadowColor: Colors.transparent,
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(64),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.075),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF67E8F9)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.56),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFF2563EB), Color(0xFF06B6D4)],
        ),
        boxShadow: const [BoxShadow(color: Color(0x882563EB), blurRadius: 30)],
      ),
      child: const Icon(Icons.person_outline, color: Colors.white, size: 42),
    );
  }
}

class _GlassBottomNav extends StatelessWidget {
  const _GlassBottomNav({required this.selectedIndex, required this.onChanged});

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Container(
      color: const Color(0xFF04101E),
      padding: EdgeInsets.fromLTRB(18, 8, 18, 10 + bottomPadding),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Material(
              color: Colors.transparent,
              child: Row(
                children: [
                  Expanded(
                    child: _BottomNavItem(
                      icon: Icons.home_outlined,
                      label: 'Home',
                      selected: selectedIndex == 0,
                      onTap: () => onChanged(0),
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      icon: Icons.folder_copy_outlined,
                      label: 'Records',
                      selected: selectedIndex == 1,
                      onTap: () => onChanged(1),
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      icon: Icons.person_outline,
                      label: 'Profile',
                      selected: selectedIndex == 2,
                      onTap: () => onChanged(2),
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

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)],
                )
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: selected ? 1 : 0.62),
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? _profileName(User? user) {
  final metadata = user?.userMetadata ?? const <String, dynamic>{};
  final value =
      metadata['name'] ??
      metadata['full_name'] ??
      metadata['display_name'] ??
      metadata['username'];
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}
String? _profileMobile(User? user) {
  if (user == null) return null;

  final metadata = user.userMetadata ?? {};

  // Check multiple possible keys Supabase might use
  String? mobile = user.phone?.toString().trim();

  if (mobile == null || mobile.isEmpty) {
    mobile = metadata['mobile']?.toString().trim() ??
             metadata['phone']?.toString().trim() ??
             metadata['phone_number']?.toString().trim() ??
             metadata['phoneNumber']?.toString().trim();
  }

  // Extra safety check
  if (mobile != null && mobile.length >= 10 && RegExp(r'^\d{10}$').hasMatch(mobile)) {
    return mobile;
  }

  return null;   // Will show "Not provided"
}

