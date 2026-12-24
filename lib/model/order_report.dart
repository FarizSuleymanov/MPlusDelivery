/// Today's client counts from `LocationPoints/GetOrderReport`
/// (`fn_getOrderReport` sends the status as an Azerbaijani name).
class OrderReport {
  const OrderReport({
    this.waiting = 0,
    this.onTheWay = 0,
    this.atAddress = 0,
    this.delivered = 0,
    this.moved = 0,
  });

  factory OrderReport.fromJson(dynamic json) {
    final counts = <String, int>{};
    if (json is List) {
      for (final e in json) {
        final name = e['name'];
        if (name is String) counts[name] = (e['order'] as num).toInt();
      }
    }
    return OrderReport(
      waiting: counts['Gözləyən'] ?? 0,
      onTheWay: counts['Yolda'] ?? 0,
      atAddress: counts['Ünvanda'] ?? 0,
      delivered: counts['Bitmiş'] ?? 0,
      moved: counts['Ötürülüb'] ?? 0,
    );
  }

  final int waiting;
  final int onTheWay;
  final int atAddress;
  final int delivered;
  final int moved;

  /// Deleted orders are not part of the day's work.
  int get total => waiting + onTheWay + atAddress + delivered + moved;
}
