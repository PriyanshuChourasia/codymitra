import 'package:codymitra/main.dart';
import 'package:codymitra/ui/home/widgets/home_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the splash for 3 seconds, then the home page', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Welcome To Cody'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2900));
    expect(find.text('Welcome To Cody'), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Welcome To Cody'), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('animates the welcome text in', (tester) async {
    double opacity() => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text('Welcome To Cody'),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    await tester.pumpWidget(const MyApp());
    expect(opacity(), 0);

    await tester.pump(const Duration(milliseconds: 300));
    expect(opacity(), inExclusiveRange(0, 1));

    await tester.pump(const Duration(milliseconds: 900));
    expect(opacity(), 1);
  });

  testWidgets('skips the animation when reduced motion is on', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(const MyApp());
    final scale = tester.widget<ScaleTransition>(
      find
          .ancestor(
            of: find.text('Welcome To Cody'),
            matching: find.byType(ScaleTransition),
          )
          .first,
    );
    expect(scale.scale.value, 1);
  });
}
