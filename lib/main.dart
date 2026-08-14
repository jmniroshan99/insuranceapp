import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'notifications/notification_service.dart';
import 'l10n/app_localizations.dart';
import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'state/insurance_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.hasSupabaseConfig) {
    throw StateError('Supabase URL or publishable key is missing.');
  }

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );

  // Keep web development usable even before Firebase web push is configured.
  // Android/iOS initialize FCM after flutterfire configure has generated project options.
  if (!kIsWeb) {
    await NotificationService.instance.initialize();
  }

  runApp(const InsuranceApp());
}

class InsuranceApp extends StatefulWidget {
  const InsuranceApp({super.key});

  @override
  State<InsuranceApp> createState() => _InsuranceAppState();
}

class _InsuranceAppState extends State<InsuranceApp> {
  final InsuranceController _controller = InsuranceController();

  @override
  void initState() {
    super.initState();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppConfig.appName,
        locale: _controller.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        themeMode: _controller.themeMode,
        theme: AppTheme.light(),
        darkTheme: AppTheme.midnight(),
        builder: (context, child) => AppBackdrop(
          child: child ?? const SizedBox.shrink(),
        ),
        home: _AnimatedSplash(controller: _controller),
      ),
    );
  }


}

class _AnimatedSplash extends StatefulWidget {
  const _AnimatedSplash({required this.controller});
  final InsuranceController controller;

  @override
  State<_AnimatedSplash> createState() => _AnimatedSplashState();
}

class _AnimatedSplashState extends State<_AnimatedSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..forward();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.controller.loading) {
      return widget.controller.isAuthenticated
          ? AppShell(controller: widget.controller)
          : LoginScreen(controller: widget.controller);
    }

    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _animation, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.72, end: 1).animate(
              CurvedAnimation(parent: _animation, curve: Curves.easeOutBack),
            ),
            child: Hero(
              tag: 'shield',
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [scheme.primary, scheme.tertiary],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                      color: scheme.primary.withValues(alpha: 0.18),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.shield_rounded,
                  size: 34,
                  color: scheme.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
