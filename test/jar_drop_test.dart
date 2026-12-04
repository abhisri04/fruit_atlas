import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/celebration_event.dart';
import 'package:fruit_atlas/services/celebration_service.dart';
import 'package:fruit_atlas/widgets/completion_feedback.dart';
import 'package:fruit_atlas/widgets/reward_feedback_host.dart';
import 'package:shared_preferences/shared_preferences.dart';

CelebrationEvent _tick(String id) => CelebrationEvent(
  id: id,
  kind: CelebrationKind.canonicalCompletion,
  intensity: CelebrationIntensity.small,
  title: 'Added to your jar',
  message: 'Added to your jar',
);

void main() {
  final celebrations = CelebrationService.instance;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    celebrations.resetSessionForTest();
  });

  Future<List<String>> pumpHost(WidgetTester tester) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: RewardFeedbackHost(
          child: Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => taps.add('next'),
                child: const Text('Next task'),
              ),
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  testWidgets('ticking something drops a marble in the jar, briefly', (
    tester,
  ) async {
    final taps = await pumpHost(tester);
    celebrations.emit(_tick('completion:fruit:FR001'));
    await tester.pump();
    expect(find.byKey(const ValueKey('jar-drop')), findsOneWidget);
    expect(find.text('Added to your jar'), findsOneWidget);

    // It never blocks the next tap.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Next task'));
    expect(taps, ['next']);

    // Gone in about a second and a quarter.
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.byKey(const ValueKey('jar-drop')), findsNothing);
  });

  testWidgets('one tick reported twice shows one jar, not two', (tester) async {
    await pumpHost(tester);
    celebrations.emit(_tick('completion:fruit:FR001'));
    celebrations.emit(_tick('tick:taste_fruits_of_india:1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300));
    expect(find.byKey(const ValueKey('jar-drop')), findsNothing);
  });

  testWidgets('ticking again while the jar is up reuses the same jar', (
    tester,
  ) async {
    await pumpHost(tester);
    celebrations.emit(_tick('completion:fruit:FR001'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    celebrations.emit(_tick('completion:fruit:FR002'));
    await tester.pump();
    expect(find.byKey(const ValueKey('jar-drop')), findsOneWidget);
    // No queue of jars: one short run after the last tick, then done.
    await tester.pump(const Duration(milliseconds: 1300));
    expect(find.byKey(const ValueKey('jar-drop')), findsNothing);
  });

  testWidgets('reduced motion shows a still jar', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: RewardFeedbackHost(child: Scaffold(body: SizedBox.expand())),
        ),
      ),
    );
    celebrations.emit(_tick('completion:state:goa'));
    await tester.pump();
    expect(find.byKey(const ValueKey('jar-drop')), findsOneWidget);
    expect(find.text('+1'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1300));
  });

  testWidgets('everyday completion uses the jar, not a snackbar', (
    tester,
  ) async {
    late BuildContext context;
    await pumpHost(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: RewardFeedbackHost(
          child: Scaffold(
            body: Builder(
              builder: (c) {
                context = c;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    showCompletionFeedback(context, before: 1, after: 2);
    await tester.pump();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Added to your jar'), findsOneWidget);
    expect(find.textContaining('your Life'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1300));
  });
}
