// lib/utils/math_calculator.dart
import 'dart:math' as math;

class MathCalculator {
  /// Calculate final oil volume with meniscus correction
  ///
  /// [tubeDiameter] - Inner diameter of tube in mm
  /// [oilHeight] - Height of oil layer in mm
  /// [meniscusFactor] - Curvature factor (-1.0 = concave, 1.0 = convex)
  static double calculateFinalVolume({
    required double tubeDiameter,
    required double oilHeight,
    required double meniscusFactor,
  }) {
    final radius = tubeDiameter / 2;

    // Base cylinder volume: V = π * r² * h
    final baseVolume = math.pi * math.pow(radius, 2) * oilHeight;

    // Meniscus correction (spherical cap approximation)
    double meniscusCorrection = 0.0;

    if (meniscusFactor.abs() > 0.01) {
      // Cap height proportional to curve factor
      final capHeight = (meniscusFactor.abs() * radius * 0.3).clamp(
        0.0,
        radius,
      );

      // Spherical cap volume: V = (1/6) * π * h * (3r² + h²)
      final capVolume =
          (1 / 6) *
          math.pi *
          capHeight *
          (3 * math.pow(radius, 2) + math.pow(capHeight, 2));

      // If convex (positive), subtract; if concave (negative), add
      meniscusCorrection = meniscusFactor > 0 ? -capVolume : capVolume;
    }

    // Convert mm³ to mL (1 mL = 1000 mm³)
    final finalVolume = (baseVolume + meniscusCorrection) / 1000;

    return finalVolume;
  }

  /// Convert RGB to HSV color space
  static Map<String, double> rgbToHsv(int r, int g, int b) {
    final rNorm = r / 255.0;
    final gNorm = g / 255.0;
    final bNorm = b / 255.0;

    final max = [rNorm, gNorm, bNorm].reduce(math.max);
    final min = [rNorm, gNorm, bNorm].reduce(math.min);
    final delta = max - min;

    double hue = 0;
    if (delta != 0) {
      if (max == rNorm) {
        hue = 60 * (((gNorm - bNorm) / delta) % 6);
      } else if (max == gNorm) {
        hue = 60 * (((bNorm - rNorm) / delta) + 2);
      } else {
        hue = 60 * (((rNorm - gNorm) / delta) + 4);
      }
    }

    final saturation = max == 0 ? 0 : delta / max;
    final value = max;

    return {'h': hue, 's': saturation * 100, 'v': value * 100};
  }

  /// Convert RGB to Lab color space (simplified)
  static Map<String, double> rgbToLab(int r, int g, int b) {
    // Convert RGB to XYZ
    var rNorm = r / 255.0;
    var gNorm = g / 255.0;
    var bNorm = b / 255.0;

    // Apply gamma correction
    rNorm = rNorm > 0.04045
        ? math.pow((rNorm + 0.055) / 1.055, 2.4).toDouble()
        : rNorm / 12.92;
    gNorm = gNorm > 0.04045
        ? math.pow((gNorm + 0.055) / 1.055, 2.4).toDouble()
        : gNorm / 12.92;
    bNorm = bNorm > 0.04045
        ? math.pow((bNorm + 0.055) / 1.055, 2.4).toDouble()
        : bNorm / 12.92;

    // XYZ conversion
    var x = rNorm * 0.4124 + gNorm * 0.3576 + bNorm * 0.1805;
    var y = rNorm * 0.2126 + gNorm * 0.7152 + bNorm * 0.0722;
    var z = rNorm * 0.0193 + gNorm * 0.1192 + bNorm * 0.9505;

    // Normalize for D65 illuminant
    x = x / 0.95047;
    y = y / 1.00000;
    z = z / 1.08883;

    // Convert XYZ to Lab
    x = x > 0.008856 ? math.pow(x, 1 / 3).toDouble() : (7.787 * x) + (16 / 116);
    y = y > 0.008856 ? math.pow(y, 1 / 3).toDouble() : (7.787 * y) + (16 / 116);
    z = z > 0.008856 ? math.pow(z, 1 / 3).toDouble() : (7.787 * z) + (16 / 116);

    final l = (116 * y) - 16;
    final a = 500 * (x - y);
    final bLab = 200 * (y - z);

    return {'L': l, 'a': a, 'b': bLab};
  }

  /// Determine interface quality based on curve factor
  static String getInterfaceQuality(double curveFactor) {
    if (curveFactor.abs() < 0.2) {
      return 'Sharp - Well-defined interface';
    } else if (curveFactor.abs() < 0.5) {
      return 'Moderate - Clear separation';
    } else {
      return 'Flat - Significant meniscus';
    }
  }
}
