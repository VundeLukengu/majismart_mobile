import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

enum WaterUnit { liters, cubicMeters }

class UnitNotifier extends ValueNotifier<WaterUnit> {
  UnitNotifier([super.initialUnit = WaterUnit.liters]);

  void setUnit(WaterUnit unit) {
    value = unit;
  }

  void toggleUnit() {
    value = value == WaterUnit.liters ? WaterUnit.cubicMeters : WaterUnit.liters;
  }
}

final globalUnitNotifier = UnitNotifier(WaterUnit.liters);

class Formatters {
  static final NumberFormat _decimalFormat = NumberFormat('#,##0.00', 'fr_FR');
  static final NumberFormat _integerFormat = NumberFormat('#,##0', 'fr_FR');
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _shortDateFormat = DateFormat('dd MMM', 'fr_FR');

  /// Converts and formats raw water consumption volume based on current active unit.
  /// Backend values are always in Liters (L).
  static String formatVolume(num? volumeInLiters, {WaterUnit? unit}) {
    if (volumeInLiters == null) return '0 L';
    final activeUnit = unit ?? globalUnitNotifier.value;
    final double volumeInL = volumeInLiters.toDouble();

    if (activeUnit == WaterUnit.cubicMeters) {
      final double volumeInM3 = volumeInL / 1000.0;
      return '${_decimalFormat.format(volumeInM3)} m³';
    } else {
      if (volumeInL >= 1000) {
        return '${_integerFormat.format(volumeInL.round())} L';
      }
      return '${_decimalFormat.format(volumeInL)} L';
    }
  }

  static String unitSymbol({WaterUnit? unit}) {
    final activeUnit = unit ?? globalUnitNotifier.value;
    return activeUnit == WaterUnit.cubicMeters ? 'm³' : 'L';
  }

  static String formatDate(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(isoDate);
      return _dateFormat.format(dateTime);
    } catch (_) {
      return isoDate;
    }
  }

  static String formatDateTime(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(isoDate);
      return _dateTimeFormat.format(dateTime);
    } catch (_) {
      return isoDate;
    }
  }

  static String formatShortDate(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(isoDate);
      return _shortDateFormat.format(dateTime);
    } catch (_) {
      return isoDate;
    }
  }
}
