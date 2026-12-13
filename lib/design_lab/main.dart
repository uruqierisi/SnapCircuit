import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:snap_circuit/design_lab/design_lab_app.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// Entry point of the design lab (Phase 5.2 D-052, Phase 5.3 D-053):
/// `flutter run -t lib/design_lab/main.dart`. The shipped app's entry point
/// (`lib/main.dart`) never imports the lab.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  final campaign = await CampaignLoader(rootBundle).load();
  runApp(DesignLabApp(campaign: campaign, signature: true));
}
