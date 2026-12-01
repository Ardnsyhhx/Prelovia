import 'package:cloud_firestore/cloud_firestore.dart';

import '../../product/domain/product_model.dart';

abstract final class OrderStatus {
  static const perluDikirim = 'perlu_dikirim';
  static const dikirim = 'dikirim';
  static const selesai = 'selesai';

  static String label(String status) => switch (status) {
    perluDikirim => 'Perlu Dikirim',
    dikirim => 'Dikirim',
    selesai => 'Selesai',
    _ => 'Status Tidak Diketahui',
  };
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.buyerId,
    required this.sellerId,
    required this.items,
    required this.buyerAddress,
    required this.shippingOption,
    required this.shippingCost,
    required this.paymentMethod,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String buyerId;
  final String sellerId;
  final List<ProductModel> items;
  final String buyerAddress;
  final String shippingOption;
  final int shippingCost;
  final String paymentMethod;
  final int totalAmount;
  final String status;
  final DateTime createdAt;

  factory OrderModel.fromMap(Map<String, dynamic> map) => OrderModel(
    id: map['orderId'] as String? ?? map['id'] as String? ?? '',
    buyerId: map['buyerId'] as String? ?? '',
    sellerId: map['sellerId'] as String? ?? '',
    items: (map['items'] as List<dynamic>? ?? const [])
        .map(
          (item) =>
              ProductModel.fromMap(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false),
    buyerAddress: map['buyerAddress'] as String? ?? '',
    shippingOption: map['shippingOption'] as String? ?? '',
    shippingCost: (map['shippingCost'] as num?)?.toInt() ?? 0,
    paymentMethod: map['paymentMethod'] as String? ?? '',
    totalAmount: (map['totalAmount'] as num?)?.toInt() ?? 0,
    status: map['status'] as String? ?? OrderStatus.perluDikirim,
    createdAt: _dateTimeFrom(map['createdAt']),
  );

  OrderModel copyWith({String? status}) => OrderModel(
    id: id,
    buyerId: buyerId,
    sellerId: sellerId,
    items: items,
    buyerAddress: buyerAddress,
    shippingOption: shippingOption,
    shippingCost: shippingCost,
    paymentMethod: paymentMethod,
    totalAmount: totalAmount,
    status: status ?? this.status,
    createdAt: createdAt,
  );
}

DateTime _dateTimeFrom(Object? value) => switch (value) {
  Timestamp timestamp => timestamp.toDate(),
  DateTime dateTime => dateTime,
  _ => DateTime.now(),
};
