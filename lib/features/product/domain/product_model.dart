class ProductModel {
  const ProductModel({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.title,
    required this.description,
    required this.price,
    required this.category,
    required this.condition,
    required this.imageUrls,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String sellerId;
  final String sellerName;
  final String title;
  final String description;
  final int price;
  final String category;
  final String condition;
  final List<String> imageUrls;
  final String status;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'sellerId': sellerId,
    'sellerName': sellerName,
    'title': title,
    'description': description,
    'price': price,
    'category': category,
    'condition': condition,
    'imageUrls': imageUrls,
    'status': status,
    if (createdAt != null) 'createdAt': createdAt,
  };

  factory ProductModel.fromMap(Map<String, dynamic> map) => ProductModel(
    id: map['id'] as String? ?? '',
    sellerId: map['sellerId'] as String? ?? '',
    sellerName: map['sellerName'] as String? ?? '',
    title: map['title'] as String? ?? '',
    description: map['description'] as String? ?? '',
    price: (map['price'] as num?)?.toInt() ?? 0,
    category: map['category'] as String? ?? 'Fashion',
    condition: map['condition'] as String? ?? 'Good Condition',
    imageUrls: (map['imageUrls'] as List<dynamic>? ?? const []).cast<String>(),
    status: map['status'] as String? ?? 'available',
    createdAt: map['createdAt'] is DateTime
        ? map['createdAt'] as DateTime
        : null,
  );
}

const dummyProducts = <ProductModel>[
  ProductModel(
    id: 'pre-001',
    sellerId: 'seller-01',
    sellerName: 'Nadia Putri',
    title: 'Kemeja linen biru muda',
    description:
        'Kemeja linen adem untuk tampilan santai. Baru dipakai beberapa kali.',
    price: 125000,
    category: 'Fashion',
    condition: 'Like New',
    imageUrls: [
      'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?auto=format&fit=crop&w=700&q=85',
      'https://images.unsplash.com/photo-1512436991641-6745cdb1723f?auto=format&fit=crop&w=700&q=85',
    ],
    status: 'available',
  ),
  ProductModel(
    id: 'pre-002',
    sellerId: 'seller-02',
    sellerName: 'Raka Pratama',
    title: 'Sneakers klasik putih',
    description:
        'Sneakers kasual nyaman, warna putih gading, sol masih sangat baik.',
    price: 285000,
    category: 'Sepatu',
    condition: '95% Mulus',
    imageUrls: [
      'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=700&q=85',
      'https://images.unsplash.com/photo-1552346154-21d32810aba3?auto=format&fit=crop&w=700&q=85',
    ],
    status: 'available',
  ),
  ProductModel(
    id: 'pre-003',
    sellerId: 'seller-03',
    sellerName: 'Alya Rahma',
    title: 'Tas bahu kulit cokelat',
    description:
        'Tas bahu minimalis dengan ruang utama luas dan tali yang dapat diatur.',
    price: 310000,
    category: 'Tas',
    condition: 'Good Condition',
    imageUrls: [
      'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?auto=format&fit=crop&w=700&q=85',
      'https://images.unsplash.com/photo-1584917865442-de89df76afd3?auto=format&fit=crop&w=700&q=85',
    ],
    status: 'available',
  ),
  ProductModel(
    id: 'pre-004',
    sellerId: 'seller-04',
    sellerName: 'Dimas Akbar',
    title: 'Laptop ultrabook 13 inci',
    description:
        'Ultrabook ringan untuk belajar dan kerja. Fungsi utama berjalan normal.',
    price: 4250000,
    category: 'Elektronik',
    condition: '95% Mulus',
    imageUrls: [
      'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?auto=format&fit=crop&w=700&q=85',
      'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=700&q=85',
    ],
    status: 'available',
  ),
  ProductModel(
    id: 'pre-005',
    sellerId: 'seller-05',
    sellerName: 'Mira Santoso',
    title: 'Jam tangan minimalis',
    description: 'Jam tangan analog bergaya minimalis, baterai baru diganti.',
    price: 195000,
    category: 'Fashion',
    condition: 'Like New',
    imageUrls: [
      'https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=700&q=85',
      'https://images.unsplash.com/photo-1524592094714-0f0654e20314?auto=format&fit=crop&w=700&q=85',
    ],
    status: 'available',
  ),
  ProductModel(
    id: 'pre-006',
    sellerId: 'seller-06',
    sellerName: 'Fajar Nugraha',
    title: 'Ransel kanvas harian',
    description:
        'Ransel kanvas yang kokoh, cocok untuk kuliah atau perjalanan singkat.',
    price: 175000,
    category: 'Tas',
    condition: 'Good Condition',
    imageUrls: [
      'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?auto=format&fit=crop&w=700&q=85',
      'https://images.unsplash.com/photo-1622560480654-d96214fdc887?auto=format&fit=crop&w=700&q=85',
    ],
    status: 'available',
  ),
  ProductModel(
    id: 'pre-007',
    sellerId: 'seller-07',
    sellerName: 'Keisha Ananda',
    title: 'Novel klasik koleksi lengkap',
    description:
        'Paket novel klasik terawat, halaman utuh dan tidak ada coretan.',
    price: 90000,
    category: 'Buku & Hobi',
    condition: '95% Mulus',
    imageUrls: [
      'https://images.unsplash.com/photo-1512820790803-83ca734da794?auto=format&fit=crop&w=700&q=85',
      'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&w=700&q=85',
    ],
    status: 'available',
  ),
  ProductModel(
    id: 'pre-008',
    sellerId: 'seller-08',
    sellerName: 'Bima Saputra',
    title: 'Jaket denim vintage',
    description:
        'Jaket denim dengan potongan klasik dan warna wash yang natural.',
    price: 240000,
    category: 'Fashion',
    condition: 'Good Condition',
    imageUrls: [
      'https://images.unsplash.com/photo-1523381210434-271e8be1f52b?auto=format&fit=crop&w=700&q=85',
      'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?auto=format&fit=crop&w=700&q=85',
    ],
    status: 'available',
  ),
];
