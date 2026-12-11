import 'package:flutter/material.dart';

Duration motionDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 180);

/// Only the current state can receive input or be read by a screen reader.
class AccessibleSwitcher extends StatelessWidget {
  const AccessibleSwitcher({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (motionDuration(context) == Duration.zero) return child;
    return AnimatedSwitcher(
      duration: motionDuration(context),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [
          for (final outgoing in previous)
            ExcludeFocus(
              child: ExcludeSemantics(child: IgnorePointer(child: outgoing)),
            ),
          ?current,
        ],
      ),
      child: child,
    );
  }
}
