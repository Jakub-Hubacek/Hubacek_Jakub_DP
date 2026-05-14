import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

const double kWebMaxWidth = 1100.0;
const double kWebMaxWidthNarrow = 700.0;

/// Obalí obsah do centrovaného kontajnera s max šírkou — len na webe.
Widget webWrap(Widget child, {double maxWidth = kWebMaxWidth}) {
  if (!kIsWeb) return child;
  return Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// AppBar leading — na webe null (sidebar naviguje), na mobile back button.
Widget? webLeading(BuildContext context, {VoidCallback? onBack}) {
  if (kIsWeb) return null;
  return IconButton(
    icon: const Icon(Icons.arrow_back),
    onPressed: onBack ?? () => Navigator.maybePop(context),
  );
}
