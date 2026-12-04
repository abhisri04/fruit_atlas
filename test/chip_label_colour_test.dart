import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/theme/app_colors.dart';
import 'package:fruit_atlas/theme/app_theme.dart';

Color? _labelColour(WidgetTester tester, String text) {
  final para = tester.renderObject<RenderParagraph>(find.text(text));
  Color? found;
  para.text.visitChildren((span) {
    found ??= span.style?.color;
    return true;
  });
  return found;
}

void main() {
  // Testers saw blank chips (Books, Authors): unselected labels had no
  // colour and painted white on white.
  testWidgets('chip labels always have a visible colour', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Wrap(
            children: [
              ChoiceChip(
                label: const Text('On'),
                selected: true,
                onSelected: (_) {},
              ),
              ChoiceChip(
                label: const Text('Off'),
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(_labelColour(tester, 'Off'), AppColors.ink);
    expect(_labelColour(tester, 'On'), Colors.white);
  });

  testWidgets('every chip type is readable in every state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Wrap(
            children: [
              FilterChip(
                label: const Text('Filter on'),
                selected: true,
                onSelected: (_) {},
              ),
              FilterChip(
                label: const Text('Filter off'),
                selected: false,
                onSelected: (_) {},
              ),
              ActionChip(label: const Text('Action'), onPressed: () {}),
              const ActionChip(label: Text('Action disabled')),
              InputChip(label: const Text('Input'), onDeleted: () {}),
              const Chip(label: Text('Plain')),
              const ChoiceChip(label: Text('Choice disabled'), selected: false),
            ],
          ),
        ),
      ),
    );
    expect(_labelColour(tester, 'Filter on'), Colors.white);
    for (final text in [
      'Filter off',
      'Action',
      'Action disabled',
      'Input',
      'Plain',
      'Choice disabled',
    ]) {
      final colour = _labelColour(tester, text);
      expect(colour, isNotNull, reason: text);
      // Dark enough to read on the white chip background.
      expect(colour!.computeLuminance(), lessThan(.2), reason: text);
    }
  });

  testWidgets('segmented buttons are readable too', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('Seg on')),
              ButtonSegment(value: 2, label: Text('Seg off')),
            ],
            selected: const {1},
            onSelectionChanged: (_) {},
          ),
        ),
      ),
    );
    for (final text in ['Seg on', 'Seg off']) {
      final colour = _labelColour(tester, text);
      expect(colour, isNotNull, reason: text);
      expect(colour!.computeLuminance(), lessThan(.2), reason: text);
    }
  });
}
