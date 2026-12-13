import 'dart:math' as math;
import 'dart:ui';

/// The startup timeline (D-062) as fractions of [SigMotion.intro]:
///
/// | Beat | Span | What happens |
/// |---|---|---|
/// | Studio | 0.00–0.44 | "ElevateUrBox · PRESENTS" rises in, a light sweep crosses it, the website shows discreetly |
/// | Charge | 0.38–0.72 | circuit traces race in from the edges; two feed the logo's terminals |
/// | Reveal | 0.70–0.86 | a flash at the terminals, sparks, the official logo scales in over a halo |
/// | Hold | 0.86–1.00 | the logo settles while the traces dim, then Home fades in |
///
/// Pure arithmetic, so the painter, the widget and the tests agree.
abstract final class IntroTimeline {
  static const double studioOut = 0.38;
  static const double studioGone = 0.46;
  static const double reveal = 0.72;
  static const double revealDone = 0.86;

  /// 0…1 of [t] between [from] and [to].
  static double span(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  static double easeOut(double k) => 1 - math.pow(1 - k, 3).toDouble();

  static double easeInOut(double k) =>
      k < 0.5 ? 4 * k * k * k : 1 - math.pow(-2 * k + 2, 3) / 2;

  /// Opacity of the studio title.
  static double studio(double t) =>
      easeOut(span(t, 0, 0.14)) * (1 - span(t, studioOut, studioGone));

  /// Upward drift of the studio title, in logical pixels.
  static double studioRise(double t) =>
      (1 - easeOut(span(t, 0, 0.2))) * 14 - span(t, studioOut, studioGone) * 10;

  /// Position (0…1) of the light sweep across the studio name.
  static double sweep(double t) => easeInOut(span(t, 0.1, 0.36));

  /// Opacity of the discreet website line (studio beat only).
  static double website(double t) =>
      span(t, 0.06, 0.18) * (1 - span(t, 0.36, 0.44));

  /// Opacity of the official logo.
  static double logo(double t) => easeOut(span(t, reveal, revealDone));

  /// Scale of the official logo: in from 0.9 with a small settle.
  static double logoScale(double t) {
    final k = span(t, reveal, revealDone);
    const back = 1.70158 * 1.2;
    final c = k - 1;
    return 0.9 + 0.1 * (1 + (back + 1) * c * c * c + back * c * c);
  }

  /// Strength of the halo behind the symbol: a peak at the reveal, then
  /// a steady glow.
  static double halo(double t) {
    final rise = span(t, reveal - 0.04, reveal + 0.06);
    final settle = span(t, reveal + 0.06, 1);
    return rise * (1 - 0.55 * settle);
  }

  /// The reveal flash ring: 0…1 while it expands, null otherwise.
  static double? flash(double t) {
    if (t < reveal || t > reveal + 0.12) return null;
    return span(t, reveal, reveal + 0.12);
  }

  /// How bright the traces are once drawn (they dim after the reveal).
  static double traceLevel(double t) => 1 - 0.6 * span(t, revealDone, 1);
}

/// One circuit trace: a polyline drawn from [start] over [length] of the
/// timeline, ending on a terminal ([feedsLogo]) or a pad.
final class IntroTrace {
  const IntroTrace(this.points, {required this.start, required this.feedsLogo})
    : length = feedsLogo ? 0.3 : 0.24;

  final List<Offset> points;
  final double start;
  final double length;
  final bool feedsLogo;

  double get end => start + length;

  /// 0…1 of the trace drawn at [t] (eased: fast launch, soft arrival).
  double drawn(double t) =>
      IntroTimeline.easeOut(IntroTimeline.span(t, start, end));

  Path get path {
    final p = Path()..moveTo(points.first.dx, points.first.dy);
    for (final q in points.skip(1)) {
      p.lineTo(q.dx, q.dy);
    }
    return p;
  }
}

/// Where everything sits for a screen of [size]. The official logo keeps
/// its file's 4:3 frame; the symbol and its two terminal rings are
/// measured from the artwork (2048 × 1536, symbol box 686–1362 × 250–976).
final class IntroLayout {
  IntroLayout(this.size)
    : logoWidth = math.min(size.width * 0.82, 360),
      _cx = size.width / 2,
      _cy = size.height * 0.45;

  final Size size;
  final double logoWidth;
  final double _cx;
  final double _cy;

  double get logoHeight => logoWidth * 0.75;

  Rect get logo => Rect.fromCenter(
    center: Offset(_cx, _cy),
    width: logoWidth,
    height: logoHeight,
  );

  Rect get symbol => Rect.fromLTRB(
    logo.left + logoWidth * 686 / 2048,
    logo.top + logoHeight * 250 / 1536,
    logo.left + logoWidth * 1362 / 2048,
    logo.top + logoHeight * 976 / 1536,
  );

  /// The ring at the end of the symbol's top bar.
  Offset get terminalA => Offset(
    symbol.left + symbol.width * 0.865,
    symbol.top + symbol.height * 0.125,
  );

  /// The ring at the end of the symbol's bottom bar.
  Offset get terminalB => Offset(
    symbol.left + symbol.width * 0.128,
    symbol.top + symbol.height * 0.868,
  );

  /// Centre of the studio title.
  Offset get title => Offset(_cx, _cy);

  /// The traces: two feeds into the terminals (they arrive together at
  /// the reveal) and four decorative runs ending on pads.
  List<IntroTrace> get traces {
    final w = size.width;
    final h = size.height;
    final a = terminalA;
    final b = terminalB;
    final d = math.min(w * 0.16, 70.0);
    const feedStart = IntroTimeline.reveal - 0.3;
    return [
      IntroTrace(
        [Offset(w + 8, a.dy - d), Offset(a.dx + d, a.dy - d), a],
        start: feedStart,
        feedsLogo: true,
      ),
      IntroTrace(
        // Reaches the lower ring from the left, clear of the wordmark.
        [
          Offset(-8, b.dy - d * 0.6),
          Offset(b.dx - d * 1.3, b.dy - d * 0.6),
          Offset(b.dx - d * 0.7, b.dy),
          b,
        ],
        start: feedStart,
        feedsLogo: true,
      ),
      IntroTrace(
        [
          Offset(w * 0.18, -8),
          Offset(w * 0.18, h * 0.2),
          Offset(w * 0.3, h * 0.2 + w * 0.12),
        ],
        start: 0.38,
        feedsLogo: false,
      ),
      IntroTrace(
        [
          Offset(w * 0.82, h + 8),
          Offset(w * 0.82, h * 0.76),
          Offset(w * 0.7, h * 0.76 - w * 0.12),
        ],
        start: 0.4,
        feedsLogo: false,
      ),
      IntroTrace(
        [
          Offset(-8, h * 0.3),
          Offset(w * 0.1, h * 0.3),
          Offset(w * 0.17, h * 0.3 + w * 0.07),
        ],
        start: 0.44,
        feedsLogo: false,
      ),
      IntroTrace(
        [
          Offset(w + 8, h * 0.66),
          Offset(w * 0.9, h * 0.66),
          Offset(w * 0.83, h * 0.66 - w * 0.07),
        ],
        start: 0.46,
        feedsLogo: false,
      ),
    ];
  }
}
