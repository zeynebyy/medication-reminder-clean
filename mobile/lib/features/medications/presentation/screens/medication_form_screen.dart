import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/app_models.dart';
import '../../../../app/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/glass_container.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../providers/medication_provider.dart';

class MedicationFormScreen extends ConsumerStatefulWidget {
  const MedicationFormScreen({
    super.key,
    this.medication,
  });

  final MedicationModel? medication;

  @override
  ConsumerState<MedicationFormScreen> createState() =>
      _MedicationFormScreenState();
}

class _MedicationFormScreenState extends ConsumerState<MedicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _formController;
  late final TextEditingController _instructionsController;
  late final TextEditingController _frequencyIntervalController;

  late DateTime _startDate;
  DateTime? _endDate;
  late FrequencyType _frequencyType;
  late bool _reminderEnabled;
  late List<TimeOfDay> _reminderTimes;
  List<int> _selectedDays = <int>[];

  @override
  void initState() {
    super.initState();
    final medication = widget.medication;

    _nameController = TextEditingController(text: medication?.name ?? '');
    _dosageController = TextEditingController(text: medication?.dosage ?? '');
    _formController = TextEditingController(text: medication?.form ?? '');
    _instructionsController =
        TextEditingController(text: medication?.instructions ?? '');
    _frequencyIntervalController = TextEditingController(
      text: (medication?.frequencyInterval ?? 1).toString(),
    );

    _startDate = medication?.startDate ?? DateTime.now();
    _startDate = DateTime(_startDate.year, _startDate.month, _startDate.day);
    _endDate = medication?.endDate;
    if (_endDate != null) {
      _endDate = DateTime(_endDate!.year, _endDate!.month, _endDate!.day);
    }
    _frequencyType = medication?.frequencyType ?? FrequencyType.daily;
    _reminderEnabled = medication?.reminders.isNotEmpty == true;
    _selectedDays = medication?.reminders.isNotEmpty == true
        ? List<int>.from(medication!.reminders.first.daysOfWeek ?? <int>[])
        : <int>[];

    if (medication?.reminders.isNotEmpty == true) {
      _reminderTimes = medication!.reminders
          .map((r) => _parseTime(r.reminderTime))
          .toList()
        ..sort((a, b) =>
            (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
    } else {
      _reminderTimes = [const TimeOfDay(hour: 9, minute: 0)];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _formController.dispose();
    _instructionsController.dispose();
    _frequencyIntervalController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      if (_reminderEnabled && _reminderTimes.isNotEmpty) {
        final alarmStatus =
            await ref.read(alarmServiceProvider).requestPermissions();
        if (!mounted) {
          return;
        }
        if (!alarmStatus.canScheduleReliableAlarm ||
            !alarmStatus.batteryOptimizationIgnored) {
          await _showAlarmPermissionWarning(alarmStatus.warnings);
        }
      }

      await ref.read(medicationProvider.notifier).saveMedication(
            existingMedication: widget.medication,
            name: _nameController.text.trim(),
            dosage: _dosageController.text.trim(),
            form: _formController.text.trim(),
            instructions: _instructionsController.text.trim(),
            startDate: _startDate,
            endDate: _endDate,
            frequencyType: _frequencyType,
            frequencyInterval:
                int.tryParse(_frequencyIntervalController.text.trim()) ?? 1,
            reminderEnabled: _reminderEnabled,
            reminderTimes: _reminderTimes.map((t) => _formatTime(t)).toList(),
            reminderDays: _selectedDays,
          );

      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kayıt sırasında hata: $error')),
      );
    }
  }

  Future<void> _showAlarmPermissionWarning(List<String> warnings) async {
    if (warnings.isEmpty) {
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alarm izinlerini kontrol edin'),
        content: Text(
          '${warnings.join('\n')}\n\n'
          'Alarmın uygulama kapalıyken ve telefon kilitliyken çalması için '
          'bildirim ve exact alarm izinlerini açın. Pil optimizasyonu açık '
          'kalırsa bazı cihazlarda alarm gecikebilir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tamam'),
          ),
          TextButton(
            onPressed: () {
              ref.read(alarmServiceProvider).openBatteryOptimizationSettings();
              Navigator.of(context).pop();
            },
            child: const Text('Pil Ayarları'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(alarmServiceProvider).openExactAlarmSettings();
              Navigator.of(context).pop();
            },
            child: const Text('Alarm Ayarları'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final medicationState = ref.watch(medicationProvider);
    final isEditing = widget.medication != null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(isEditing ? 'İlacı Düzenle' : 'Yeni İlaç Ekle'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.secondaryColor.withValues(alpha: 0.05),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _FormGroup(
                      title: 'Temel Bilgiler',
                      icon: Icons.info_outline_rounded,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'İlaç Adı',
                            prefixIcon: Icon(Icons.medication_rounded),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'İlaç adı gerekli';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _dosageController,
                                decoration: const InputDecoration(
                                  labelText: 'Dozaj',
                                  prefixIcon: Icon(Icons.scale_rounded),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Gerekli';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _formController,
                                decoration: const InputDecoration(
                                  labelText: 'Form',
                                  hintText: 'Tablet...',
                                  prefixIcon: Icon(Icons.category_rounded),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _instructionsController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Kullanım Notu',
                            prefixIcon: Icon(Icons.description_rounded),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                    const SizedBox(height: 20),
                    _FormGroup(
                      title: 'Zamanlama',
                      icon: Icons.schedule_rounded,
                      children: [
                        DropdownButtonFormField<FrequencyType>(
                          value: _frequencyType,
                          decoration: const InputDecoration(
                            labelText: 'Sıklık',
                            prefixIcon: Icon(Icons.repeat_rounded),
                          ),
                          items: FrequencyType.values
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item.label),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _frequencyType = value;
                              if (value == FrequencyType.daily) {
                                _selectedDays = [0, 1, 2, 3, 4, 5, 6];
                                _reminderEnabled = true;
                              } else if (value == FrequencyType.weekdays) {
                                _selectedDays = [0, 1, 2, 3, 4];
                                _reminderEnabled = true;
                              } else if (value == FrequencyType.asNeeded) {
                                _reminderEnabled = false;
                                _selectedDays = [];
                              } else if (value == FrequencyType.custom) {
                                _reminderEnabled = true;
                                if (_selectedDays.isEmpty)
                                  _selectedDays = [DateTime.now().weekday - 1];
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        if (_frequencyType != FrequencyType.asNeeded) ...[
                          _DateField(
                            label: 'Başlangıç Tarihi',
                            value: _startDate,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _startDate,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2100),
                                builder: (context, child) => Theme(
                                  data: Theme.of(context).copyWith(
                                    colorScheme: ColorScheme.light(
                                      primary: AppTheme.primaryColor,
                                      onPrimary: Colors.white,
                                      surface: Colors.white,
                                      onSurface: AppTheme.textPrimary,
                                    ),
                                  ),
                                  child: child!,
                                ),
                              );
                              if (picked != null)
                                setState(() => _startDate = picked);
                            },
                          ),
                          const SizedBox(height: 12),
                          _DateField(
                            label: 'Bitiş Tarihi (Opsiyonel)',
                            value: _endDate,
                            allowClear: true,
                            onClear: () => setState(() => _endDate = null),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _endDate ?? _startDate,
                                firstDate: _startDate,
                                lastDate: DateTime(2100),
                                builder: (context, child) => Theme(
                                  data: Theme.of(context).copyWith(
                                    colorScheme: ColorScheme.light(
                                      primary: AppTheme.primaryColor,
                                      onPrimary: Colors.white,
                                      surface: Colors.white,
                                      onSurface: AppTheme.textPrimary,
                                    ),
                                  ),
                                  child: child!,
                                ),
                              );
                              if (picked != null)
                                setState(() => _endDate = picked);
                            },
                          ),
                        ] else
                          const Text(
                            'Gerektikçe seçeneğinde hatırlatma yapılmaz, sadece ilacı aldığınız zamanları kaydedebilirsiniz.',
                            style: TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: AppTheme.textSecondary),
                          ),
                      ],
                    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
                    const SizedBox(height: 20),
                    if (_frequencyType != FrequencyType.asNeeded)
                      _FormGroup(
                        title: 'Hatırlatıcılar',
                        icon: Icons.notifications_active_rounded,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Bildirim Al'),
                            subtitle: const Text('İlaç saati geldiğinde uyar'),
                            value: _reminderEnabled,
                            activeThumbColor: AppTheme.primaryColor,
                            onChanged: (value) =>
                                setState(() => _reminderEnabled = value),
                          ),
                          if (_reminderEnabled) ...[
                            const Divider(height: 32),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Saatler',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                TextButton.icon(
                                  onPressed: () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime:
                                          const TimeOfDay(hour: 9, minute: 0),
                                      builder: (context, child) => Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: ColorScheme.light(
                                            primary: AppTheme.primaryColor,
                                            onPrimary: Colors.white,
                                            surface: Colors.white,
                                            onSurface: AppTheme.textPrimary,
                                          ),
                                        ),
                                        child: child!,
                                      ),
                                    );
                                    if (picked != null &&
                                        !_reminderTimes.contains(picked)) {
                                      setState(() {
                                        _reminderTimes = [
                                          ..._reminderTimes,
                                          picked
                                        ]..sort((a, b) => (a.hour * 60 +
                                                a.minute)
                                            .compareTo(b.hour * 60 + b.minute));
                                      });
                                    }
                                  },
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Saat Ekle'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _applyReminderPreset(const [
                                    TimeOfDay(hour: 9, minute: 0),
                                    TimeOfDay(hour: 13, minute: 0),
                                    TimeOfDay(hour: 19, minute: 0),
                                  ]),
                                  icon: const Icon(Icons.schedule_rounded,
                                      size: 16),
                                  label: const Text('Gunde 3 kez'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _applyReminderPreset(const [
                                    TimeOfDay(hour: 9, minute: 0),
                                    TimeOfDay(hour: 21, minute: 0),
                                  ]),
                                  icon: const Icon(Icons.schedule_rounded,
                                      size: 16),
                                  label: const Text('Gunde 2 kez'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _applyReminderPreset(const [
                                    TimeOfDay(hour: 9, minute: 0),
                                  ]),
                                  icon: const Icon(Icons.schedule_rounded,
                                      size: 16),
                                  label: const Text('Gunde 1 kez'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _reminderTimes.length,
                              itemBuilder: (context, index) {
                                final time = _reminderTimes[index];
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor
                                        .withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListTile(
                                    leading: const Icon(Icons.alarm_rounded,
                                        color: AppTheme.primaryColor, size: 20),
                                    title: Text(time.format(context),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    trailing: IconButton(
                                      icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppTheme.errorColor,
                                          size: 20),
                                      onPressed: _reminderTimes.length <= 1
                                          ? null
                                          : () {
                                              setState(() {
                                                _reminderTimes = _reminderTimes
                                                    .where((t) => t != time)
                                                    .toList();
                                              });
                                            },
                                    ),
                                    onTap: () async {
                                      final picked = await showTimePicker(
                                        context: context,
                                        initialTime: time,
                                        builder: (context, child) => Theme(
                                          data: Theme.of(context).copyWith(
                                            colorScheme: ColorScheme.light(
                                              primary: AppTheme.primaryColor,
                                              onPrimary: Colors.white,
                                              surface: Colors.white,
                                              onSurface: AppTheme.textPrimary,
                                            ),
                                          ),
                                          child: child!,
                                        ),
                                      );
                                      if (picked != null) {
                                        setState(() {
                                          _reminderTimes[index] = picked;
                                          _reminderTimes.sort((a, b) =>
                                              (a.hour * 60 + a.minute)
                                                  .compareTo(
                                                      b.hour * 60 + b.minute));
                                        });
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            if (_frequencyType == FrequencyType.interval) ...[
                              TextFormField(
                                controller: _frequencyIntervalController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Kaç Günde Bir?',
                                  prefixIcon: Icon(Icons.timer_rounded),
                                  suffixText: 'gün',
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            const Text('Tekrarlanacak Günler',
                                style: TextStyle(fontWeight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            Text(
                              _frequencyType == FrequencyType.daily
                                  ? 'Haftanın her günü tekrarlanacak.'
                                  : _frequencyType == FrequencyType.weekdays
                                      ? 'Sadece hafta içi (Pazartesi-Cuma) tekrarlanacak.'
                                      : 'İlacın alınacağı günleri seçin.',
                              style: TextStyle(
                                  fontSize: 12, color: AppTheme.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            if (_frequencyType == FrequencyType.custom)
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: List<Widget>.generate(
                                    _dayLabels.length, (index) {
                                  final selected =
                                      _selectedDays.contains(index);
                                  return ChoiceChip(
                                    label: Text(_dayLabels[index]),
                                    selected: selected,
                                    selectedColor: AppTheme.primaryColor,
                                    labelStyle: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : AppTheme.textPrimary),
                                    onSelected: (value) {
                                      setState(() {
                                        if (value) {
                                          _selectedDays = [
                                            ..._selectedDays,
                                            index
                                          ]..sort();
                                        } else {
                                          _selectedDays = _selectedDays
                                              .where((d) => d != index)
                                              .toList();
                                        }
                                      });
                                    },
                                  );
                                }),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor
                                      .withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                        Icons.check_circle_outline_rounded,
                                        color: AppTheme.primaryColor,
                                        size: 18),
                                    const SizedBox(width: 12),
                                    Text(
                                      _frequencyType == FrequencyType.daily
                                          ? 'Pazartesi - Pazar (Her gün)'
                                          : 'Pazartesi - Cuma (Hafta İçi)',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),
                    const SizedBox(height: 40),
                    GradientButton(
                      onPressed: medicationState.isSaving ? null : _save,
                      child: medicationState.isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text(isEditing
                              ? 'Değişiklikleri Kaydet'
                              : 'İlacı Kaydet'),
                    ).animate().fadeIn(delay: 600.ms),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  String _formatTime(TimeOfDay value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _applyReminderPreset(List<TimeOfDay> times) {
    setState(() {
      _reminderTimes = [...times]..sort(
          (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
      _reminderEnabled = true;
      if (_frequencyType == FrequencyType.asNeeded) {
        _frequencyType = FrequencyType.daily;
      }
      if (_selectedDays.isEmpty) {
        _selectedDays = [0, 1, 2, 3, 4, 5, 6];
      }
    });
  }
}

class _FormGroup extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _FormGroup(
      {required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Text(
                title,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.allowClear = false,
    this.onClear,
  });

  final String label;
  final DateTime? value;
  final Future<void> Function() onTap;
  final bool allowClear;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border:
              Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded,
                size: 18, color: AppTheme.primaryColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 10, color: AppTheme.textSecondary)),
                  Text(
                    value == null
                        ? 'Seçilmedi'
                        : DateFormat('dd.MM.yyyy').format(value!),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            if (allowClear && value != null)
              IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 18),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
      ),
    );
  }
}

const List<String> _dayLabels = <String>[
  'Pzt',
  'Sal',
  'Çar',
  'Per',
  'Cum',
  'Cmt',
  'Paz',
];
