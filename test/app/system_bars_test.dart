import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';

/// Phase 18B: Light mode screens showed white status icons on near-white
/// backgrounds, because the intro's light style was never replaced. The
/// style under each bar must now follow the theme and dark overlays.
void main() {
  SystemUiOverlayStyle? under(WidgetTester tester, {bool bottom = false}) {
    final view = tester.binding.renderViews.first;
    final size = view.size * tester.view.devicePixelRatio;
    final y = bottom ? size.height - 1 : 1.0;
    return view.debugLayer?.find<SystemUiOverlayStyle>(
      Offset(size.width / 2, y),
    );
  }

  Widget app(ThemeMode mode, {GlobalKey<NavigatorState>? nav}) => MaterialApp(
    navigatorKey: nav,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: mode,
    builder: (context, child) =>
        SigSystemBarsRegion.theme(context, child ?? const SizedBox.shrink()),
    home: const Scaffold(body: SizedBox.expand()),
  );

  testWidgets('Light mode: dark status and navigation icons', (tester) async {
    await tester.pumpWidget(app(ThemeMode.light));
    final top = under(tester);
    expect(top?.statusBarIconBrightness, Brightness.dark);
    expect(top?.statusBarBrightness, Brightness.light);
    expect(
      under(tester, bottom: true)?.systemNavigationBarIconBrightness,
      Brightness.dark,
    );
    expect(top?.statusBarColor, Colors.transparent);
  });

  testWidgets('Dark mode: light icons; switching theme updates them', (
    tester,
  ) async {
    await tester.pumpWidget(app(ThemeMode.dark));
    expect(under(tester)?.statusBarIconBrightness, Brightness.light);
    await tester.pumpWidget(app(ThemeMode.light));
    await tester.pumpAndSettle();
    expect(under(tester)?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('a dark overlay over Light mode gets light icons, and closing '
      'it restores dark icons', (tester) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(ThemeMode.light, nav: nav));
    final navigator = nav.currentState;
    expect(navigator, isNotNull);
    navigator?.push(
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, _, _) => const SigSystemBarsRegion(
          dark: true,
          child: ColoredBox(color: Colors.black54, child: SizedBox.expand()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(under(tester)?.statusBarIconBrightness, Brightness.light);
    navigator?.pop();
    await tester.pumpAndSettle();
    expect(under(tester)?.statusBarIconBrightness, Brightness.dark);
  });

  test('both styles keep edge-to-edge transparent bars', () {
    for (final s in [SigSystemBars.onDark, SigSystemBars.onLight]) {
      expect(s.statusBarColor, Colors.transparent);
      expect(s.systemNavigationBarColor, Colors.transparent);
    }
  });
}
