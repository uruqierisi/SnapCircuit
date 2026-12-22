import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';

/// Player-facing words of the Phase 18F moments, by locale. English is
/// the only shipped locale; a new one adds a table here, nothing else
/// changes (brief §9: localization-ready).
abstract final class MomentText {
  static const String fallback = 'en';

  static const Map<String, Map<SignatureMoment, String>> _titles = {
    'en': {
      SignatureMoment.overcharged: 'OVERCHARGED!',
      SignatureMoment.perfect: 'PERFECT CIRCUIT!',
      SignatureMoment.clutch: 'CLUTCH!',
      SignatureMoment.powerSurge: 'POWER SURGE!',
      SignatureMoment.brilliant: 'BRILLIANT!',
      SignatureMoment.onFire: 'ON FIRE!',
      SignatureMoment.cleanCircuit: 'CLEAN CIRCUIT',
    },
  };

  static const Map<String, Map<SignatureMoment, String>> _details = {
    'en': {
      SignatureMoment.overcharged: '5 wins in a row',
      SignatureMoment.perfect: 'Fewest moves possible',
      SignatureMoment.clutch: 'Solved on the last move',
      SignatureMoment.powerSurge: '3+ devices in one move',
      SignatureMoment.brilliant: 'Three stars on a tough one',
      SignatureMoment.onFire: '3 wins in a row',
      SignatureMoment.cleanCircuit: 'No boosters',
    },
  };

  /// The five OVERCHARGE stages (brief §11.1).
  static const Map<String, List<String>> _stages = {
    'en': [
      'CHARGING',
      'BUILDING POWER',
      'ENERGIZED',
      'HIGH VOLTAGE',
      'OVERCHARGED',
    ],
  };

  static const Map<String, String> _streak = {'en': 'OVERCHARGE'};
  static const Map<String, String> _reward = {'en': '+1 {item}'};
  static const Map<String, String> _owned = {'en': '{n} owned'};
  static const Map<String, String> _cappedNote = {
    'en': "Today's streak {item} already collected",
  };

  static Map<K, V> _of<K, V>(Map<String, Map<K, V>> t, String locale) =>
      t[locale] ?? t[fallback]!;

  static String title(SignatureMoment m, {String locale = fallback}) =>
      _of(_titles, locale)[m]!;

  static String detail(SignatureMoment m, {String locale = fallback}) =>
      _of(_details, locale)[m]!;

  /// The name of stage 1…5.
  static String stage(int stage, {String locale = fallback}) {
    final names = _stages[locale] ?? _stages[fallback]!;
    return names[(stage.clamp(1, OverchargeState.stages)) - 1];
  }

  static String streak({String locale = fallback}) =>
      _streak[locale] ?? _streak[fallback]!;

  /// The OVERCHARGE reward line, e.g. "+1 HINT".
  static String reward(String item, {String locale = fallback}) =>
      (_reward[locale] ?? _reward[fallback]!).replaceAll(
        '{item}',
        item.toUpperCase(),
      );

  /// How many of the rewarded booster the player owns now.
  static String owned(int n, {String locale = fallback}) =>
      (_owned[locale] ?? _owned[fallback]!).replaceAll('{n}', '$n');

  /// A streak reward today's cap withheld (shown honestly, never faked).
  static String capped(String item, {String locale = fallback}) =>
      (_cappedNote[locale] ?? _cappedNote[fallback]!).replaceAll(
        '{item}',
        item,
      );
}
