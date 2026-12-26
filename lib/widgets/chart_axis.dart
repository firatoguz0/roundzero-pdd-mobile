import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';

/// Grafiğin solundaki sayılar. Ayrılan yer telefonun yazı boyutuyla birlikte
/// büyür; yoksa büyük yazıda "100" iki satıra bölünür (NFR-09).
AxisTitles leftAxis(
  BuildContext context,
  double width, {
  bool minIncluded = true,
  bool maxIncluded = true,
}) => AxisTitles(
  sideTitles: SideTitles(
    showTitles: true,
    reservedSize: width * MediaQuery.textScalerOf(context).scale(14) / 14,
    minIncluded: minIncluded,
    maxIncluded: maxIncluded,
  ),
);
