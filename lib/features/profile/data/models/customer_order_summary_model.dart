import '../../domain/entities/customer_order_summary_entity.dart';

class CustomerOrderSummaryModel extends CustomerOrderSummaryEntity {
  const CustomerOrderSummaryModel({
    required super.id,
    required super.orderNumber,
    required super.totalAmount,
    required super.status,
    super.createdAt,
    super.courier,
    super.trackingNumber,
    super.itemsCount,
    super.itemName,
  });

  factory CustomerOrderSummaryModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    if (json['created_at'] != null) {
      parsedDate = DateTime.tryParse(json['created_at'].toString());
    }

    final rawTotal = json['total_amount'] ?? json['grand_total'] ?? json['total'] ?? 0;
    final total = rawTotal is num ? rawTotal.toDouble() : double.tryParse(rawTotal.toString()) ?? 0.0;

    final items = [
      for (final key in const ['package_items', 'variant_items', 'items'])
        ...(json[key] as List<dynamic>? ?? const []).whereType<Map<String, dynamic>>(),
    ];
    final quantity = items.fold<int>(0, (sum, e) => sum + ((e['qty'] as num?)?.toInt() ?? 1));
    final first = items.isEmpty ? null : items.first;
    final name = first?['package_name'] ?? first?['parent_name'] ?? first?['variant_name'];

    final awb = (json['awb_number'] ?? json['tracking_number'])?.toString() ?? '';
    final status = (json['status'] ?? 'pending').toString();
    // The order status lags behind the courier: a waybill means it was handed over.
    const finished = {'delivered', 'completed', 'cancelled', 'refunded'};

    return CustomerOrderSummaryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      orderNumber: (json['order_number'] ?? json['invoice_number'] ?? 'ORD-000').toString(),
      totalAmount: total,
      status: awb.isNotEmpty && !finished.contains(status) ? 'shipped' : status,
      createdAt: parsedDate,
      courier: (json['courier_name'] ?? json['courier_code'] ?? json['courier'])?.toString(),
      trackingNumber: awb.isEmpty ? null : awb,
      itemsCount: (json['items_count'] as num?)?.toInt() ?? (quantity > 0 ? quantity : 1),
      itemName: name?.toString(),
    );
  }
}
