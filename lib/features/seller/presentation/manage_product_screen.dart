import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/product_constants.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/glass_pill_button.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../auth/data/firebase_auth_repository.dart';
import '../../product/data/firebase_product_repository.dart';
import '../../product/domain/product_model.dart';

class ManageProductScreen extends StatefulWidget {
  const ManageProductScreen({super.key, this.existingProduct});

  final ProductModel? existingProduct;

  @override
  State<ManageProductScreen> createState() => _ManageProductScreenState();
}

class _ManageProductScreenState extends State<ManageProductScreen> {
  static const _categories = ProductConstants.categories;
  static const _conditions = ProductConstants.conditions;
  static const _sampleImages = [
    'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?auto=format&fit=crop&w=700&q=85',
    'https://images.unsplash.com/photo-1512436991641-6745cdb1723f?auto=format&fit=crop&w=700&q=85',
    'https://images.unsplash.com/photo-1523381210434-271e8be1f52b?auto=format&fit=crop&w=700&q=85',
    'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?auto=format&fit=crop&w=700&q=85',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imagePicker = ImagePicker();
  final List<String> _imageSources = [];
  String _category = _categories.first;
  String _condition = _conditions.first;
  bool _isSaving = false;

  bool get _isEditing => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final product = widget.existingProduct;
    if (product == null) return;
    _titleController.text = product.title;
    _priceController.text = product.price.toString();
    _descriptionController.text = product.description;
    _category = _categories.contains(product.category)
        ? product.category
        : _categories.first;
    _condition = _conditions.contains(product.condition)
        ? product.condition
        : _conditions.first;
    _imageSources.addAll(product.imageUrls);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Barang' : 'Jual Barang'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
      ),
      extendBodyBehindAppBar: true,
      body: SkyMeshBackground(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 82, 18, 24),
              children: [
                const Text(
                  'Foto Barang',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Tambahkan beberapa sudut foto agar barang lebih menarik.',
                  style: TextStyle(
                    color: AppColors.primaryStrong,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),
                _imagePickerSection(),
                if (_imageSources.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 7, left: 4),
                    child: Text(
                      'Tambahkan minimal 1 foto barang.',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                const Text(
                  'Detail Barang',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                _textField(
                  controller: _titleController,
                  label: 'Nama Barang',
                  hint: 'Contoh: Kemeja linen biru muda',
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama barang tidak boleh kosong.'
                      : null,
                ),
                const SizedBox(height: 12),
                _textField(
                  controller: _priceController,
                  label: 'Harga (Rp)',
                  hint: 'Contoh: 150000',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    final price = int.tryParse(value ?? '');
                    if (price == null || price <= 0) {
                      return 'Masukkan harga lebih dari 0.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _categoryField(),
                const SizedBox(height: 18),
                const Text(
                  'Kondisi Barang',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final condition in _conditions)
                      ChoiceChip(
                        label: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 285),
                          child: Text(condition, maxLines: 2, softWrap: true),
                        ),
                        selected: condition == _condition,
                        onSelected: (_) =>
                            setState(() => _condition = condition),
                        selectedColor: AppColors.primaryStrong,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: condition == _condition
                              ? Colors.white
                              : AppColors.primaryStrong,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                        showCheckmark: false,
                        side: BorderSide(
                          color: condition == _condition
                              ? AppColors.primaryStrong
                              : AppColors.border,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                _textField(
                  controller: _descriptionController,
                  label: 'Deskripsi Detail',
                  hint:
                      'Ceritakan kondisi, ukuran, atau detail lain barang ini',
                  minLines: 4,
                  maxLines: 7,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Deskripsi barang tidak boleh kosong.'
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isSaving) ...[
                const LinearProgressIndicator(color: AppColors.primaryStrong),
                const SizedBox(height: 8),
                const Text(
                  'Mengunggah foto dan menyimpan barang...',
                  style: TextStyle(
                    color: AppColors.primaryStrong,
                    fontSize: 12,
                  ),
                ),
              ],
              GlassPillButton(
                label: _isEditing ? 'Simpan Perubahan' : 'Simpan Barang',
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _saveProduct,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePickerSection() => SizedBox(
    height: 124,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: _imageSources.length + 1,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, index) {
        if (index == _imageSources.length) return _addPhotoButton();
        final source = _imageSources[index];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: AdaptiveProductImage(source: source),
              ),
            ),
            Positioned(
              top: 5,
              right: 5,
              child: Material(
                color: AppColors.text.withValues(alpha: 0.78),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _imageSources.removeAt(index)),
                  child: const Padding(
                    padding: EdgeInsets.all(5),
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _addPhotoButton() => InkWell(
    onTap: _showAddPhotoOptions,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            color: AppColors.primaryStrong,
            size: 28,
          ),
          SizedBox(height: 7),
          Text(
            '+ Tambah Foto',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.primaryStrong,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _showAddPhotoOptions() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.whiteBlue,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.primaryStrong,
              ),
              title: const Text('Pilih banyak foto dari galeri'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(
                Icons.auto_awesome_outlined,
                color: AppColors.primaryStrong,
              ),
              title: const Text('Tambah Foto Sampel'),
              onTap: () => Navigator.pop(context, 'sample'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'sample') {
      setState(() {
        final sample = _sampleImages.firstWhere(
          (url) => !_imageSources.contains(url),
          orElse: () =>
              _sampleImages[_imageSources.length % _sampleImages.length],
        );
        _imageSources.add(sample);
      });
      return;
    }
    try {
      final images = await _imagePicker.pickMultiImage(imageQuality: 88);
      if (!mounted || images.isEmpty) return;
      setState(() {
        for (final image in images) {
          if (!_imageSources.contains(image.path)) {
            _imageSources.add(image.path);
          }
        }
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: 'Foto tidak dapat dipilih',
        message: error.message ?? error.code,
        type: GlassAlertType.error,
      );
    }
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int minLines = 1,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    minLines: minLines,
    maxLines: maxLines,
    style: const TextStyle(color: AppColors.text, fontSize: 13),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.border.withValues(alpha: 0.45)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.primaryStrong,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    ),
  );

  Widget _categoryField() => DropdownButtonFormField<String>(
    initialValue: _category,
    decoration: InputDecoration(
      labelText: 'Kategori',
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.border.withValues(alpha: 0.45)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.primaryStrong,
          width: 1.5,
        ),
      ),
    ),
    items: [
      for (final category in _categories)
        DropdownMenuItem(value: category, child: Text(category)),
    ],
    onChanged: (value) =>
        setState(() => _category = value ?? _categories.first),
  );

  Future<void> _saveProduct() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _imageSources.isEmpty) {
      if (_imageSources.isEmpty) setState(() {});
      return;
    }
    setState(() => _isSaving = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw StateError('Silakan login kembali.');
      final existing = widget.existingProduct;
      final profile = await FirebaseAuthRepository.instance.getUserProfile(
        user.uid,
      );
      final sellerName = (profile['name'] as String?)?.trim();
      final product = ProductModel(
        id: existing?.id ?? '',
        sellerId: existing?.sellerId ?? user.uid,
        sellerName:
            existing?.sellerName ??
            ((sellerName?.isNotEmpty ?? false)
                ? sellerName!
                : user.displayName ?? 'Prelovers'),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        price: int.parse(_priceController.text),
        category: _category,
        condition: _condition,
        imageUrls: List<String>.unmodifiable(_imageSources),
        status: existing?.status ?? 'available',
      );
      if (existing == null) {
        await FirebaseProductRepository.instance.addProduct(product);
      } else {
        await FirebaseProductRepository.instance.updateProduct(product);
      }
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: _isEditing
            ? 'Perubahan tersimpan'
            : 'Barang berhasil ditambahkan',
        message: _isEditing
            ? 'Informasi produk berhasil diperbarui.'
            : 'Barangmu sekarang tampil di katalog Prelovia.',
        type: GlassAlertType.success,
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        GlassAlert.show(
          context,
          title: 'Barang gagal disimpan',
          message: '$error',
          type: GlassAlertType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
