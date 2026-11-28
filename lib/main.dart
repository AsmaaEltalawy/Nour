import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nour/nour_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'package:win32_registry/win32_registry.dart';
import 'Screens/splash_screen.dart';
import 'Screens/home_screen.dart';
import 'Screens/reset_password_screen.dart';

export 'Screens/splash_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://yjoxstqmlqilsisotcsw.supabase.co',
    publishableKey: 'sb_publishable_vaEYw_i1nYGtVANtpfbP4g_0kfJeq8Q',
  );
  if (Platform.isWindows) {
    await registerNourProtocol();
  }
  runApp(const NourApp());
}

Future<void> registerNourProtocol() async {
  const scheme = 'com.example.nour';

  final appPath = Platform.resolvedExecutable;

  final protocolKey = Registry.currentUser.createKey(
    'Software\\Classes\\$scheme',
  );

  protocolKey.createValue(RegistryValue.string('URL Protocol', ''));

  final commandKey = protocolKey.createKey('shell\\open\\command');

  commandKey.createValue(RegistryValue.string('', '"$appPath" "%1"'));
}

class NourApp extends StatefulWidget {
  const NourApp({super.key});

  @override
  State<NourApp> createState() => _NourAppState();
}

class _NourAppState extends State<NourApp> {
  StreamSubscription<AuthState>? _authSubscription;
  bool _isNavigatingToReset = false;

  @override
  void initState() {
    super.initState();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        if (data.event == AuthChangeEvent.passwordRecovery &&
            !_isNavigatingToReset) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final navigator = navigatorKey.currentState;
            if (!mounted || navigator == null) return;

            _isNavigatingToReset = true;
            navigator.pushNamed('/reset-password').whenComplete(() {
              _isNavigatingToReset = false;
            });
          });
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Auth Listener Error: $error');
      },
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Nour',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: NourTypography.appFont,
        scaffoldBackgroundColor: NourColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: NourColors.accent,
          brightness: Brightness.dark,
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: NourColors.accent,
          selectionColor: Color(0x6658C7A3),
          selectionHandleColor: NourColors.accent,
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/home': (_) => const HomeScreen(),
        '/reset-password': (_) => const ResetPasswordScreen(),
      },
    );
  }
}
