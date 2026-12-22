import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/readable_width.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';

import 'helpers/test_app.dart';

void main() {
  Future<double> contentWidth(WidgetTester tester, Size window) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      testApp(const ReadableWidth(child: SizedBox.expand(key: Key('content')))),
    );
    return tester.getSize(find.byKey(const Key('content'))).width;
  }

  testWidgets('uses the whole width of a phone', (tester) async {
    expect(await contentWidth(tester, const Size(400, 800)), 400);
  });

  testWidgets('keeps content readable on a wide window', (tester) async {
    expect(await contentWidth(tester, const Size(1280, 800)), 720);
  });

  testWidgets('short scrollable content starts at the top', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      testApp(
        const ReadableWidth(
          child: SingleChildScrollView(
            child: SizedBox(key: Key('content'), height: 100),
          ),
        ),
      ),
    );

    expect(tester.getTopLeft(find.byKey(const Key('content'))).dy, 0);
  });

  testWidgets('AppColors are available from the app theme', (tester) async {
    late AppColors colors;
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) {
            colors = AppColors.of(context);
            return const SizedBox();
          },
        ),
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
      ),
    );

    expect(colors, AppColors.dark);
  });
}
