import 'package:flutter/foundation.dart';

/// Tells the driver tabs (Home, Locations, DeliveredPoints) that deliveries changed
/// and their data must be reloaded.
class DeliveryRefresh {
  DeliveryRefresh._();

  static final ValueNotifier<int> tick = ValueNotifier<int>(0);

  static void notifyChanged() => tick.value++;
}
