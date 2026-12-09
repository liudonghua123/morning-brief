import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../widgets/animated_background.dart';
import '../widgets/weather_icon.dart';

/// Compact always-on-top card shown in desktop mini-window mode.
///
/// Mirrors the home screen widget experience on platforms that do not support
/// real home screen widgets.
class MiniBriefingCard extends StatelessWidget {
  const MiniBriefingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final briefing = state.briefing;
    final weather = state.weather;
    final unit = state.settings.tempUnit;

    return AnimatedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        s.greeting(briefing.greeting),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      onPressed: () => state.miniWindow.setMini(false),
                      icon: const Icon(Icons.open_in_full_rounded, size: 18),
                      tooltip: s.close,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (weather != null)
                  Row(
                    children: <Widget>[
                      WeatherIcon(
                        kind: weather.kind,
                        isDay: weather.isDay,
                        size: 56,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              s.formatTemp(weather.temperature, unit),
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                              ),
                            ),
                            Text(
                              '${s.weatherKind(weather.kind)} · '
                              '${s.formatTempShort(weather.tempMin, unit)}~'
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
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: <Widget>[
                      for (final advice in briefing.advice.take(3))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.circle,
                                size: 6,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.advice(advice),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (briefing.agenda.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          s.schedulesCount(briefing.agenda.length),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (final entry in briefing.agenda.take(4))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: <Widget>[
                                Text(
                                  s.clock(entry.start),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    entry.title,
                                    style: theme.textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      if (briefing.pendingChecklist.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          s.checklistRemaining(
                            briefing.pendingChecklist.length,
                          ),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (final item in briefing.pendingChecklist.take(5))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  Icons.radio_button_unchecked_rounded,
                                  size: 14,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: theme.textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      if (state.speech.isSpeaking) {
                        state.stopSpeaking();
                      } else {
                        state.speakBriefing();
                      }
                    },
                    icon: Icon(
                      state.speech.isSpeaking
                          ? Icons.stop_rounded
                          : Icons.volume_up_rounded,
                      size: 18,
                    ),
                    label: Text(
                      state.speech.isSpeaking ? s.stopSpeaking : s.speakNow,
                    ),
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
