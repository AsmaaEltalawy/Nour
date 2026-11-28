import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nour/main.dart' hide SplashScreen;
import 'package:nour/Screens/login_screen.dart' show LoginScreen;
import 'package:nour/Screens/splash_screen.dart' show SplashScreen;

void main() {
  testWidgets('flows from splash screen to login', (WidgetTester tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Supabase.initialize(
      url: 'https://yjoxstqmlqilsisotcsw.supabase.co',
      publishableKey: 'sb_publishable_vaEYw_i1nYGtVANtpfbP4g_0kfJeq8Q',
    );

    await tester.pumpWidget(const NourApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
