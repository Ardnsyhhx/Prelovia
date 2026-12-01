import 'package:cloud_firestore/cloud_firestore.dart';

import '../../product/domain/product_model.dart';
import 'firebase_cart_repository.dart';
import '../domain/order_model.dart';

class FirebaseOrderRepository {
  FirebaseOrderRepository._({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static final FirebaseOrderRepository instance = FirebaseOrderRepository._();

  final FirebaseFirestore _firestore;

  Stream<List<OrderModel>> watchBuyerOrders(String buyerId) => _watchOrders(
    _firestore.collection('orders').where('buyerId', isEqualTo: buyerId),
  );

  Stream<List<OrderModel>> watchSellerOrders(String sellerId) => _watchOrders(
    _firestore.collection('orders').where('sellerId', isEqualTo: sellerId),
  );

  Future<List<OrderModel>> createOrder({
    required String buyerId,
    required List<ProductModel> items,
    required String buyerAddress,
    required String shippingOption,
    required int shippingCost,
    required String paymentMethod,
    required int totalAmount,
    bool isFromCart = false,
  }) async {
    if (items.isEmpty) throw ArgumentError('Checkout tidak memiliki barang.');
    if (buyerAddress.trim().isEmpty) {
      throw ArgumentError('Alamat pengiriman wajib diisi.');
    }
    final expectedTotal =
        items.fold<int>(0, (subtotal, item) => subtotal + item.price) +
        shippingCost;
    if (expectedTotal != totalAmount) {
      throw StateError(
        'Total checkout berubah. Periksa kembali ringkasan pembayaran.',
      );
    }

    final itemsBySeller = <String, List<ProductModel>>{};
    for (final item in items) {
      if (item.sellerId.isEmpty) {
        throw StateError('Produk “${item.title}” belum memiliki sellerId.');
      }
      if (item.sellerId == buyerId) {
        throw StateError('Produk milik akun sendiri tidak dapat dibeli.');
      }
      itemsBySeller.putIfAbsent(item.sellerId, () => []).add(item);
    }

    // Read all inventory before preparing one batch so status checks and order
    // writes use the same current snapshot as closely as Firestore batches allow.
    for (final item in items) {
      final snapshot = await _firestore
          .collection('products')
          .doc(item.id)
          .get();
      final data = snapshot.data();
      if (!snapshot.exists || data == null || data['status'] != 'available') {
        throw StateError('Maaf, salah satu produk baru saja terjual');
      }
      if (data['sellerId'] != item.sellerId) {
        throw StateError(
          'Data penjual untuk “${item.title}” berubah. Muat ulang katalog.',
        );
      }
    }

    final batch = _firestore.batch();
    final sellers = itemsBySeller.entries.toList(growable: false);
    final baseShippingCost = shippingCost ~/ sellers.length;
    var distributedShipping = 0;
    final createdOrders = <OrderModel>[];

    for (var index = 0; index < sellers.length; index++) {
      final entry = sellers[index];
      final sellerShippingCost = index == sellers.length - 1
          ? shippingCost - distributedShipping
          : baseShippingCost;
      distributedShipping += sellerShippingCost;
      final sellerSubtotal = entry.value.fold<int>(
        0,
        (subtotal, product) => subtotal + product.price,
      );
      final sellerTotal = sellerSubtotal + sellerShippingCost;
      final orderRef = _firestore.collection('orders').doc();
      final order = OrderModel(
        id: orderRef.id,
        buyerId: buyerId,
        sellerId: entry.key,
        items: List<ProductModel>.unmodifiable(entry.value),
        buyerAddress: buyerAddress.trim(),
        shippingOption: shippingOption,
        shippingCost: sellerShippingCost,
        paymentMethod: paymentMethod,
        totalAmount: sellerTotal,
        status: OrderStatus.perluDikirim,
        createdAt: DateTime.now(),
      );
      batch.set(orderRef, {
        'orderId': order.id,
        'buyerId': buyerId,
        'sellerId': entry.key,
        'items': entry.value.map(_productMap).toList(growable: false),
        'buyerAddress': order.buyerAddress,
        'shippingOption': shippingOption,
        'shippingCost': sellerShippingCost,
        'paymentMethod': paymentMethod,
        'totalAmount': sellerTotal,
        'status': OrderStatus.perluDikirim,
        'createdAt': FieldValue.serverTimestamp(),
      });
      for (final product in entry.value) {
        batch.update(_firestore.collection('products').doc(product.id), {
          'status': 'sold',
          'soldAt': FieldValue.serverTimestamp(),
        });
      }
      createdOrders.add(order);
    }

    batch.set(_firestore.collection('users').doc(buyerId), {
      'address': buyerAddress.trim(),
    }, SetOptions(merge: true));
    if (isFromCart) {
      final cart = _firestore
          .collection('users')
          .doc(buyerId)
          .collection('cart');
      for (final productId in items.map((item) => item.id).toSet()) {
        batch.delete(cart.doc(productId));
      }
    }
    await batch.commit();
    if (isFromCart) {
      try {
        await FirebaseCartRepository.instance.clearPurchasedItems(
          buyerId,
          items.map((item) => item.id).toList(growable: false),
        );
      } catch (_) {
        // Cart removals already committed atomically with the order batch.
      }
    }
    return createdOrders;
  }

  Future<void> markAsShipped(String orderId) async {
    final ref = _firestore.collection('orders').doc(orderId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw StateError('Pesanan tidak ditemukan.');
      if (snapshot.data()?['status'] != OrderStatus.perluDikirim) {
        throw StateError('Pesanan ini sudah diproses.');
      }
      transaction.update(ref, {
        'status': OrderStatus.dikirim,
        'shippedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> confirmOrderReceived(
    String orderId,
    String sellerId,
    int totalAmount,
  ) async {
    final orderRef = _firestore.collection('orders').doc(orderId);
    final sellerRef = _firestore.collection('users').doc(sellerId);
    await _firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderRef);
      if (!orderSnapshot.exists) throw StateError('Pesanan tidak ditemukan.');
      final order = orderSnapshot.data()!;
      if (order['status'] == OrderStatus.selesai) return;
      if (order['status'] != OrderStatus.dikirim) {
        throw StateError('Pesanan belum diserahkan ke jasa pengiriman.');
      }
      if (order['sellerId'] != sellerId) {
        throw StateError('Pesanan ini bukan milik penjual yang sedang masuk.');
      }
      final storedTotal = (order['totalAmount'] as num?)?.toInt() ?? 0;
      if (storedTotal != totalAmount) {
        throw StateError('Total pesanan berubah. Muat ulang riwayat pesanan.');
      }
      await transaction.get(sellerRef);
      transaction.update(orderRef, {
        'status': OrderStatus.selesai,
        'completedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(sellerRef, {
        'sellerBalance': FieldValue.increment(storedTotal),
      }, SetOptions(merge: true));
    });
  }

  Stream<List<OrderModel>> _watchOrders(Query<Map<String, dynamic>> query) =>
      query.snapshots().map((snapshot) {
        final orders = snapshot.docs
            .map(
              (doc) => OrderModel.fromMap({...doc.data(), 'orderId': doc.id}),
            )
            .toList();
        orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return orders;
      });

  Map<String, dynamic> _productMap(ProductModel product) => {
    'productId': product.id,
    'sellerId': product.sellerId,
    'sellerName': product.sellerName,
    'title': product.title,
    'description': product.description,
    'price': product.price,
    'category': product.category,
    'condition': product.condition,
    'imageUrls': product.imageUrls,
    'status': 'sold',
  };
}
