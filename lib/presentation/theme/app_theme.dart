import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Design tokens shared across redesigned screens.
///
/// 60% neutral background · 30% dark ink · 10% brand green.
/// Spacing follows the 8-point grid.
class AppColors {
  AppColors._();

  static const brand = Color(0xff7ABA78);
  static const brandDark = Color(0xff0A6847);
  static const brandMid = Color(0xff2E8B57);
  static const cream = Color(0xffF6F4BD);
  static const bg = Color(0xffF6F8F5);
  static const surface = Colors.white;
  static const ink = Color(0xff16241C);
  static const error = Color(0xffE66776);

  /// Darker red for text, icons and filled buttons: #E66776 is only ~3:1
  /// against white, below the 4.5:1 needed for body text.
  static const errorDark = Color(0xffC4314B);

  /// Categorical chart colors, in fixed order (never cycled).
  /// Validated for lightness, chroma, colour-blind separation and
  /// normal-vision separation on a white surface. Four slots are below
  /// 3:1 contrast, so every chart that uses them also shows text labels.
  static const series = <Color>[
    Color(0xff257de0), // blue
    Color(0xfff47230), // orange
    Color(0xff00b894), // aqua
    Color(0xfff2a600), // yellow
    Color(0xffee7fac), // magenta
    Color(0xff008a17), // green
    Color(0xff6a4ce2), // violet
    Color(0xffec4647), // red
  ];

  /// Neutral fill for the folded "Lainnya" (other) group.
  static const other = Color(0xffA3ADA7);

  /// Single-series bars (one measure across categories) use one hue.
  static const singleSeries = brandDark;
}

/// Colour for a categorical slot; null means the folded "Lainnya" group.
Color sliceColor(int? slot) =>
    slot == null ? AppColors.other : AppColors.series[slot];

/// Type scale: 4 sizes (12/14/18/28), 2 weights (500/700).
class AppText {
  AppText._();

  /// Set explicitly: ButtonStyle.textStyle and AnimatedDefaultTextStyle
  /// replace (not merge) the inherited style, which would drop the theme font.
  static const fontFamily = 'Poppins';

  static const tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.ink,
    fontFeatures: tabular,
  );
  static const title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
  );
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
    height: 1.4,
  );
  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
    height: 1.4,
  );
}

/// Formats kilograms the Indonesian way: 1.234,5
final kgFormat = NumberFormat('#,##0.#', 'id_ID');

/// Formats rupiah without decimals: Rp10.500
final rupiahFormat =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
