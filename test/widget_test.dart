import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:hangout/main.dart';
import 'package:hangout/models/app_user.dart';
import 'package:hangout/screens/settings_screen.dart';
import 'package:hangout/state/app_state.dart';

void main() {
  // AppState.bootstrap() reads a token from flutter_secure_storage on
  // startup; stub its platform channel so the widget test doesn't depend on
  // a real Keychain and doesn't hang waiting on an unhandled channel call.
  const secureStorageChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
  });

  testWidgets('shows the sign-in screen when signed out', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);
  });

  testWidgets('settings offers a profile picture, falling back to an initial', (tester) async {
    final state = AppState()
      ..currentUser = const AppUser(
        id: 1,
        email: 'ada@example.com',
        name: 'Ada',
        phoneNumber: '+15551234567',
        availableForHangout: false,
        availabilityMessage: null,
        avatarUrl: null,
      );
    addTearDown(state.dispose);

    await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(
      value: state,
      child: const MaterialApp(home: SettingsScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Add a photo'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
  });
}
