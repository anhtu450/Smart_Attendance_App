import 'package:flutter/material.dart';

/// Global theme mode notifier — thay đổi để switch sáng/tối toàn app
final ValueNotifier<ThemeMode> themeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.light);
