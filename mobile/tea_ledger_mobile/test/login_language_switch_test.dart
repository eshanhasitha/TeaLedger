
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/shared/widgets/login_language_switch.dart';

void main() {
  testWidgets(
    'displays English and Sinhala language options',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LoginLanguageSwitch(
              language: LoginLanguage.english,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('English'), findsOneWidget);
      expect(find.text('Sinhala'), findsOneWidget);
    },
  );

  testWidgets(
    'changes the selected language to Sinhala',
        (tester) async {
      var selected = LoginLanguage.english;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return LoginLanguageSwitch(
                  language: selected,
                  onChanged: (value) {
                    setState(() {
                      selected = value;
                    });
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Sinhala'));
      await tester.pumpAndSettle();

      expect(selected, LoginLanguage.sinhala);

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(selected, LoginLanguage.english);
    },
  );

  testWidgets(
    'does not change language when disabled',
        (tester) async {
      var changed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LoginLanguageSwitch(
              language: LoginLanguage.english,
              enabled: false,
              onChanged: (_) {
                changed = true;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Sinhala'));
      await tester.pumpAndSettle();

      expect(changed, isFalse);
    },
  );
}
