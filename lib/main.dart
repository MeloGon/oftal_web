import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/theme/app_theme.dart';
import 'package:oftal_web/core/constants/constants.dart';
import 'package:oftal_web/router/app_router.dart';
import 'package:oftal_web/shared/providers/auth_general/auth_provider.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:oftal_web/shared/services/local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:timeago/timeago.dart' as timeago;

void main() async {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppEnviroment.isConfigured) {
    // Sin conexión elegida no se arranca nada: se muestra cómo correr la app.
    runApp(const _MissingConfigApp());
    return;
  }

  await supabase.Supabase.initialize(
    url: AppEnviroment.url,
    publishableKey: AppEnviroment.publishableKey,
  );

  await LocalStorage.init();

  timeago.setLocaleMessages('es', timeago.EsMessages());
  // Nombres de días y meses en español ("jue 19", "noviembre").
  await initializeDateFormatting('es');

  runApp(
    ProviderScope(
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    ref.watch(authProvider);
    final prefs = ref.watch(themeControllerProvider);

    return ShadApp.router(
      locale: const Locale('es', 'ES'),
      routerConfig: router,
      theme: AppTheme.shad(Brightness.light, prefs),
      darkTheme: AppTheme.shad(Brightness.dark, prefs),
      themeMode: prefs.mode,
      materialThemeBuilder: (context, theme) => AppTheme.material(theme, prefs),
    );
  }
}

class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: SelectableText(
              AppEnviroment.missingConfigMessage,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
