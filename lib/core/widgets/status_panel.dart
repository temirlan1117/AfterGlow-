import 'package:flutter/material.dart';

/// Error and missing-data states remain usable with large text or a keyboard.
class StatusPanel extends StatelessWidget {
  const StatusPanel({
    super.key,
    required this.message,
    this.actions = const [],
  });
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(liveRegion: true, child: Text(message)),
          if (actions.isNotEmpty) const SizedBox(height: 16),
          ...actions,
        ],
      ),
    ),
  );
}
