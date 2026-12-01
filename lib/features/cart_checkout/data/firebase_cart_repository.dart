import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../product/domain/product_model.dart';

class FirebaseCartRepository {
  FirebaseCartRepository._({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  static final instance = FirebaseCartRepository._();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String? get _activeUid => _auth.currentUser?.uid;

  Stream<List<ProductModel>> watchUserCart(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('cart')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromMap({...doc.data(), 'id': doc.id}))
            .toList(growable: false),
      );

  Future<bool> addToCart(ProductModel product) async {
    final uid = _activeUid;
    if (uid == null) {
      throw StateError('Silakan login untuk menyimpan keranjang.');
    }
    final ref = _cart(uid).doc(product.id);
    final existing = await ref.get();
    if (existing.exists) {
      return false;
    }
    await ref.set({
      ...product.toMap(),
      'addedAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  Future<void> removeFromCart(String productId) async {
    final uid = _activeUid;
    if (uid == null) {
      throw StateError('Silakan login untuk mengubah keranjang.');
    }
    await _cart(uid).doc(productId).delete();
  }

  Future<void> clearPurchasedItems(String uid, List<String> productIds) async {
    if (productIds.isEmpty) return;
    final collection = _cart(uid);
    for (var start = 0; start < productIds.length; start += 450) {
      final end = (start + 450).clamp(0, productIds.length);
      final batch = _firestore.batch();
      for (final productId in productIds.sublist(start, end)) {
        batch.delete(collection.doc(productId));
      }
      await batch.commit();
    }
  }

  CollectionReference<Map<String, dynamic>> _cart(String uid) =>
      _firestore.collection('users').doc(uid).collection('cart');
}
