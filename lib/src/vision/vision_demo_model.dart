import 'dart:math' as math;

/// Local values used only by the on-stage visual analysis demonstration.
class VisionDemoModel {
  const VisionDemoModel({
    this.peopleInStore = 3,
    this.onlineOrders = 2,
    this.minutesPerOrder = 2.5,
    this.demoWaitMinutes = 2,
  });

  final int peopleInStore;
  final int onlineOrders;
  final double minutesPerOrder;

  /// Presentation preset; cleared when the order inputs are manually changed.
  final int? demoWaitMinutes;

  VisionDemoModel copyWith({
    int? peopleInStore,
    int? onlineOrders,
    double? minutesPerOrder,
  }) => VisionDemoModel(
    peopleInStore: peopleInStore ?? this.peopleInStore,
    onlineOrders: onlineOrders ?? this.onlineOrders,
    minutesPerOrder: minutesPerOrder ?? this.minutesPerOrder,
    demoWaitMinutes: onlineOrders != null || minutesPerOrder != null
        ? null
        : demoWaitMinutes,
  );

  /// Scenario only: pending online orders plus one new order, one work station.
  /// Store occupancy is deliberately excluded: a person is not an order.
  double get onlineScenarioMinutes => (onlineOrders + 1) * minutesPerOrder;

  int get roundedScenarioMinutes => math.max(1, onlineScenarioMinutes.round());

  int get displayedWaitMinutes => demoWaitMinutes ?? roundedScenarioMinutes;
}
