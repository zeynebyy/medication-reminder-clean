import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

import '../../../../app/providers.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/glass_container.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../calendar/presentation/screens/calendar_screen.dart';
import '../../../medications/presentation/providers/medication_provider.dart';
import '../../../medications/presentation/screens/medication_form_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';

const String _stockStorageKey = 'medication_stock_plan_v1';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(_refreshAll);
  }

  Future<void> _refreshAll() async {
    await ref.read(medicationProvider.notifier).loadMedications(force: true);
  }

  Future<void> _openMedicationForm([MedicationModel? medication]) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MedicationFormScreen(medication: medication),
      ),
    );

    if (updated == true) {
      await _refreshAll();
    }
  }

  Future<void> _markTakenAndDecreaseStock(_ReminderWithMedication item) async {
    await ref
        .read(medicationProvider.notifier)
        .markReminderTaken(item.reminder);
    final storage = ref.read(secureStorageProvider);
    final raw = await storage.read(key: _stockStorageKey);
    if (raw == null || raw.trim().isEmpty) {
      return;
    }

    try {
      final payload = jsonDecode(raw) as Map<String, dynamic>;
      final medKey = item.medication.id.toString();
      final entry = payload[medKey];
      if (entry is! Map<String, dynamic>) {
        return;
      }
      final current = (entry['remaining_doses'] as int?) ?? 0;
      entry['remaining_doses'] = current > 0 ? current - 1 : 0;
      payload[medKey] = entry;
      await storage.write(key: _stockStorageKey, value: jsonEncode(payload));
    } catch (_) {
      // Ignore local stock parse errors to avoid blocking dose logging.
    }
  }

  Future<void> _handleTaken(_ReminderWithMedication item) async {
    try {
      await _markTakenAndDecreaseStock(item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Doz alindi olarak kaydedildi.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Islem kaydedilemedi: $error'),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleSkip(_ReminderWithMedication item) async {
    try {
      await ref.read(medicationProvider.notifier).skipReminder(item.reminder);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Doz atlandi olarak kaydedildi.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Islem kaydedilemedi: $error'),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _DashboardTab(
        onAddMedication: () => _openMedicationForm(),
        onTaken: _handleTaken,
        onSkip: _handleSkip,
      ),
      _MedicationsTab(onEditMedication: _openMedicationForm),
      const _DosePlanTab(),
      const CalendarScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        backgroundColor: Colors.transparent,
      ),
      body: pages[_currentIndex],
      floatingActionButton: _currentIndex <= 1
          ? FloatingActionButton.extended(
              onPressed: () => _openMedicationForm(),
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              elevation: 8,
              icon: const Icon(Icons.add_rounded),
              label: const Text('İlaç Ekle'),
            ).animate().scale(delay: 400.ms, curve: Curves.easeOutBack)
          : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Panel',
            ),
            NavigationDestination(
              icon: Icon(Icons.medication_outlined),
              selectedIcon: Icon(Icons.medication_rounded),
              label: 'İlaçlar',
            ),
            NavigationDestination(
              icon: Icon(Icons.checklist_outlined),
              selectedIcon: Icon(Icons.checklist_rounded),
              label: 'Gunluk Plan',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.calendar_today_rounded),
              label: 'Takvim',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardTab extends ConsumerWidget {
  const _DashboardTab({
    required this.onAddMedication,
    required this.onTaken,
    required this.onSkip,
  });

  final VoidCallback onAddMedication;
  final Future<void> Function(_ReminderWithMedication item) onTaken;
  final Future<void> Function(_ReminderWithMedication item) onSkip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medicationState = ref.watch(medicationProvider);
    final authState = ref.watch(authProvider);

    final reminders = medicationState.medications
        .expand(
          (medication) => medication.reminders.map(
            (reminder) => _ReminderWithMedication(
              medication: medication,
              reminder: reminder,
            ),
          ),
        )
        .where((item) => item.reminder.enabled)
        .toList()
      ..sort((a, b) {
        final aDate = a.reminder.nextTriggerAt ?? DateTime.now();
        final bDate = b.reminder.nextTriggerAt ?? DateTime.now();
        return aDate.compareTo(bDate);
      });

    return Stack(
      children: [
        // Background Blobs
        Positioned(
          top: -50,
          right: -50,
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primaryColor.withValues(alpha: 0.05),
            ),
          ),
        ),
        Positioned(
          bottom: 100,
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
        RefreshIndicator(
          onRefresh: () => ref
              .read(medicationProvider.notifier)
              .loadMedications(force: true),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 100, 20, 20),
            children: [
              _ModernHeader(
                userName:
                    authState.user?.fullName.split(' ').first ?? 'Kullanıcı',
                medicationCount: medicationState.medications.length,
                reminderCount: reminders.length,
              ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.1),
              const SizedBox(height: 32),
              if (reminders.isNotEmpty) ...[
                _NextDoseHero(
                  item: reminders.first,
                  onTaken: () => onTaken(reminders.first),
                ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
              ],
              if (reminders.length > 1) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Sıradakiler',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    TextButton(
                      onPressed: () {}, // Could navigate to all reminders
                      child: const Text('Tümünü Gör'),
                    ),
                  ],
                ).animate().fadeIn(delay: 300.ms),
                const SizedBox(height: 12),
                ...reminders.skip(1).take(3).toList().asMap().entries.map(
                      (entry) => _ReminderCard(
                        item: entry.value,
                        onTaken: () => onTaken(entry.value),
                        onSkip: () => onSkip(entry.value),
                      )
                          .animate()
                          .fadeIn(delay: (400 + entry.key * 100).ms)
                          .slideX(begin: 0.1),
                    ),
                const SizedBox(height: 32),
              ],
              if (medicationState.isLoading && reminders.isEmpty)
                const Center(child: CircularProgressIndicator())
              else if (reminders.isEmpty)
                const GlassContainer(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'Tebrikler! Bugün için bekleyen ilacınız kalmadı.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ).animate().fadeIn(delay: 400.ms),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ],
    );
  }
}

class _DosePlanTab extends ConsumerStatefulWidget {
  const _DosePlanTab();

  @override
  ConsumerState<_DosePlanTab> createState() => _DosePlanTabState();
}

class _DosePlanTabState extends ConsumerState<_DosePlanTab> {
  Map<int, _StockEntry> _stockByMedicationId = <int, _StockEntry>{};
  bool _stockLoading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadStockPlan);
  }

  Future<void> _loadStockPlan() async {
    final storage = ref.read(secureStorageProvider);
    final raw = await storage.read(key: _stockStorageKey);
    if (raw == null || raw.trim().isEmpty) {
      if (!mounted) return;
      setState(() => _stockLoading = false);
      return;
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = <int, _StockEntry>{};
      decoded.forEach((key, value) {
        final medId = int.tryParse(key);
        if (medId == null || value is! Map<String, dynamic>) return;
        parsed[medId] = _StockEntry.fromJson(value);
      });
      if (!mounted) return;
      setState(() {
        _stockByMedicationId = parsed;
        _stockLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _stockLoading = false);
    }
  }

  Future<void> _persistStockPlan() async {
    final storage = ref.read(secureStorageProvider);
    final payload = <String, dynamic>{};
    _stockByMedicationId.forEach((key, value) {
      payload[key.toString()] = value.toJson();
    });
    await storage.write(key: _stockStorageKey, value: jsonEncode(payload));
  }

  int _dailyDoseCount(MedicationModel medication) {
    final enabledCount = medication.reminders.where((r) => r.enabled).length;
    return enabledCount == 0 ? 1 : enabledCount;
  }

  Future<void> _editStockEntry(MedicationModel medication) async {
    final existing = _stockByMedicationId[medication.id];
    final remainingController = TextEditingController(
      text: (existing?.remainingDoses ?? 0).toString(),
    );
    DateTime selectedTargetDate =
        existing?.targetDate ?? DateTime.now().add(const Duration(days: 30));

    final result = await showDialog<_StockEntry>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('${medication.name} Takibi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: remainingController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Kalan doz adedi',
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hedef yenileme tarihi'),
                subtitle:
                    Text(DateFormat('dd.MM.yyyy').format(selectedTargetDate)),
                trailing: const Icon(Icons.calendar_today_rounded),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedTargetDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setDialogState(() => selectedTargetDate = picked);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Iptal'),
            ),
            FilledButton(
              onPressed: () {
                final remaining =
                    int.tryParse(remainingController.text.trim()) ?? 0;
                Navigator.of(context).pop(
                  _StockEntry(
                    remainingDoses: remaining < 0 ? 0 : remaining,
                    targetDate: selectedTargetDate,
                  ),
                );
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;
    setState(() => _stockByMedicationId[medication.id] = result);
    await _persistStockPlan();
  }

  @override
  Widget build(BuildContext context) {
    final medicationState = ref.watch(medicationProvider);
    final today = DateTime.now();
    final trackedMedications = medicationState.medications
        .where((medication) => medication.reminders.any((r) => r.enabled))
        .toList();

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(medicationProvider.notifier).loadMedications(force: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 100, 20, 100),
        children: [
          Text(
            'Gunluk Doz Plani',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ilacinin ne kadar kalacagini ve ne zaman yenilemen gerektigini takip et.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Text(
            'Stok ve Yenileme Takibi',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          if (_stockLoading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (trackedMedications.isEmpty)
            const GlassContainer(
              padding: EdgeInsets.all(16),
              child: Text('Takip icin aktif ilac bulunmuyor.'),
            )
          else
            ...trackedMedications.map((medication) {
              final stock = _stockByMedicationId[medication.id];
              final remaining = stock?.remainingDoses ?? 0;
              final targetDate = stock?.targetDate;
              final perDay = _dailyDoseCount(medication);
              final daysCoverage =
                  perDay == 0 ? 0 : (remaining / perDay).floor();
              final daysToTarget = targetDate == null
                  ? null
                  : DateTime(
                      targetDate.year,
                      targetDate.month,
                      targetDate.day,
                    )
                      .difference(DateTime(today.year, today.month, today.day))
                      .inDays;
              final enough =
                  daysToTarget == null ? null : daysCoverage >= daysToTarget;

              String statusText;
              Color statusColor;
              if (targetDate == null) {
                statusText = 'Hedef tarih secilmedi';
                statusColor = AppTheme.textSecondary;
              } else if (daysToTarget != null && daysToTarget < 0) {
                statusText = 'Hedef tarih gecti, yenileme zamani';
                statusColor = AppTheme.errorColor;
              } else if (enough == true) {
                statusText = 'Yeterli: tahmini $daysCoverage gun idare eder';
                statusColor = AppTheme.secondaryColor;
              } else {
                statusText =
                    'Yetersiz: yaklasik $daysCoverage gun sonra yenile';
                statusColor = AppTheme.errorColor;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                child: GlassContainer(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              medication.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () => _editStockEntry(medication),
                            child: const Text('Duzenle'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Kalan doz: $remaining | Gunluk doz: $perDay',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (targetDate != null)
                        Text(
                          'Hedef: ${DateFormat('dd.MM.yyyy').format(targetDate)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      const SizedBox(height: 4),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _MedicationsTab extends StatefulWidget {
  const _MedicationsTab({required this.onEditMedication});

  final Function(MedicationModel) onEditMedication;

  @override
  State<_MedicationsTab> createState() => _MedicationsTabState();
}

class _MedicationsTabState extends State<_MedicationsTab> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final medicationState = ref.watch(medicationProvider);

        final filteredMedications = medicationState.medications.where((m) {
          return m.name.toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();

        return Stack(
          children: [
            // Background Blobs
            Positioned(
              top: 50,
              left: -30,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primaryColor.withValues(alpha: 0.05),
                ),
              ),
            ),
            RefreshIndicator(
              onRefresh: () => ref
                  .read(medicationProvider.notifier)
                  .loadMedications(force: true),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 100, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'İlaçlarım',
                                style: Theme.of(context)
                                    .textTheme
                                    .displayLarge
                                    ?.copyWith(fontSize: 32),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${medicationState.medications.length} İlaç',
                                  style: const TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Search Bar
                          GlassContainer(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: TextField(
                              onChanged: (value) =>
                                  setState(() => _searchQuery = value),
                              decoration: const InputDecoration(
                                hintText: 'İlaçlarda ara...',
                                border: InputBorder.none,
                                icon: Icon(Icons.search_rounded,
                                    color: AppTheme.textSecondary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (medicationState.isLoading &&
                      medicationState.medications.isEmpty)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (filteredMedications.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchQuery.isEmpty
                                  ? Icons.medication_rounded
                                  : Icons.search_off_rounded,
                              size: 80,
                              color:
                                  AppTheme.textSecondary.withValues(alpha: 0.2),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'Henüz ilaç eklemediniz.'
                                  : 'Aramanıza uygun ilaç bulunamadı.',
                              style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final medication = filteredMedications[index];
                            return _ModernMedicationCard(
                              medication: medication,
                              onEdit: () => widget.onEditMedication(medication),
                              onDelete: () =>
                                  _confirmDelete(context, ref, medication),
                            )
                                .animate()
                                .fadeIn(delay: (index * 50).ms)
                                .slideY(begin: 0.1);
                          },
                          childCount: filteredMedications.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, MedicationModel medication) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('İlacı Sil'),
        content: Text(
            '${medication.name} ilacını silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Sil',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(medicationProvider.notifier).deleteMedication(medication);
    }
  }
}

class _ModernMedicationCard extends StatelessWidget {
  const _ModernMedicationCard({
    required this.medication,
    required this.onEdit,
    required this.onDelete,
  });

  final MedicationModel medication;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: GlassContainer(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            leading: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.medication_liquid_rounded,
                  color: AppTheme.primaryColor, size: 24),
            ),
            title: Text(
              medication.name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            subtitle: Text(
              '${medication.dosage} • ${medication.frequencyType.label}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              const Divider(height: 1, color: Color(0x1A000000)),
              const SizedBox(height: 16),
              if ((medication.instructions ?? '').isNotEmpty)
                _InfoRow(
                    label: 'Kullanım',
                    value: medication.instructions!,
                    icon: Icons.notes_rounded),
              _InfoRow(
                  label: 'Sıklık',
                  value:
                      '${medication.frequencyInterval} ${medication.frequencyType.label}',
                  icon: Icons.repeat_rounded),
              const SizedBox(height: 16),
              if (medication.reminders.isEmpty)
                const Text('Hatırlatma tanımlı değil.',
                    style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12))
              else
                ...medication.reminders.map(
                  (reminder) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Consumer(
                      builder: (context, ref, _) => SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        title: Text(
                          'Saat ${reminder.reminderTime}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        subtitle: Text(
                          reminder.daysOfWeek == null ||
                                  reminder.daysOfWeek!.isEmpty
                              ? 'Her gün'
                              : _daysLabel(reminder.daysOfWeek!),
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: reminder.enabled,
                        activeThumbColor: AppTheme.primaryColor,
                        onChanged: (value) {
                          ref
                              .read(medicationProvider.notifier)
                              .toggleReminder(reminder, value);
                        },
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: const Text('Düzenle'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Sil'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.errorColor,
                        side: const BorderSide(color: AppTheme.errorColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _daysLabel(List<int> days) {
    const labels = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return days.map((day) => labels[day]).join(', ');
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoRow(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppTheme.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppTheme.textPrimary),
                children: [
                  TextSpan(
                      text: '$label: ',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.item,
    required this.onTaken,
    required this.onSkip,
  });

  final _ReminderWithMedication item;
  final VoidCallback onTaken;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final nextTrigger = item.reminder.nextTriggerAt;
    final timeText = nextTrigger == null
        ? item.reminder.reminderTime
        : DateFormat('HH:mm').format(nextTrigger);

    final dateText = nextTrigger == null
        ? 'Her gün'
        : DateFormat('dd MMM').format(nextTrigger);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.medication.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.medication.dosage} • $dateText',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    timeText,
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onSkip,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                          color: AppTheme.textSecondary.withValues(alpha: 0.2)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Atla'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GradientButton(
                    onPressed: onTaken,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    borderRadius: 16,
                    child: const Text('Aldım'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ModernHeader extends StatelessWidget {
  const _ModernHeader({
    required this.userName,
    required this.medicationCount,
    required this.reminderCount,
  });

  final String userName;
  final int medicationCount;
  final int reminderCount;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = _getGreeting(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_user_rounded,
                            size: 12, color: AppTheme.primaryColor),
                        const SizedBox(width: 4),
                        Text(
                          'VitaGuard Safe',
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    greeting,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  Text(
                    userName,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                // Navigate to profile if needed
              },
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      width: 2),
                ),
                child: const CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.primaryColor,
                  child:
                      Icon(Icons.person_rounded, color: Colors.white, size: 32),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            _QuickStat(
              label: 'İlaçlarım',
              value: medicationCount.toString(),
              icon: Icons.medication_rounded,
              color: AppTheme.primaryColor,
            ),
            const SizedBox(width: 16),
            _QuickStat(
              label: 'Kalan Doz',
              value: reminderCount.toString(),
              icon: Icons.notifications_active_rounded,
              color: AppTheme.secondaryColor,
            ),
          ],
        ),
      ],
    );
  }

  String _getGreeting(DateTime time) {
    final hour = time.hour;
    if (hour < 12) return 'Günaydın';
    if (hour < 17) return 'Tünaydın';
    if (hour < 21) return 'İyi Akşamlar';
    return 'İyi Geceler';
  }
}

class _NextDoseHero extends StatelessWidget {
  const _NextDoseHero({required this.item, required this.onTaken});

  final _ReminderWithMedication item;
  final VoidCallback onTaken;

  @override
  Widget build(BuildContext context) {
    final nextTrigger = item.reminder.nextTriggerAt;
    final timeText = nextTrigger == null
        ? item.reminder.reminderTime
        : DateFormat('HH:mm').format(nextTrigger);

    return Container(
      margin: const EdgeInsets.only(bottom: 32),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor,
            AppTheme.primaryColor.withValues(alpha: 0.8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Icon(
              Icons.medication_rounded,
              size: 150,
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'SIRADAKİ DOZ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Text(
                      timeText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  item.medication.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.medication.dosage} • ${item.medication.instructions ?? 'Zamanı geldi'}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onTaken,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 0,
                    ),
                    child: const Text(
                      'ŞİMDİ ALDIM',
                      style: TextStyle(
                          fontWeight: FontWeight.w900, letterSpacing: 0.5),
                    ),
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

class _QuickStat extends StatelessWidget {
  const _QuickStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderWithMedication {
  const _ReminderWithMedication({
    required this.medication,
    required this.reminder,
  });

  final MedicationModel medication;
  final ReminderModel reminder;
}

class _StockEntry {
  const _StockEntry({
    required this.remainingDoses,
    required this.targetDate,
  });

  final int remainingDoses;
  final DateTime targetDate;

  factory _StockEntry.fromJson(Map<String, dynamic> json) {
    return _StockEntry(
      remainingDoses: json['remaining_doses'] as int? ?? 0,
      targetDate: DateTime.tryParse(json['target_date'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'remaining_doses': remainingDoses,
      'target_date': targetDate.toIso8601String(),
    };
  }
}

const List<String> _titles = <String>[
  'Kontrol Paneli',
  'Ilaclarim',
  'Gunluk Plan',
  'Takvim',
  'Profil',
];
