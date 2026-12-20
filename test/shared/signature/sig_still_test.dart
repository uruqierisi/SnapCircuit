import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/shared/signature/sig_still.dart';

class _Counting extends CustomPainter {
  _Counting(this.colour, this.paints);

  final Color colour;
  final List<int> paints;

  @override
  void paint(Canvas canvas, Size size) {
    paints[0]++;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = colour)
      ..drawCircle(size.center(Offset.zero), 20, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_Counting old) => old.colour != colour;
}

RenderSigStill _still(WidgetTester tester) =>
    tester.renderObject<RenderSigStill>(find.byType(SigStill));

Future<void> _frames(WidgetTester tester, int n) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Widget _app(Widget child, {ValueNotifier<int>? tick}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RepaintBoundary(child: SizedBox(width: 120, height: 80, child: child)),
        // Something elsewhere that repaints every frame.
        if (tick != null)
          ValueListenableBuilder<int>(
            valueListenable: tick,
            builder: (_, v, _) => SizedBox(width: v.toDouble() % 7 + 1),
          ),
      ],
    ),
  ),
);

void main() {
  testWidgets('a quiet child is painted once and then blitted', (tester) async {
    final paints = [0];
    await tester.pumpWidget(
      _app(
        SigStill(child: CustomPaint(painter: _Counting(Colors.blue, paints))),
      ),
    );
    expect(_still(tester).showsSnapshot, isFalse, reason: 'live at first');
    await _frames(tester, SigStill.quietFrames + 2);
    expect(_still(tester).showsSnapshot, isTrue);
    final after = paints[0];
    // Repainting around it no longer paints the child.
    _still(tester).parent!.markNeedsPaint();
    await _frames(tester, 3);
    expect(paints[0], after);
  });

  testWidgets('a change inside drops the snapshot and paints live', (
    tester,
  ) async {
    final paints = [0];
    Widget at(Color c) =>
        _app(SigStill(child: CustomPaint(painter: _Counting(c, paints))));
    await tester.pumpWidget(at(Colors.blue));
    await _frames(tester, SigStill.quietFrames + 2);
    expect(_still(tester).showsSnapshot, isTrue);
    await tester.pumpWidget(at(Colors.red));
    expect(_still(tester).showsSnapshot, isFalse);
    await _frames(tester, SigStill.quietFrames + 2);
    expect(_still(tester).showsSnapshot, isTrue, reason: 'quiet again');
  });

  testWidgets('a child that keeps changing stays live', (tester) async {
    final paints = [0];
    for (var i = 0; i < 20; i++) {
      await tester.pumpWidget(
        _app(
          SigStill(
            child: CustomPaint(
              painter: _Counting(Color(0xFF000000 + i * 8), paints),
            ),
          ),
        ),
      );
      expect(_still(tester).showsSnapshot, isFalse);
    }
  });

  testWidgets('the snapshot looks like the live child', (tester) async {
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<List<int>> capture() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first,
      );
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData();
      image.dispose();
      return data!.buffer.asUint8List().toList();
    }

    final paints = [0];
    await tester.pumpWidget(
      _app(
        SigStill(child: CustomPaint(painter: _Counting(Colors.teal, paints))),
      ),
    );
    final live = await tester.runAsync(capture);
    await _frames(tester, SigStill.quietFrames + 2);
    expect(_still(tester).showsSnapshot, isTrue);
    final still = await tester.runAsync(capture);
    var worst = 0;
    for (var i = 0; i < live!.length; i++) {
      final d = (live[i] - still![i]).abs();
      if (d > worst) worst = d;
    }
    expect(worst, lessThanOrEqualTo(2));
  });

  testWidgets('a subtree with its own repaint boundary is never frozen', (
    tester,
  ) async {
    final paints = [0];
    await tester.pumpWidget(
      _app(
        SigStill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _Counting(Colors.blue, paints)),
          ),
        ),
      ),
    );
    await _frames(tester, SigStill.quietFrames + 4);
    expect(_still(tester).showsSnapshot, isFalse);
  });

  testWidgets('disabled, it always paints live', (tester) async {
    final paints = [0];
    await tester.pumpWidget(
      _app(
        SigStill(
          enabled: false,
          child: CustomPaint(painter: _Counting(Colors.blue, paints)),
        ),
      ),
    );
    await _frames(tester, SigStill.quietFrames + 4);
    expect(_still(tester).showsSnapshot, isFalse);
  });
}
