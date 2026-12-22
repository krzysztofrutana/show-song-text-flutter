import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/modules/dialogs/policy_dialog.dart';
import 'package:pomocnik_wokalisty/modules/dialogs/progress_dialog.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';

import 'helpers/test_app.dart';

void main() {
  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    testWidgets('the policy text uses the ${theme.brightness.name} theme', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          testApp(
            const PolicyDialog(mdFileName: 'privacy_policy_en.md'),
            theme: theme,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();

      final paragraphs = tester
          .widgetList<RichText>(
            find.descendant(
              of: find.byType(ListView),
              matching: find.byType(RichText),
            ),
          )
          .toList();
      expect(paragraphs, isNotEmpty);
      for (final paragraph in paragraphs) {
        paragraph.text.visitChildren((span) {
          final color = span.style?.color;
          if (color != null) {
            expect(color, theme.colorScheme.onSurface);
          }
          return true;
        });
      }
    });
  }

  testWidgets('the progress dialog stays until the work is done', (
    tester,
  ) async {
    final work = Completer<void>();
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) =>
                  ProgressDialog(future: work.future, message: 'Working'),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Working'), findsOneWidget);

    work.complete();
    await tester.pumpAndSettle();
    expect(find.text('Working'), findsNothing);
  });
}
