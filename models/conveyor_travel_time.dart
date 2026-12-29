/// Estimates travel time at a constant, currently measured conveyor speed.
class ConveyorTravelTime {
  const ConveyorTravelTime._();

  static double? parseDistance(String input) {
    final text = input.trim();
    if (!RegExp(r'^(?:\d+(?:[.,]\d*)?|[.,]\d+)$').hasMatch(text)) {
      return null;
    }
    final distance = double.tryParse(text.replaceAll(',', '.'));
    return distance != null && distance.isFinite && distance > 0
        ? distance
        : null;
  }

  static double? milliseconds(double? distanceMm, double? speedMmS) {
    if (distanceMm == null ||
        speedMmS == null ||
        !distanceMm.isFinite ||
        !speedMmS.isFinite ||
        distanceMm <= 0 ||
        speedMmS <= 0) {
      return null;
    }
    final result = distanceMm / speedMmS * 1000;
    return result.isFinite ? result : null;
  }
}
