import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../state/wifi_controller.dart';
import 'connection_screen.dart';
import 'walk_screen.dart';

class SignalScreen extends StatefulWidget {
  const SignalScreen({super.key, required this.controller});

  final WifiController controller;

  @override
  State<SignalScreen> createState() => _SignalScreenState();
}

class _SignalScreenState extends State<SignalScreen> {
  int _mode = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(UiSpace.page, UiSpace.sm, UiSpace.page, 0),
          child: UiSegmentedControl<int>(
            const [
              UiSegment(0, label: 'Live signal', icon: Icons.speed_rounded),
              UiSegment(1, label: 'Walk test', icon: Icons.directions_walk_rounded),
            ],
            value: _mode,
            expand: true,
            onChanged: (v) => setState(() => _mode = v),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _mode,
            children: [
              ConnectionScreen(controller: widget.controller),
              WalkScreen(controller: widget.controller),
            ],
          ),
        ),
      ],
    );
  }
}
