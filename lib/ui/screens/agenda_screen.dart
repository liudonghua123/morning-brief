import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/app_strings.dart';
import '../../models/briefing.dart';
import '../../models/schedule_item.dart';
import '../../state/app_state.dart';
import '../widgets/animated_background.dart';

/// Agenda screen: today's entries plus the coming week.
class AgendaScreen extends StatelessWidget {
  const AgendaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final upcoming = state.upcomingAgenda;
    final days = upcoming.keys.toList()..sort();

    return AnimatedBackground(
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(s.agendaTitle),
            actions: <Widget>[
              IconButton(
                onPressed: () => _openEditor(context, null),
                icon: const Icon(Icons.add_rounded),
                tooltip: s.agendaAdd,
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: days.isEmpty
              ? _EmptyAgenda(onAdd: () => _openEditor(context, null))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                  itemCount: days.length,
                  itemBuilder: (context, index) {
                    final day = days[index];
                    final entries = upcoming[day]!;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Text(
                                    s.relativeDay(day),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const Spacer(),
                                  Text(
                                    s.schedulesCount(entries.length),
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              for (
                                var i = 0;
                                i < entries.length;
                                i++
                              ) ...<Widget>[
                                if (i > 0) const SizedBox(height: 10),
                                _ScheduleTile(
                                  entry: entries[i],
                                  onTap: () =>
                                      _openEditor(context, entries[i].item),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  void _openEditor(BuildContext context, ScheduleItem? item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ScheduleEditorScreen(item: item)),
    );
  }
}

class _EmptyAgenda extends StatelessWidget {
  const _EmptyAgenda({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.event_busy_rounded,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(s.noSchedulesYet, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              s.addFirstSchedule,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(s.agendaAdd),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({required this.entry, required this.onTap});

  final AgendaEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final color = AppTheme.categoryColor(entry.category, theme.colorScheme);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 4,
            height: 44,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  entry.title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  entry.end == null
                      ? s.clock(entry.start)
                      : '${s.clock(entry.start)} - ${s.clock(entry.end!)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (entry.item.location.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.place_outlined,
                        size: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          entry.item.location,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  s.categoryLabel(entry.category),
                  style: theme.textTheme.labelSmall?.copyWith(color: color),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.repeatLabel(entry.item.repeat),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Create or edit a schedule.
class ScheduleEditorScreen extends StatefulWidget {
  const ScheduleEditorScreen({super.key, this.item});

  final ScheduleItem? item;

  @override
  State<ScheduleEditorScreen> createState() => _ScheduleEditorScreenState();
}

class _ScheduleEditorScreenState extends State<ScheduleEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late final TextEditingController _locationController;

  late DateTime _start;
  DateTime? _end;
  late ScheduleCategory _category;
  late RepeatRule _repeat;
  late List<int> _weekdays;
  late int _remind;
  late bool _enabled;
  String _error = '';

  static const List<int> _remindOptions = <int>[0, 5, 10, 15, 30, 60];

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _titleController = TextEditingController(text: item?.title ?? '');
    _noteController = TextEditingController(text: item?.note ?? '');
    _locationController = TextEditingController(text: item?.location ?? '');

    final now = DateTime.now();
    _start =
        item?.start ?? DateTime(now.year, now.month, now.day, now.hour + 1, 0);
    _end = item?.end;
    _category = item?.category ?? ScheduleCategory.work;
    _repeat = item?.repeat ?? RepeatRule.once;
    _weekdays = List<int>.from(item?.weekdays ?? const <int>[]);
    _remind = item?.remindMinutesBefore ?? 0;
    _enabled = item?.enabled ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final isEditing = widget.item != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? s.agendaEdit : s.agendaNew),
        actions: <Widget>[
          if (isEditing)
            IconButton(
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: s.agendaDelete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: <Widget>[
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: s.agendaTitleLabel,
              hintText: s.agendaTitleHint,
              prefixIcon: const Icon(Icons.title_rounded),
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),

          _SectionLabel(text: s.agendaStart),
          const SizedBox(height: 8),
          _DateTimeRow(
            value: _start,
            onDate: _pickStartDate,
            onTime: _pickStartTime,
          ),

          const SizedBox(height: 16),
          _SectionLabel(text: s.agendaEnd),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _end == null
                      ? s.agendaNoEnd
                      : '${s.dateLabel(_end!)} ${s.clock(_end!)}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (_end != null)
                IconButton(
                  onPressed: () => setState(() => _end = null),
                  icon: const Icon(Icons.clear_rounded),
                  tooltip: s.agendaNoEnd,
                ),
              TextButton.icon(
                onPressed: _pickEnd,
                icon: const Icon(Icons.schedule_rounded, size: 18),
                label: Text(s.agendaEnd),
              ),
            ],
          ),

          const SizedBox(height: 16),
          _SectionLabel(text: s.agendaRepeat),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: RepeatRule.values.map((rule) {
              return ChoiceChip(
                label: Text(s.repeatLabel(rule)),
                selected: _repeat == rule,
                onSelected: (_) => setState(() => _repeat = rule),
              );
            }).toList(),
          ),
          if (_repeat == RepeatRule.custom) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List<Widget>.generate(7, (i) {
                final weekday = i + 1;
                final selected = _weekdays.contains(weekday);
                return FilterChip(
                  label: Text(s.weekdayShort(weekday)),
                  selected: selected,
                  onSelected: (value) {
                    setState(() {
                      if (value) {
                        _weekdays = <int>[..._weekdays, weekday]..sort();
                      } else {
                        _weekdays = _weekdays
                            .where((e) => e != weekday)
                            .toList(growable: false);
                      }
                    });
                  },
                );
              }),
            ),
          ],

          const SizedBox(height: 16),
          _SectionLabel(text: s.agendaCategory),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ScheduleCategory.values.map((category) {
              final color = AppTheme.categoryColor(category, theme.colorScheme);
              return ChoiceChip(
                label: Text(s.categoryLabel(category)),
                selected: _category == category,
                selectedColor: color.withValues(alpha: 0.2),
                onSelected: (_) => setState(() => _category = category),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),
          _SectionLabel(text: s.agendaReminder),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _remindOptions.map((minutes) {
              return ChoiceChip(
                label: Text(s.reminderLabel(minutes)),
                selected: _remind == minutes,
                onSelected: (_) => setState(() => _remind = minutes),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),
          TextField(
            controller: _locationController,
            decoration: InputDecoration(
              labelText: s.agendaLocationLabel,
              prefixIcon: const Icon(Icons.place_outlined),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              labelText: s.agendaNoteLabel,
              prefixIcon: const Icon(Icons.notes_rounded),
            ),
            maxLines: 3,
          ),

          const SizedBox(height: 8),
          SwitchListTile(
            value: _enabled,
            onChanged: (value) => setState(() => _enabled = value),
            title: Text(s.agendaEnabled),
            contentPadding: EdgeInsets.zero,
          ),

          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),

          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.cancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(onPressed: _save, child: Text(s.save)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked == null) return;
    setState(() {
      _start = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _start.hour,
        _start.minute,
      );
      if (_end != null && _end!.isBefore(_start)) {
        _end = _start.add(const Duration(hours: 1));
      }
    });
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
    );
    if (picked == null) return;
    setState(() {
      _start = DateTime(
        _start.year,
        _start.month,
        _start.day,
        picked.hour,
        picked.minute,
      );
      if (_end != null && _end!.isBefore(_start)) {
        _end = _start.add(const Duration(hours: 1));
      }
    });
  }

  Future<void> _pickEnd() async {
    final base = _end ?? _start.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: _start,
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null) return;
    setState(() {
      _end = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _confirmDelete() async {
    final s = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.agendaDelete),
        content: Text(s.agendaDeleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AppState>().deleteSchedule(widget.item!.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = s.titleRequired);
      return;
    }
    if (_end != null && _end!.isBefore(_start)) {
      setState(() => _error = s.endBeforeStart);
      return;
    }

    final state = context.read<AppState>();
    final item = ScheduleItem(
      id: widget.item?.id ?? 'sch_${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      start: _start,
      end: _end,
      note: _noteController.text.trim(),
      location: _locationController.text.trim(),
      category: _category,
      repeat: _repeat,
      weekdays: _repeat == RepeatRule.custom ? _weekdays : const <int>[],
      remindMinutesBefore: _remind,
      enabled: _enabled,
    );
    await state.saveSchedule(item);
    if (mounted) Navigator.of(context).pop();
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _DateTimeRow extends StatelessWidget {
  const _DateTimeRow({
    required this.value,
    required this.onDate,
    required this.onTime,
  });

  final DateTime value;
  final VoidCallback onDate;
  final VoidCallback onTime;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onDate,
            icon: const Icon(Icons.calendar_today_rounded, size: 16),
            label: Text(s.dateLabel(value)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onTime,
            icon: const Icon(Icons.schedule_rounded, size: 16),
            label: Text(s.clock(value), style: theme.textTheme.bodyMedium),
          ),
        ),
      ],
    );
  }
}
