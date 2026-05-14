import 'package:flutter/material.dart';

class HmiColors {
  HmiColors._();

  static const Color running = Color(0xFF00C853);
  static const Color stopped = Color(0xFF9E9E9E);
  static const Color alarm = Color(0xFFD50000);
  static const Color warning = Color(0xFFFFAB00);
  static const Color info = Color(0xFF2962FF);
  static const Color transition = Color(0xFFFF6D00);
  static const Color off = Color(0xFF616161);

  static Color fromName(String? name) {
    switch (name?.toLowerCase()) {
      case 'green':
        return running;
      case 'red':
        return alarm;
      case 'amber':
      case 'yellow':
        return warning;
      case 'blue':
        return info;
      case 'orange':
        return transition;
      case 'grey':
      case 'gray':
        return stopped;
      default:
        return stopped;
    }
  }

  static Color forBool(bool value, Map<String, String>? colorMap) {
    if (colorMap == null) {
      return value ? running : stopped;
    }
    final key = value.toString();
    return fromName(colorMap[key]);
  }

  static Color forValue(String value, Map<String, String>? colorMap) {
    if (colorMap == null) return stopped;
    return fromName(colorMap[value]);
  }

  static Color background(Color color) => color.withValues(alpha: 0.1);

  static Color border(Color color) => color.withValues(alpha: 0.3);
}
