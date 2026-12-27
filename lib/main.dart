import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/theme.dart';

import 'platform/net_channel.dart';
import 'platform/wifi_channel.dart';
import 'screens/home_screen.dart';
import 'state/wifi_controller.dart';
import 'store/device_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final controller = WifiController(const WifiChannel(), prefs: prefs);
  await controller.init();
  final store = await DeviceStore.load();
  runApp(RadarApp(controller: controller, store: store, platform: const NetChannel()));
}

class RadarApp extends StatelessWidget {
  const RadarApp({super.key, required this.controller, required this.store, required this.platform});

  final WifiController controller;
  final DeviceStore store;
  final NetPlatform platform;

  @override
  Widget build(BuildContext context) {
    store.onKnownChanged = () => store.syncWatch(platform);
    return UiApp(
      title: 'Radar',
      home: HomeScreen(controller: controller, store: store, platform: platform),
    );
  }
}
