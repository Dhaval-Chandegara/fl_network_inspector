// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Theme for widget tests that uses the ripple splash.
///
/// Flutter 3.22's headless runner throws while painting the Android-only
/// `InkSparkle` shader splash (`FragmentShader.setFloat` IndexError).
final ThemeData kTestTheme = ThemeData(splashFactory: InkRipple.splashFactory);
