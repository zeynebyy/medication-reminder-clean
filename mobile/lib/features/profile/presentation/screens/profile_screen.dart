import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../app/router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/glass_container.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Stack(
      children: [
        // Background Accent
        Positioned(
          bottom: -50,
          left: -50,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.secondaryColor.withValues(alpha: 0.05),
            ),
          ),
        ),
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 80, 16, 16),
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppTheme.primaryColor.withValues(alpha: 0.2),
                          width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: AppTheme.primaryColor,
                      child: Text(
                        (user?.fullName.isNotEmpty == true
                                ? user!.fullName.substring(0, 1)
                                : 'U')
                            .toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                      .animate()
                      .scale(duration: 600.ms, curve: Curves.easeOutBack),
                  const SizedBox(height: 16),
                  Text(
                    user?.fullName ?? 'Kullanıcı',
                    style: Theme.of(context)
                        .textTheme
                        .displayLarge
                        ?.copyWith(fontSize: 24),
                  ).animate().fadeIn(delay: 200.ms),
                  Text(
                    user?.email ?? '-',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ).animate().fadeIn(delay: 300.ms),
                ],
              ),
            ),
            const SizedBox(height: 32),
            GlassContainer(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _ProfileTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Profili Düzenle',
                    onTap: () {
                      Navigator.of(context).pushNamed(AppRouter.profileEdit);
                    },
                  ),
                  _ProfileTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Bildirim Testi',
                    onTap: () async {
                      await NotificationService().showImmediateNotification(
                        id: 999,
                        title: 'Test Bildirimi',
                        body: 'Bildirim sistemi başarıyla çalışıyor!',
                      );
                    },
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),
            const SizedBox(height: 16),
            GlassContainer(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _ProfileTile(
                    icon: Icons.info_outline_rounded,
                    title: 'Hakkında',
                    onTap: () {
                      Navigator.of(context).pushNamed(AppRouter.about);
                    },
                  ),
                  _ProfileTile(
                    icon: Icons.description_outlined,
                    title: 'Doktor Raporu',
                    onTap: () {
                      Navigator.of(context).pushNamed(AppRouter.doctorReport);
                    },
                  ),
                  _ProfileTile(
                    icon: Icons.logout_rounded,
                    title: 'Çıkış Yap',
                    color: AppTheme.errorColor,
                    onTap: () async {
                      await ref.read(authProvider.notifier).logout();
                      if (!context.mounted) return;
                      Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRouter.login, (_) => false);
                    },
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),
          ],
        ),
      ],
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (color ?? AppTheme.primaryColor).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color ?? AppTheme.primaryColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: color ?? AppTheme.textPrimary,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      onTap: onTap,
    );
  }
}
