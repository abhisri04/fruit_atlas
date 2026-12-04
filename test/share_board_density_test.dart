import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/widgets/share_kit.dart';

Widget _box(Widget child, Size size) => MaterialApp(
  home: Center(
    child: SizedBox(width: size.width, height: size.height, child: child),
  ),
);

void main() {
  // A long record should look full on a share card, not cut to a few
  // items and a big "+15 more".
  testWidgets('a long watch list fills a story card with tickets', (
    tester,
  ) async {
    await tester.pumpWidget(
      _box(
        TicketBoard(
          theme: ShareTheme.world,
          max: 6,
          tickets: [
            for (var i = 1; i <= 21; i++) ShareTicket('Film $i', '2019'),
          ],
        ),
        const Size(320, 260),
      ),
    );
    expect(find.textContaining(RegExp(r'^Film \d+$')), findsNWidgets(9));
    expect(find.text('+12 more'), findsOneWidget);
    expect(find.text('21 IN ALL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a narrow card keeps one roomy column', (tester) async {
    await tester.pumpWidget(
      _box(
        TicketBoard(
          theme: ShareTheme.world,
          max: 4,
          tickets: [
            for (var i = 1; i <= 21; i++) ShareTicket('Film $i', '2019'),
          ],
        ),
        const Size(190, 160),
      ),
    );
    expect(find.text('+18 more'), findsOneWidget);
  });

  testWidgets('stamps pack down before falling back to "+N more"', (
    tester,
  ) async {
    await tester.pumpWidget(
      _box(
        StampBoard(
          theme: ShareTheme.spices,
          max: 12,
          stamps: [for (var i = 1; i <= 27; i++) ShareStamp('Spice $i')],
        ),
        const Size(320, 260),
      ),
    );
    final shown = find.textContaining(RegExp(r'^SPICE'));
    expect(shown.evaluate().length, greaterThan(11));
    expect(tester.takeException(), isNull);
  });
}
