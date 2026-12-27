import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../platform/net_channel.dart';
import '../platform/wifi_source.dart';
import '../state/wifi_controller.dart';
import '../store/device_store.dart';
import 'channels_screen.dart';
import 'devices_screen.dart';
import 'networks_screen.dart';
import 'settings_screen.dart';
import 'signal_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller, required this.store, required this.platform});

  final WifiController controller;
  final DeviceStore store;
  final NetPlatform platform;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const _items = [
    UiNavItem(Icons.wifi_outlined, 'Networks', selectedIcon: Icons.wifi_rounded),
    UiNavItem(Icons.bar_chart_outlined, 'Channels', selectedIcon: Icons.bar_chart_rounded),
    UiNavItem(Icons.speed_outlined, 'Signal', selectedIcon: Icons.speed_rounded),
    UiNavItem(Icons.devices_outlined, 'Devices', selectedIcon: Icons.devices_rounded),
  ];

  int _tab = 0;
  NetInfo? _netInfo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.source.keepScreenOn(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.source.keepScreenOn(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.controller.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final ready = c.access == Access.ready;
        final gateTab = _tab != 3 && !ready;
        return UiShell(
          items: _items,
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
          appBar: UiAppBar(
            title: gateTab ? 'Radar' : _items[_tab].label,
            actions: [
              UiIconButton(
                Icons.settings_rounded,
                tooltip: 'Settings',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsScreen(
                      controller: c,
                      store: widget.store,
                      platform: widget.platform,
                      info: _netInfo,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: IndexedStack(
            index: _tab,
            children: [
              ready ? NetworksScreen(controller: c) : _AccessGate(controller: c),
              ready ? ChannelsScreen(controller: c) : _AccessGate(controller: c),
              ready ? SignalScreen(controller: c) : _AccessGate(controller: c),
              DevicesScreen(
                store: widget.store,
                platform: widget.platform,
                onNetInfoChanged: (info) => _netInfo = info,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AccessGate extends StatelessWidget {
  const _AccessGate({required this.controller});

  final WifiController controller;

  @override
  Widget build(BuildContext context) {
    final source = controller.source;
    switch (controller.access) {
      case Access.checking:
        return const Center(child: UiSpinner());
      case Access.needPermission:
        return UiEmptyState(
          title: 'Allow location to scan Wi-Fi',
          message:
              'Android only shows nearby Wi-Fi networks and channel graphs to apps with location permission. '
              'Radar never reads, stores or sends your location. Switch to Devices to scan your LAN without location.',
          icon: Icons.location_on_outlined,
          action: UiButton('Allow', icon: Icons.check_rounded, onPressed: controller.requestAccess),
        );
      case Access.permissionBlocked:
        return UiEmptyState(
          title: 'Location permission is blocked',
          message: 'Open app settings, choose Permissions, and allow Location and Nearby devices.',
          icon: Icons.location_disabled_rounded,
          action: UiButton('Open app settings', icon: Icons.settings_rounded, onPressed: source.openAppSettings),
        );
      case Access.locationOff:
        return UiEmptyState(
          title: 'Turn on Location',
          message: 'Android hides Wi-Fi radio scan results while Location is switched off.',
          icon: Icons.location_off_outlined,
          action: UiButton('Open location settings', icon: Icons.settings_rounded, onPressed: source.openLocationSettings),
        );
      case Access.wifiOff:
        return UiEmptyState(
          title: 'Wi-Fi is off',
          message: 'Turn Wi-Fi on to scan for networks.',
          icon: Icons.wifi_off_rounded,
          action: UiButton('Open Wi-Fi settings', icon: Icons.settings_rounded, onPressed: source.openWifiSettings),
        );
      case Access.ready:
        return const SizedBox.shrink();
    }
  }
}
