import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/app_strings.dart';
import '../../models/briefing.dart';
import '../../models/checklist_item.dart';
import '../../models/weather.dart';
import '../../state/app_state.dart';
import '../widgets/animated_background.dart';
import '../widgets/update_notes_dialog.dart';
import '../widgets/weather_icon.dart';

/// The home screen: weather, advice, agenda and checklist in one briefing.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final briefing = state.briefing;
    final weather = state.weather;

    return AnimatedBackground(
      tint: _tintFor(weather, Theme.of(context).colorScheme),
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => state.refreshWeather(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: _Header(state: state, briefing: briefing),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.list(
                  children: <Widget>[
                    if (state.updateAvailable && state.latestRelease != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Material(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                          child: ListTile(
                            leading: Icon(
                              Icons.system_update_alt_rounded,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                            title: Text(
                              s.updateBannerText(state.latestRelease!.version),
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            trailing: Text(
                              s.updateView,
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            onTap: () => UpdateNotesDialog.show(
                              context,
                              state.latestRelease!,
                            ),
                          ),
                        ),
                      ),

                    if (state.weatherStatus == WeatherStatus.loading &&
                        weather == null)
                      const _WeatherSkeleton()
                    else if (weather == null)
                      _WeatherError(state: state)
                    else
                      _WeatherCard(weather: weather),

                    const SizedBox(height: 16),
                    _BriefingCard(briefing: briefing),

                    if (briefing.advice.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 16),
                      _AdviceCard(briefing: briefing),
                    ],

                    const SizedBox(height: 16),
                    _AgendaCard(briefing: briefing),

                    const SizedBox(height: 16),
                    _ChecklistCard(briefing: briefing),

                    if (weather != null &&
                        weather.nextHours(12).isNotEmpty) ...<Widget>[
                      const SizedBox(height: 16),
                      _HourlyCard(weather: weather),
                    ],

                    if (weather != null &&
                        weather.daily.length > 1) ...<Widget>[
                      const SizedBox(height: 16),
                      _DailyCard(weather: weather),
                    ],

                    const SizedBox(height: 96),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _tintFor(Weather? weather, ColorScheme scheme) {
    if (weather == null) return scheme.primary;
    switch (weather.kind) {
      case WeatherKind.clear:
        return weather.isDay
            ? const Color(0xFFF59E0B)
            : const Color(0xFF6366F1);
      case WeatherKind.partlyCloudy:
      case WeatherKind.overcast:
        return const Color(0xFF64748B);
      case WeatherKind.fog:
        return const Color(0xFF94A3B8);
      case WeatherKind.drizzle:
      case WeatherKind.rain:
      case WeatherKind.heavyRain:
        return const Color(0xFF3B82F6);
      case WeatherKind.snow:
      case WeatherKind.heavySnow:
        return const Color(0xFF93C5FD);
      case WeatherKind.thunderstorm:
        return const Color(0xFF7C3AED);
      case WeatherKind.unknown:
        return scheme.primary;
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state, required this.briefing});

  final AppState state;
  final Briefing briefing;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final next = state.nextBriefTime;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                s.greeting(briefing.greeting),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.dateLabel(briefing.date),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      next == null
                          ? s.briefingDisabled
                          : s.nextBrief.replaceAll('{t}', s.clock(next)),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        _RoundIconButton(
          icon: state.speech.isSpeaking
              ? Icons.stop_rounded
              : Icons.volume_up_rounded,
          tooltip: state.speech.isSpeaking ? s.stopSpeaking : s.speakNow,
          onTap: () {
            if (state.speech.isSpeaking) {
              state.stopSpeaking();
            } else {
              state.speakBriefing();
            }
          },
        ),
        const SizedBox(width: 8),
        _RoundIconButton(
          icon: Icons.refresh_rounded,
          tooltip: s.refresh,
          busy: state.weatherStatus == WeatherStatus.loading,
          onTap: () => state.refreshWeather(),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surface.withValues(alpha: 0.85),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(icon, size: 20, color: scheme.onSurface),
          ),
        ),
      ),
    );
  }
}

class _WeatherCard extends StatelessWidget {
  const _WeatherCard({required this.weather});

  final Weather weather;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final unit = state.settings.tempUnit;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    weather.locationName,
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (state.offline)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.cloud_off_rounded,
                      size: 16,
                      color: theme.colorScheme.tertiary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                WeatherIcon(kind: weather.kind, isDay: weather.isDay, size: 88),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        s.formatTemp(weather.temperature, unit),
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.weatherKind(weather.kind),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${s.formatTempShort(weather.tempMin, unit)} ~ '
                        '${s.formatTempShort(weather.tempMax, unit)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _Metric(
                  icon: Icons.thermostat_rounded,
                  label: s.feelsLike,
                  value: s.formatTemp(weather.apparentTemperature, unit),
                ),
                _Metric(
                  icon: Icons.water_drop_outlined,
                  label: s.humidity,
                  value: '${weather.humidity}%',
                ),
                _Metric(
                  icon: Icons.air_rounded,
                  label: s.wind,
                  value: '${weather.windSpeed.round()} km/h',
                ),
                if (weather.today != null)
                  _Metric(
                    icon: Icons.wb_sunny_outlined,
                    label: s.uvIndex,
                    value: weather.today!.uvIndexMax.toStringAsFixed(1),
                  ),
                if (weather.airQuality != null)
                  _Metric(
                    icon: Icons.air_rounded,
                    label: s.airQuality,
                    value: '${weather.airQuality!.usAqi}',
                    valueColor: AppTheme.aqiColor(
                      weather.airQuality!.level,
                      theme.colorScheme,
                    ),
                  ),
                if (weather.today?.sunrise != null)
                  _Metric(
                    icon: Icons.wb_twilight_rounded,
                    label: s.sunrise,
                    value: s.clock(weather.today!.sunrise!),
                  ),
                if (weather.today?.sunset != null)
                  _Metric(
                    icon: Icons.nights_stay_outlined,
                    label: s.sunset,
                    value: s.clock(weather.today!.sunset!),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              s.updatedAt.replaceAll('{t}', s.clock(weather.fetchedAt)),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            '$label ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeatherSkeleton extends StatelessWidget {
  const _WeatherSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          height: 180,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const CircularProgressIndicator(strokeWidth: 2.5),
                const SizedBox(height: 16),
                Text(
                  AppStrings.of(context).refreshing,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherError extends StatelessWidget {
  const _WeatherError({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: <Widget>[
            Icon(
              Icons.cloud_off_rounded,
              size: 40,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(s.loadFailed, style: theme.textTheme.titleMedium),
            if (state.weatherError.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                state.weatherError,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: () => state.refreshWeather(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(s.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _BriefingCard extends StatelessWidget {
  const _BriefingCard({required this.briefing});

  final Briefing briefing;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final unit = state.settings.tempUnit;

    final script = s.speechScript(
      briefing,
      includeSchedule: state.settings.includeScheduleInSpeech,
      includeChecklist: state.settings.includeChecklistInSpeech,
      includeAdvice: state.settings.includeAdviceInSpeech,
      unit: unit,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.campaign_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  s.briefingCard,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              script,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdviceCard extends StatelessWidget {
  const _AdviceCard({required this.briefing});

  final Briefing briefing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var i = 0; i < briefing.advice.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              _AdviceRow(advice: briefing.advice[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _AdviceRow extends StatelessWidget {
  const _AdviceRow({required this.advice});

  final Advice advice;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final color = AppTheme.adviceColor(advice.level, theme.colorScheme);

    final icon = switch (advice.level) {
      AdviceLevel.info => Icons.info_outline_rounded,
      AdviceLevel.caution => Icons.error_outline_rounded,
      AdviceLevel.warning => Icons.warning_amber_rounded,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(s.advice(advice), style: theme.textTheme.bodyMedium),
          ),
        ),
      ],
    );
  }
}

class _AgendaCard extends StatelessWidget {
  const _AgendaCard({required this.briefing});

  final Briefing briefing;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.event_note_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  s.todayAgenda,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  s.schedulesCount(briefing.agenda.length),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (briefing.agenda.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  s.agendaEmpty,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final entry in briefing.agenda) ...<Widget>[
                _AgendaRow(entry: entry),
                if (entry != briefing.agenda.last) const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({required this.entry});

  final AgendaEntry entry;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final color = AppTheme.categoryColor(entry.category, theme.colorScheme);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 4,
          height: 40,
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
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
            ],
          ),
        ),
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
      ],
    );
  }
}

class _ChecklistCard extends StatelessWidget {
  const _ChecklistCard({required this.briefing});

  final Briefing briefing;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final done = state.doneToday;

    if (briefing.checklist.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.checklist_rounded,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(s.checklistEmpty, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      );
    }

    final total = briefing.checklist.length;
    final completed = briefing.checklist
        .where((i) => done.contains(i.id))
        .length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.checklist_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  s.checklistTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '$completed/$total',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : completed / total,
                minHeight: 5,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in briefing.checklist)
              _ChecklistRow(
                item: item,
                checked: done.contains(item.id),
                onTap: () => state.toggleChecklistDone(item.id),
              ),
            if (completed == total)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      s.checklistAllDone,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.item,
    required this.checked,
    required this.onTap,
  });

  final ChecklistItem item;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: checked ? theme.colorScheme.primary : Colors.transparent,
                border: Border.all(
                  color: checked
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                  width: 1.6,
                ),
                borderRadius: BorderRadius.circular(7),
              ),
              child: checked
                  ? Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: theme.colorScheme.onPrimary,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      decoration: checked ? TextDecoration.lineThrough : null,
                      color: checked
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  if (item.note.isNotEmpty)
                    Text(
                      item.note,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HourlyCard extends StatelessWidget {
  const _HourlyCard({required this.weather});

  final Weather weather;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final unit = state.settings.tempUnit;
    final hours = weather.nextHours(12);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.timeline_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  s.hourlyForecast,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 124,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: hours.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final h = hours[index];
                  final isNow = index == 0;
                  return Container(
                    width: 68,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isNow
                          ? theme.colorScheme.primaryContainer.withValues(
                              alpha: 0.7,
                            )
                          : theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          isNow ? s.now : s.clock(h.time),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: isNow ? FontWeight.w700 : null,
                          ),
                        ),
                        WeatherIcon(
                          kind: h.kind,
                          isDay: h.time.hour >= 6 && h.time.hour < 19,
                          size: 30,
                        ),
                        Text(
                          s.formatTempShort(h.temperature, unit),
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              Icons.water_drop_rounded,
                              size: 10,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${h.precipitationProbability}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.weather});

  final Weather weather;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final unit = state.settings.tempUnit;
    final days = weather.daily.take(7).toList(growable: false);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.date_range_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  s.weeklyForecast,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < days.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 16),
              Row(
                children: <Widget>[
                  SizedBox(
                    width: 56,
                    child: Text(
                      i == 0 ? s.today : s.weekdayShort(days[i].date.weekday),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  WeatherIcon(kind: days[i].kind, size: 26),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 42,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.water_drop_rounded,
                          size: 11,
                          color: theme.colorScheme.primary,
                        ),
                        Text(
                          '${days[i].precipitationProbabilityMax}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    s.formatTempShort(days[i].tempMin, unit),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    s.formatTempShort(days[i].tempMax, unit),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
