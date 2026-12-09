import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/platform_capabilities.dart';
import 'core/theme.dart';
import 'l10n/app_strings.dart';
import 'models/app_settings.dart';
import 'services/storage_service.dart';
import 'state/app_state.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final capabilities = PlatformCapabilities.current();
  final storage = await StorageService.create();
  final state = AppState(storage: storage, capabilities: capabilities);

  runApp(MorningBriefApp(state: state));

  // Service wiring happens after the first frame so the UI appears instantly.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    state.initialize();
  });
}

/// Application root.
class MorningBriefApp extends StatelessWidget {
  const MorningBriefApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: state,
      child: Consumer<AppState>(
        builder: (context, state, _) {
          final settings = state.settings;
          return MaterialApp(
            title: kAppName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: settings.themeMode,
            locale: settings.locale == AppLocale.system ? null : state.locale,
            supportedLocales: AppStrings.supportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppStrings.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            builder: (context, child) {
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: Theme.of(context).brightness == Brightness.dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}
