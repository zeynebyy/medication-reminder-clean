import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/models/app_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/glass_container.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../../../medications/presentation/providers/medication_provider.dart';
import '../providers/interaction_provider.dart';

class InteractionsScreen extends ConsumerWidget {
  const InteractionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final interactionState = ref.watch(interactionProvider);
    final medicationState = ref.watch(medicationProvider);
    final medicationNames = medicationState.medications
        .map((medication) => medication.name)
        .toSet()
        .toList();

    return Stack(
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
              color: AppTheme.errorColor.withValues(alpha: 0.05),
            ),
          ),
        ),
        RefreshIndicator(
          onRefresh: () async {
            await ref.read(interactionProvider.notifier).loadHistory();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 80, 16, 16),
            children: [
              GlassContainer(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.security_rounded, color: AppTheme.primaryColor),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Etkileşim Kontrolü',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'İlaçlarınızı birlikte kontrol edin.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (medicationNames.isEmpty)
                      const Text(
                        'Kontrol edilecek ilaç bulunamadı. Lütfen önce ilaç ekleyin.',
                        textAlign: TextAlign.center,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: medicationNames
                            .map((name) => Chip(
                                  label: Text(name),
                                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.05),
                                  side: BorderSide.none,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ))
                            .toList(),
                      ),
                    const SizedBox(height: 24),
                    GradientButton(
                      onPressed: medicationNames.length < 2 || interactionState.isLoading
                          ? null
                          : () async {
                              try {
                                final warnings = await ref
                                    .read(interactionProvider.notifier)
                                    .checkInteractions(medicationNames);
                                if (!context.mounted) return;
                                final message = warnings.isEmpty
                                    ? 'Bilinen bir etkileşim bulunmadı.'
                                    : '${warnings.length} etkileşim uyarısı bulundu.';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(message)),
                                );
                              } catch (_) {}
                            },
                      colors: const [AppTheme.primaryColor, AppTheme.secondaryColor],
                      child: interactionState.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Etkileşimleri Kontrol Et'),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1),
              
              const SizedBox(height: 32),
              
              if (interactionState.warnings.isNotEmpty) ...[
                const _SectionHeader(title: 'Son Sonuçlar', icon: Icons.analytics_outlined),
                const SizedBox(height: 12),
                ...interactionState.warnings.asMap().entries.map(
                      (e) => _InteractionCard(warning: e.value)
                          .animate()
                          .fadeIn(delay: (200 + e.key * 100).ms)
                          .slideX(begin: 0.1),
                    ),
                const SizedBox(height: 24),
              ],

              const _SectionHeader(title: 'Geçmiş Taramalar', icon: Icons.history_rounded),
              const SizedBox(height: 12),
              if (interactionState.history.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('Kayıtlı etkileşim geçmişi bulunmuyor.'),
                  ),
                )
              else
                ...interactionState.history.asMap().entries.map(
                      (e) => _InteractionCard(warning: e.value)
                          .animate()
                          .fadeIn(delay: (100 + e.key * 50).ms)
                          .slideX(begin: 0.1),
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _InteractionCard extends StatelessWidget {
  const _InteractionCard({required this.warning});

  final InteractionWarningModel warning;

  @override
  Widget build(BuildContext context) {
    final color = _severityColor(warning.severity);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.warning_amber_rounded, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${warning.medicationA} + ${warning.medicationB}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    warning.severity.label,
                    style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              warning.message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Kaynak: ${warning.source ?? 'OpenFDA'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                ),
                const Icon(Icons.info_outline, size: 14, color: AppTheme.textSecondary),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _severityColor(InteractionSeverity severity) {
    switch (severity) {
      case InteractionSeverity.high:
        return AppTheme.errorColor;
      case InteractionSeverity.moderate:
        return Colors.orange;
      case InteractionSeverity.low:
        return Colors.blue;
      case InteractionSeverity.unknown:
        return Colors.grey;
    }
  }
}
