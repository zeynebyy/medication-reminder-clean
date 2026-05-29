import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/glass_container.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hakkında'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      body: Stack(
        children: [
          // Background Accent
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primaryColor.withValues(alpha: 0.05),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  // App Logo / Icon
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.health_and_safety_rounded,
                      size: 80,
                      color: AppTheme.primaryColor,
                    ),
                  ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                  const SizedBox(height: 24),
                  Text(
                    'VitaGuard',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 32),
                  ).animate().fadeIn(delay: 200.ms),
                  const Text(
                    'Yaşamınız İçin Akıllı Koruma',
                    style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, letterSpacing: 2.0),
                  ).animate().fadeIn(delay: 300.ms),
                  const SizedBox(height: 40),
                  GlassContainer(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text(
                          'VitaGuard, ileri düzey ilaç etkileşim algoritması ve hassas hatırlatma sistemi ile sağlığınızı 7/24 güvence altına alır. Modern tıbbın gerekliliklerini teknolojiyle birleştiriyoruz.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, height: 1.6, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 24),
                        _InfoRow(icon: Icons.security_update_good_rounded, label: 'Sistem', value: 'Vita-Logic v4'),
                        const SizedBox(height: 16),
                        _InfoRow(icon: Icons.verified_rounded, label: 'Sertifika', value: 'Güvenli Medikal Veri'),
                        const SizedBox(height: 16),
                        _InfoRow(icon: Icons.cloud_done_rounded, label: 'Sunucu', value: 'Şifreli & Senkron'),
                      ],
                    ),
                  ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),
                  const SizedBox(height: 40),
                  const Text(
                    'Daha sağlıklı bir gelecek için.',
                    style: TextStyle(color: AppTheme.textSecondary, fontStyle: FontStyle.italic),
                  ).animate().fadeIn(delay: 500.ms),
                  const SizedBox(height: 8),
                  const Text(
                    '© 2026 VitaGuard Global Inc.',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 10, letterSpacing: 1.1),
                  ).animate().fadeIn(delay: 600.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppTheme.primaryColor),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const Spacer(),
        Text(value, style: const TextStyle(color: AppTheme.textSecondary)),
      ],
    );
  }
}
