import 'package:material_ui/material_ui.dart';

import 'money.dart';

const Color kUp = Color(0xFF0B9D6B);
const Color kDown = Color(0xFFE0343F);

/// Colour for a signed amount: green > 0, red < 0, neutral at 0.
Color signColor(BuildContext context, int value) => value > 0
    ? kUp
    : value < 0
        ? kDown
        : Theme.of(context).colorScheme.onSurfaceVariant;

/// Fixed-width digits so prices don't jitter horizontally as they tick.
const List<FontFeature> kTabular = [FontFeature.tabularFigures()];

String pnlText(int paise, int bps) =>
    '${Money.format(paise, signed: true)} (${Money.formatBps(bps)})';

ThemeData buildTheme(Brightness brightness) => ThemeData(
      useMaterial3: true,
      colorSchemeSeed: const Color(0xFF3558E8),
      brightness: brightness,
      visualDensity: VisualDensity.compact,
    );
