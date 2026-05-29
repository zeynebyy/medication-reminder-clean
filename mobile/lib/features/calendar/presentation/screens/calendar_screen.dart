import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/app_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/glass_container.dart';
import '../providers/calendar_provider.dart';
import '../../../medications/presentation/providers/medication_provider.dart';

class _ReminderWithMedication {
  const _ReminderWithMedication({
    required this.medication,
    required this.reminder,
  });

  final MedicationModel medication;
  final ReminderModel reminder;
}

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(calendarProvider.notifier).loadForDate(DateTime.now()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calendarState = ref.watch(calendarProvider);

    // Logic to find planned medications for the selected date
    final medicationState = ref.watch(medicationProvider);
    final selectedDateOnly = DateTime(calendarState.selectedDate.year, calendarState.selectedDate.month, calendarState.selectedDate.day);
    final weekday = calendarState.selectedDate.weekday - 1; // 0 is Monday
    
    final plannedReminders = medicationState.medications.expand((med) {
      final medStartDateOnly = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
      final medEndDateOnly = med.endDate != null 
          ? DateTime(med.endDate!.year, med.endDate!.month, med.endDate!.day) 
          : null;

      // Check date range
      if (medStartDateOnly.isAfter(selectedDateOnly)) return <_ReminderWithMedication>[];
      if (medEndDateOnly != null && medEndDateOnly.isBefore(selectedDateOnly)) return <_ReminderWithMedication>[];
      
      // Check frequency
      final daysSinceStart = selectedDateOnly.difference(medStartDateOnly).inDays;
      if (med.frequencyType == FrequencyType.daily || 
          med.frequencyType == FrequencyType.weekdays || 
          med.frequencyType == FrequencyType.custom) {
        if (daysSinceStart % med.frequencyInterval != 0) return <_ReminderWithMedication>[];
      } else if (med.frequencyType == FrequencyType.interval) {
        if (daysSinceStart % med.frequencyInterval != 0) return <_ReminderWithMedication>[];
      }

      return med.reminders
          .where((r) => r.enabled && (r.daysOfWeek == null || r.daysOfWeek!.isEmpty || r.daysOfWeek!.contains(weekday)))
          .map((r) => _ReminderWithMedication(medication: med, reminder: r));
    }).toList();

    // Filter out planned reminders that already have a log
    final pendingPlanned = plannedReminders.where((planned) {
      return !calendarState.logs.any((log) => 
        log.medicationId == planned.medication.id && 
        log.scheduledTime.hour == int.parse(planned.reminder.reminderTime.split(':')[0]) &&
        log.scheduledTime.minute == int.parse(planned.reminder.reminderTime.split(':')[1]),
      );
    }).toList();

    // Split planned reminders into Pending (Future) and Missed (Past without log)
    final now = DateTime.now();
    final missedReminders = <_ReminderWithMedication>[];
    final actualPending = <_ReminderWithMedication>[];

    for (final planned in pendingPlanned) {
      final scheduledTime = TimeOfDay(
        hour: int.parse(planned.reminder.reminderTime.split(':')[0]),
        minute: int.parse(planned.reminder.reminderTime.split(':')[1]),
      );
      final scheduledDateTime = selectedDateOnly.add(Duration(hours: scheduledTime.hour, minutes: scheduledTime.minute));

      if (scheduledDateTime.isBefore(now)) {
        missedReminders.add(planned);
      } else {
        actualPending.add(planned);
      }
    }

    return Stack(
      children: [
        // Background Accent
        Positioned(
          top: -50,
          right: -50,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primaryColor.withValues(alpha: 0.05),
            ),
          ),
        ),
        RefreshIndicator(
          onRefresh: () async {
            await ref.read(medicationProvider.notifier).loadMedications();
            await ref.read(calendarProvider.notifier).loadForDate(calendarState.selectedDate);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 100, 20, 20),
            children: [
              Text(
                'Takvim',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 32),
              ).animate().fadeIn().slideX(begin: -0.1),
              const SizedBox(height: 20),
              GlassContainer(
                padding: const EdgeInsets.all(12),
                child: TableCalendar<dynamic>(
                  locale: 'tr_TR',
                  firstDay: DateTime.utc(2024, 1, 1),
                  lastDay: DateTime.utc(2100, 12, 31),
                  focusedDay: calendarState.selectedDate,
                  selectedDayPredicate: (day) =>
                      isSameDay(day, calendarState.selectedDate),
                  onDaySelected: (selectedDay, focusedDay) {
                    ref.read(calendarProvider.notifier).loadForDate(selectedDay);
                  },
                  calendarFormat: CalendarFormat.month,
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    leftChevronIcon: Icon(Icons.chevron_left_rounded, color: AppTheme.primaryColor),
                    rightChevronIcon: Icon(Icons.chevron_right_rounded, color: AppTheme.primaryColor),
                  ),
                  calendarStyle: CalendarStyle(
                    todayDecoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
                    ),
                    selectedDecoration: const BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,
                    ),
                    todayTextStyle: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ).animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 24),
              
              if (calendarState.error != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.errorColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppTheme.errorColor),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Veri yüklenemedi: ${calendarState.error}',
                          style: const TextStyle(color: AppTheme.errorColor, fontSize: 13),
                        ),
                      ),
                      IconButton(
                        onPressed: () => ref.read(calendarProvider.notifier).loadForDate(calendarState.selectedDate),
                        icon: const Icon(Icons.refresh_rounded, color: AppTheme.errorColor),
                      ),
                    ],
                  ),
                ).animate().shake(),

              if (calendarState.summary != null)
                _SummaryCard(summary: calendarState.summary!)
                    .animate()
                    .fadeIn(delay: 300.ms)
                    .slideY(begin: 0.1),
              
              const SizedBox(height: 32),
              
              if (actualPending.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Planlanan İlaçlar',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${actualPending.length} Doz',
                        style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 10),
                      ),
                    ),
                  ],
                ).animate().fadeIn(delay: 400.ms),
                const SizedBox(height: 12),
                ...actualPending.map((planned) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: GlassContainer(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.schedule_rounded, color: AppTheme.primaryColor, size: 20),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                planned.medication.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(
                                'Beklenen Saat: ${planned.reminder.reminderTime}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: 500.ms)),
                const SizedBox(height: 20),
              ],

              if (missedReminders.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Atlanan İlaçlar',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.errorColor,
                      ),
                    ),
                    Icon(Icons.warning_amber_rounded, color: AppTheme.errorColor.withValues(alpha: 0.5)),
                  ],
                ).animate().fadeIn(delay: 450.ms),
                const SizedBox(height: 12),
                ...missedReminders.map((missed) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: GlassContainer(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.errorColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, color: AppTheme.errorColor, size: 20),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                missed.medication.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(
                                '${DateFormat('d MMMM', 'tr_TR').format(calendarState.selectedDate)} tarihinde atlandı (Saat: ${missed.reminder.reminderTime})',
                                style: const TextStyle(color: AppTheme.errorColor, fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: 550.ms)),
                const SizedBox(height: 24),
              ],

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Geçmiş Kayıtlar',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Icon(Icons.history_rounded, color: AppTheme.textSecondary.withValues(alpha: 0.5)),
                ],
              ).animate().fadeIn(delay: 600.ms),
              const SizedBox(height: 16),
              if (calendarState.isLoading)
                const Padding(
                  padding: EdgeInsets.all(60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (calendarState.logs.isEmpty && pendingPlanned.isEmpty && calendarState.error == null)
                const GlassContainer(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child: Text(
                      'Bu gün için bir kayıt veya plan bulunmuyor.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                ).animate().fadeIn(delay: 700.ms)
              else
                ...calendarState.logs.asMap().entries.map(
                      (e) => _LogCard(log: e.value)
                          .animate()
                          .fadeIn(delay: (700 + e.key * 50).ms)
                          .slideX(begin: 0.1),
                    ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final DailySummaryModel summary;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Günlük Özet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SummaryStat(label: 'Toplam', value: summary.totalMedications, color: AppTheme.primaryColor),
              _SummaryStat(label: 'Alındı', value: summary.taken, color: AppTheme.secondaryColor),
              _SummaryStat(label: 'Atlandı', value: summary.skipped, color: AppTheme.errorColor),
              _SummaryStat(label: 'Bekliyor', value: summary.pending, color: Colors.orange),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _SummaryStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
        ),
      ],
    );
  }
}

class _LogCard extends StatelessWidget {
  const _LogCard({required this.log});

  final MedicationLogModel log;

  @override
  Widget build(BuildContext context) {
    final isTaken = log.action == LogAction.taken;
    final color = isTaken ? AppTheme.secondaryColor : AppTheme.errorColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isTaken ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: color,
          ),
        ),
        title: Text(
          log.action.label,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Planlanan: ${log.scheduledTime.hour.toString().padLeft(2, '0')}:${log.scheduledTime.minute.toString().padLeft(2, '0')}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text('İşlem Saati', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
            Text(
              '${log.actionTime.hour.toString().padLeft(2, '0')}:${log.actionTime.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
