import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/services/cloudinary_image_uploader.dart';
import '../domain/product_model.dart';

class FirebaseProductRepository {
  FirebaseProductRepository._({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static final FirebaseProductRepository instance =
      FirebaseProductRepository._();

  final FirebaseFirestore _firestore;

  Stream<List<ProductModel>> watchAvailableProducts() => _firestore
      .collection('products')
      .where('status', isEqualTo: 'available')
      .snapshots()
      .map(_decodeProducts);

  Stream<List<ProductModel>> watchSellerProducts(String sellerId) => _firestore
      .collection('products')
      .where('sellerId', isEqualTo: sellerId)
      .snapshots()
      .map(_decodeProducts);

  Stream<bool> watchProductAvailability(String productId) => _firestore
      .collection('products')
      .doc(productId)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.exists && snapshot.data()?['status'] == 'available',
      );

  Future<ProductModel> addProduct(ProductModel product) async {
    final imageUrls = await _resolveImageUrls(product.imageUrls);
    final ref = product.id.isEmpty
        ? _firestore.collection('products').doc()
        : _firestore.collection('products').doc(product.id);
    final saved = _withImagesAndId(product, ref.id, imageUrls);
    await ref.set({
      ..._productData(saved),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return saved;
  }

  Future<ProductModel> updateProduct(ProductModel updatedProduct) async {
    final imageUrls = await _resolveImageUrls(updatedProduct.imageUrls);
    final saved = _withImagesAndId(
      updatedProduct,
      updatedProduct.id,
      imageUrls,
    );
    await _firestore.collection('products').doc(saved.id).set({
      ..._productData(saved),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return saved;
  }

  Future<void> deleteProduct(String productId) =>
      _firestore.collection('products').doc(productId).delete();

  Future<List<String>> _resolveImageUrls(List<String> sources) async {
    if (sources.isEmpty) {
      throw ArgumentError('Produk harus memiliki minimal satu foto.');
    }
    final resolved = <String>[];
    for (final source in sources) {
      final uri = Uri.tryParse(source);
      if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
        resolved.add(source);
      } else {
        resolved.add(await _uploadImage(source));
      }
    }
    return resolved;
  }

  Future<String> _uploadImage(String path) async {
    return CloudinaryImageUploader.instance.uploadFile(path);
  }

  List<ProductModel> _decodeProducts(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final products = snapshot.docs.map((doc) {
      final data = doc.data();
      final createdAt = data['createdAt'];
      return ProductModel.fromMap({
        ...data,
        'id': doc.id,
        'createdAt': createdAt is Timestamp ? createdAt.toDate() : null,
      });
    }).toList();
    products.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
    return products;
  }

  ProductModel _withImagesAndId(
    ProductModel product,
    String id,
    List<String> imageUrls,
  ) => ProductModel(
    id: id,
    sellerId: product.sellerId,
    sellerName: product.sellerName,
    title: product.title,
    description: product.description,
    price: product.price,
    category: product.category,
    condition: product.condition,
    imageUrls: List<String>.unmodifiable(imageUrls),
    status: product.status,
    createdAt: product.createdAt,
  );

  Map<String, dynamic> _productData(ProductModel product) => {
    'productId': product.id,
    'sellerId': product.sellerId,
    'sellerName': product.sellerName,
    'title': product.title,
    'description': product.description,
    'price': product.price,
    'category': product.category,
    'condition': product.condition,
    'imageUrls': product.imageUrls,
    'status': product.status,
  };
}
