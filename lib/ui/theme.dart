import 'package:flutter/material.dart';

import 'tokens.dart';

ThemeData buildJalonTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: JColors.rouge,
    onPrimary: Colors.white,
    secondary: JColors.encre,
    onSecondary: Colors.white,
    error: JColors.brique,
    onError: Colors.white,
    surface: JColors.surface,
    onSurface: JColors.encre,
    surfaceTint: Colors.transparent,
    outline: JColors.trait,
    outlineVariant: JColors.trait,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: JText.sans,
    scaffoldBackgroundColor: JColors.papier,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    splashColor: Colors.transparent,
    focusColor: Colors.transparent,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: JText.sans, bodyColor: JColors.encre, displayColor: JColors.encre),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: JColors.encre,
      selectionColor: Color(0x332A4A6B),
      selectionHandleColor: JColors.encre,
    ),
    dividerTheme: const DividerThemeData(color: JColors.trait, thickness: 1, space: 1),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: JColors.encre, borderRadius: JRadius.control),
      textStyle: JText.monoSmall.copyWith(color: Colors.white),
      waitDuration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStateProperty.all(JColors.traitFort),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: JColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: JRadius.panel),
    ),
  );
}
