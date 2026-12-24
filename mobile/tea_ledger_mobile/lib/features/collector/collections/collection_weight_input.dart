class CollectionWeightInput {
  const CollectionWeightInput({
    required this.grossWeight,
    required this.waterReduction,
    required this.bagWeight,
    required this.otherReduction,
  });

  final double grossWeight;
  final double waterReduction;
  final double bagWeight;
  final double otherReduction;

  double get totalReduction => waterReduction + bagWeight + otherReduction;

  double get finalWeight =>
      ((grossWeight - totalReduction) * 1000).roundToDouble() / 1000;

  String? validate() {
    final values = [grossWeight, waterReduction, bagWeight, otherReduction];

    if (values.any((value) => !value.isFinite)) {
      return 'Enter valid weight values.';
    }

    if (grossWeight <= 0) {
      return 'Gross weight must be greater than zero.';
    }

    if (values.any((value) => value < 0)) {
      return 'Weight values cannot be negative.';
    }

    if (values.any((value) => value > 1000000)) {
      return 'Weight exceeds the permitted limit.';
    }

    if (totalReduction >= grossWeight) {
      return 'Final weight must be greater than zero.';
    }

    if (finalWeight <= 0) {
      return 'Final weight is too small.';
    }

    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'grossWeight': grossWeight,
      'waterReduction': waterReduction,
      'bagWeight': bagWeight,
      'otherReduction': otherReduction,
    };
  }
}
