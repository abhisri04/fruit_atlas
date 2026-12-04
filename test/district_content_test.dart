import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/district.dart';
import 'package:fruit_atlas/screens/district/district_details_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // A tester opened a Punjab district and found only "a revenue district of
  // Punjab". Every district now says what it's about.
  test('every district has an about, famous-for, explore and trivia', () {
    var count = 0;
    for (final file in Directory('assets/data').listSync()) {
      if (!file.path.endsWith('_districts.json')) continue;
      final data = jsonDecode(
        File(file.path).readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final raw in data['districts'] as List) {
        final d = District.fromJson(raw as Map<String, dynamic>);
        count++;
        expect(
          d.description,
          isNot(contains('revenue district')),
          reason: d.id,
        );
        expect(
          d.description,
          isNot(endsWith('is a district of ${d.stateName}.')),
          reason: d.id,
        );
        expect(d.famousFor, isNotEmpty, reason: d.id);
        expect(d.explore, isNotEmpty, reason: d.id);
        expect(d.trivia, isNotNull, reason: d.id);
      }
    }
    expect(count, 788);
  });

  testWidgets('the district page shows what to see and a fact', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: DistrictDetailsPage(
          district: District(
            id: 'district_punjab_amritsar',
            name: 'Amritsar',
            stateId: 'punjab',
            stateName: 'Punjab',
            description: "Punjab's spiritual and cultural heart.",
            famousFor: ['Golden Temple', 'Amritsari kulcha'],
            explore: ['Jallianwala Bagh'],
            trivia: 'The langar serves free meals every day.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Famous for'), findsOneWidget);
    expect(find.text('Amritsari kulcha'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Did you know?'), 200);
    expect(find.text('Jallianwala Bagh'), findsOneWidget);
    expect(
      find.text('The langar serves free meals every day.'),
      findsOneWidget,
    );
  });
}
