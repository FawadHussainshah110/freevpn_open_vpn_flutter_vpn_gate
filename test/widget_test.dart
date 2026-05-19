// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:free_vpn/main.dart';
import 'package:free_vpn/injection_container.dart' as di;
import 'package:free_vpn/features/vpn/presentation/bloc/vpn_bloc.dart';

void main() {
  setUpAll(() async {
    // Basic setup if needed, but since we use factory/lazySingletons
    // it will be fine.
    // Avoid double registering if tests run in parallel
    if (!di.sl.isRegistered<VpnBloc>()) {
      await di.init();
    }
  });

  testWidgets('VPN App starts successfully smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const VpnApp());

    // Verify that SplashView or base text is present
    expect(find.text('Free VPN'), findsOneWidget);
  });
}

