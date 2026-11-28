/// The Revit maths, kept apart from the screen so it is easy to test.
library;

/// Revit per gross used when the app opens.
const double defaultRevitPerGross = 4;

class RevitResult {
  const RevitResult({
    required this.grossWeightG,
    required this.itemWeightKg,
    required this.revitPerGrossG,
    required this.gross,
    required this.revitG,
    required this.time,
  });

  final double grossWeightG;
  final double itemWeightKg;
  final double revitPerGrossG;

  /// Number of gross in the item.
  final double gross;

  /// Revit needed, in grams.
  final double revitG;

  final DateTime time;

  Map<String, Object> toJson() => {
        'grossWeightG': grossWeightG,
        'itemWeightKg': itemWeightKg,
        'revitPerGrossG': revitPerGrossG,
        'gross': gross,
        'revitG': revitG,
        'time': time.toIso8601String(),
      };

  factory RevitResult.fromJson(Map<String, dynamic> j) => RevitResult(
        grossWeightG: (j['grossWeightG'] as num).toDouble(),
        itemWeightKg: (j['itemWeightKg'] as num).toDouble(),
        revitPerGrossG: (j['revitPerGrossG'] as num).toDouble(),
        gross: (j['gross'] as num).toDouble(),
        revitG: (j['revitG'] as num).toDouble(),
        time: DateTime.parse(j['time'] as String),
      );
}

/// gross = item kg × 1000 ÷ gross weight g
/// revit = gross × revit per gross
RevitResult calculateRevit({
  required double grossWeightG,
  required double itemWeightKg,
  required double revitPerGrossG,
  DateTime? time,
}) {
  final gross = itemWeightKg * 1000 / grossWeightG;
  return RevitResult(
    grossWeightG: grossWeightG,
    itemWeightKg: itemWeightKg,
    revitPerGrossG: revitPerGrossG,
    gross: gross,
    revitG: gross * revitPerGrossG,
    time: time ?? DateTime.now(),
  );
}

/// Reads a positive number from a text box. Returns null if it is not one.
double? parsePositive(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  if (v == null || !v.isFinite || v <= 0) return null;
  return v;
}

/// Converts grams to kg and shows exactly 3 decimals, e.g. 847.46 g -> "0.847".
String kg3(double grams) => (grams / 1000).toStringAsFixed(3);

/// Shows a number with up to 2 decimals and no trailing zeros.
String fmt(double v) {
  var s = v.toStringAsFixed(2);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}
