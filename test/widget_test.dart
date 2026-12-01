// ============================================================================
// TEST TYPE: WIDGET TEST (App Smoke Test)
// Boots the root App widget and checks that the Login screen loads first.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:pulse_link/app/app.dart';
import 'package:pulse_link/app/di/injection_container.dart';

void main() {
  setUp(() async {
    await sl.reset();
    await initDependencies();
  });

  testWidgets('App renders Login screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    // Verify that the Login screen is shown.
    expect(find.text('Log In'), findsOneWidget);
  });
}
