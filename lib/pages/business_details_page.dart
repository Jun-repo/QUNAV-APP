// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_pull_to_refresh/liquid_pull_to_refresh.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';

class BusinessDetailsPage extends StatefulWidget {
  final String businessId;

  const BusinessDetailsPage({super.key, required this.businessId});

  @override
  State<BusinessDetailsPage> createState() => _BusinessDetailsPageState();
}

class _BusinessDetailsPageState extends State<BusinessDetailsPage>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  final _picker = ImagePicker();
  Map<String, dynamic>? _business;
  bool _isLoading = true;
  bool _isOwner = false;
  File? _newLogo;
  File? _newCover;
  List<File> _newGallery = [];
  List<String> _galleryUrls = [];
  double? _averageRating;
  int _reviewCount = 0;
  List<Map<String, dynamic>> _productsServices = [];
  late TabController _tabController;
  final Set<int> _selectedIndices = {}; // Track selected image indices
  bool _isSelectionMode = false; // Track selection mode
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _fetchBusiness();
    _fetchReviews();
    _fetchProductsServices();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchBusiness() async {
    try {
      final response = await _supabase
          .from('businesses')
          .select()
          .eq('id', widget.businessId)
          .single();

      setState(() {
        _business = response;
        _isOwner = _supabase.auth.currentUser?.id == _business?['user_id'];
        _galleryUrls = List<String>.from(_business?['gallery_urls'] ?? []);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error fetching business: $e')));
    }
  }

  Future<void> _fetchReviews() async {
    try {
      final response = await _supabase
          .from('reviews')
          .select()
          .eq('business_id', widget.businessId);

      if (response.isNotEmpty) {
        final ratings = response.map((r) => r['rating'] as int).toList();
        setState(() {
          _averageRating = ratings.reduce((a, b) => a + b) / ratings.length;
          _reviewCount = ratings.length;
        });
      } else {
        setState(() {
          _averageRating = null;
          _reviewCount = 0;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error fetching reviews: $e')));
    }
  }

  Future<void> _fetchProductsServices() async {
    try {
      final response = await _supabase
          .from('products_services')
          .select()
          .eq('business_id', widget.businessId);

      setState(() {
        _productsServices = response
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching products/services: $e')),
      );
    }
  }

  Future<void> _launchUrl(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.parse(url.startsWith('http') ? url : 'https://$url');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not launch $url')));
    }
  }

  Future<void> _handleRefresh() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _fetchBusiness(),
      _fetchReviews(),
      _fetchProductsServices(),
    ]);
    setState(() => _isLoading = false);
  }

  Future<void> _pickImage(bool isLogo) async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        if (isLogo) {
          _newLogo = File(image.path);
        } else {
          _newCover = File(image.path);
        }
      });
      await _updateImages();
    }
  }

  Future<void> _pickGalleryImages() async {
    final images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _newGallery = images.map((image) => File(image.path)).toList();
      });
      await _updateImages();
    }
  }

  Future<void> _updateImages() async {
    if (!_isOwner) return;
    setState(() => _isLoading = true);
    try {
      final userId = _supabase.auth.currentUser!.id;
      String? logoUrl, coverUrl;
      List<String> galleryUrls = [..._galleryUrls];

      if (_newLogo != null) {
        final logoPath =
            'businesses/$userId/logo_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await _supabase.storage
            .from('businessimages')
            .upload(logoPath, _newLogo!);
        logoUrl = _supabase.storage
            .from('businessimages')
            .getPublicUrl(logoPath);
      }

      if (_newCover != null) {
        final coverPath =
            'businesses/$userId/cover_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await _supabase.storage
            .from('businessimages')
            .upload(coverPath, _newCover!);
        coverUrl = _supabase.storage
            .from('businessimages')
            .getPublicUrl(coverPath);
      }

      for (var image in _newGallery) {
        final galleryPath =
            'businesses/$userId/gallery_${DateTime.now().millisecondsSinceEpoch}_${_newGallery.indexOf(image)}.jpg';
        await _supabase.storage
            .from('businessimages')
            .upload(galleryPath, image);
        galleryUrls.add(
          _supabase.storage.from('businessimages').getPublicUrl(galleryPath),
        );
      }

      await _supabase
          .from('businesses')
          .update({
            if (logoUrl != null) 'logo_url': logoUrl,
            if (coverUrl != null) 'cover_url': coverUrl,
            if (_newGallery.isNotEmpty) 'gallery_urls': galleryUrls,
          })
          .eq('id', widget.businessId);

      setState(() {
        _newLogo = null;
        _newCover = null;
        _newGallery.clear();
      });
      await _fetchBusiness();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error updating images: $e')));
      setState(() => _isLoading = false);
    }
  }

  Future<void> _removeGalleryImages(List<int> indices) async {
    if (!_isOwner) return;
    setState(() {
      _isLoading = true;
      // Remove images at the specified indices in descending order to avoid index shifting
      final sortedIndices = indices.toList()..sort((a, b) => b.compareTo(a));
      for (var index in sortedIndices) {
        _galleryUrls.removeAt(index);
      }
      _selectedIndices.clear();
      _isSelectionMode = false;
    });
    try {
      await _supabase
          .from('businesses')
          .update({'gallery_urls': _galleryUrls})
          .eq('id', widget.businessId);
      await _fetchBusiness();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error removing images: $e')));
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addProductService() async {
    if (!_isOwner) return;
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    List<File> selectedImages = [];

    Future<void> pickImages() async {
      final images = await _picker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() {
          selectedImages = images.map((image) => File(image.path)).toList();
        });
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Product/Service',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: priceController,
                decoration: const InputDecoration(labelText: 'Price'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: pickImages,
                child: const Text('Add Images'),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: selectedImages
                    .map(
                      (image) => SizedBox(
                        width: 50,
                        height: 50,
                        child: Image.file(image, fit: BoxFit.cover),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      if (nameController.text.isNotEmpty &&
                          priceController.text.isNotEmpty) {
                        try {
                          final userId = _supabase.auth.currentUser!.id;
                          List<String> imageUrls = [];
                          for (var image in selectedImages) {
                            final imagePath =
                                'products/$userId/${DateTime.now().millisecondsSinceEpoch}_${selectedImages.indexOf(image)}.jpg';
                            await _supabase.storage
                                .from('businessimages')
                                .upload(imagePath, image);
                            imageUrls.add(
                              _supabase.storage
                                  .from('businessimages')
                                  .getPublicUrl(imagePath),
                            );
                          }

                          await _supabase.from('products_services').insert({
                            'business_id': widget.businessId,
                            'name': nameController.text,
                            'price': double.parse(priceController.text),
                            'type': _tabController.index == 0
                                ? 'product'
                                : 'service', // Set type based on tab
                            'image_urls': imageUrls,
                          });
                          Navigator.pop(context);
                          await _fetchProductsServices();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Product/Service added'),
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error adding product/service: $e'),
                            ),
                          );
                        }
                      }
                    },
                    child: const Text('Add'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageWithEditOption({
    required Widget image,
    required VoidCallback? onEdit,
  }) {
    return Stack(
      children: [
        image,
        if (_isOwner && onEdit != null)
          Positioned(
            bottom: 8,
            right: 8,
            child: FloatingActionButton(
              onPressed: onEdit,
              backgroundColor: Colors.white.withOpacity(0.9),
              mini: true,
              child: const Icon(Icons.edit, size: 18, color: Colors.black87),
            ),
          ),
      ],
    );
  }

  Widget _buildBusinessInfoCard() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImageWithEditOption(
              image: _business!['logo_url'] != null
                  ? CircleAvatar(
                      radius: 40,
                      backgroundImage: NetworkImage(_business!['logo_url']),
                    )
                  : const CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.grey,
                      child: Icon(
                        Icons.business,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
              onEdit: () => _pickImage(true),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _business!['name'] ?? 'Unknown Business',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _business!['category'] ?? 'No Category',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[700],
                      fontSize: 16,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Row(
                              children: List.generate(
                                5,
                                (index) => Icon(
                                  index < (_averageRating?.round() ?? 0)
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: Colors.amber,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              (_averageRating ?? 0.0).toStringAsFixed(1),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Colors.grey[700],
                                    fontSize: 14,
                                  ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            '($_reviewCount reviews)',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Colors.grey[700],
                                  fontSize: 14,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGallerySection() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Gallery',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                Row(
                  children: [
                    if (_isOwner &&
                        (_isSelectionMode || _selectedIndices.isNotEmpty))
                      IconButton(
                        icon: const Icon(
                          Icons.delete,
                          size: 24,
                          color: Colors.red,
                        ),
                        onPressed: () =>
                            _removeGalleryImages(_selectedIndices.toList()),
                      ),
                    if (_isOwner)
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline, size: 24),
                        onPressed: _pickGalleryImages,
                        color: Theme.of(context).primaryColor,
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height:
                  MediaQuery.of(context).size.height *
                  0.5, // Constrain height to half screen
              child: MasonryGridView.builder(
                scrollDirection: Axis.vertical,
                gridDelegate:
                    const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                    ),
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
                itemCount: _galleryUrls.length,
                itemBuilder: (context, index) {
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final maxWidth = (constraints.maxWidth - 2) / 1;
                      return GestureDetector(
                        onLongPress: _isOwner
                            ? () {
                                setState(() {
                                  _isSelectionMode = true;
                                  if (_selectedIndices.contains(index)) {
                                    _selectedIndices.remove(index);
                                    if (_selectedIndices.isEmpty) {
                                      _isSelectionMode = false;
                                    }
                                  } else {
                                    _selectedIndices.add(index);
                                  }
                                });
                              }
                            : null,
                        onTap: _isSelectionMode
                            ? () {
                                setState(() {
                                  if (_selectedIndices.contains(index)) {
                                    _selectedIndices.remove(index);
                                    if (_selectedIndices.isEmpty) {
                                      _isSelectionMode = false;
                                    }
                                  } else {
                                    _selectedIndices.add(index);
                                  }
                                });
                              }
                            : null,
                        child: Stack(
                          children: [
                            FutureBuilder<Size>(
                              future: _getImageSize(_galleryUrls[index]),
                              builder: (context, snapshot) {
                                if (snapshot.hasData) {
                                  final aspectRatio =
                                      snapshot.data!.width /
                                      snapshot.data!.height;
                                  final scaledHeight = maxWidth / aspectRatio;
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: Container(
                                      decoration:
                                          _selectedIndices.contains(index)
                                          ? BoxDecoration(
                                              border: Border.all(
                                                color: Colors.blue,
                                                width: 3,
                                              ),
                                            )
                                          : null,
                                      child: Stack(
                                        children: [
                                          Image.network(
                                            _galleryUrls[index],
                                            fit: BoxFit.contain,
                                            width: maxWidth,
                                            height: scaledHeight,
                                            loadingBuilder:
                                                (
                                                  context,
                                                  child,
                                                  loadingProgress,
                                                ) {
                                                  if (loadingProgress == null) {
                                                    return child;
                                                  }
                                                  return Container(
                                                    width: maxWidth,
                                                    height: scaledHeight,
                                                    color: Colors.grey[300],
                                                    child: const Center(
                                                      child:
                                                          CircularProgressIndicator(),
                                                    ),
                                                  );
                                                },
                                            errorBuilder:
                                                (context, error, stackTrace) =>
                                                    Container(
                                                      width: maxWidth,
                                                      height: scaledHeight,
                                                      color: Colors.grey[300],
                                                      child: const Icon(
                                                        Icons.broken_image,
                                                        color: Colors.grey,
                                                        size: 40,
                                                      ),
                                                    ),
                                          ),
                                          if (_selectedIndices.contains(index))
                                            Positioned(
                                              bottom: 4,
                                              right: 4,
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  4,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFF00A651),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.check,
                                                  size: 18,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                }
                                return Container(
                                  width: maxWidth,
                                  height: maxWidth,
                                  color: Colors.grey[300],
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Size> _getImageSize(String url) async {
    final image = NetworkImage(url);
    final completer = Completer<Size>();
    image
        .resolve(const ImageConfiguration())
        .addListener(
          ImageStreamListener(
            (ImageInfo info, bool synchronousCall) {
              completer.complete(
                Size(info.image.width.toDouble(), info.image.height.toDouble()),
              );
            },
            onError: (exception, stackTrace) {
              completer.complete(const Size(1.0, 1.0));
            },
          ),
        );
    return completer.future;
  }

  Widget _buildProductsServicesShowcaseSection({String? filterType}) {
    final filteredItems = filterType != null
        ? _productsServices.where((item) => item['type'] == filterType).toList()
        : _productsServices;

    String getSectionTitle() {
      if (filteredItems.isEmpty) {
        return filterType != null
            ? filterType[0].toUpperCase() + filterType.substring(1)
            : 'Products & Services';
      }
      final hasProducts = filteredItems.any(
        (item) => item['type'] == 'product',
      );
      final hasServices = filteredItems.any(
        (item) => item['type'] == 'service',
      );
      if (hasProducts && hasServices) return 'Products & Services';
      if (hasProducts) return 'Products';
      if (hasServices) return 'Services';
      return filterType != null
          ? filterType[0].toUpperCase() + filterType.substring(1)
          : 'Products & Services';
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  getSectionTitle(),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                if (_isOwner)
                  ElevatedButton(
                    onPressed: _addProductService,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      backgroundColor: Theme.of(context).primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Add',
                      style: TextStyle(fontSize: 14, color: Colors.white),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            filteredItems.isEmpty
                ? const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'No products or services offered for now.',
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  )
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.8,
                        ),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                ),
                                child:
                                    item['image_urls'] != null &&
                                        (item['image_urls'] as List).isNotEmpty
                                    ? Image.network(
                                        (item['image_urls'] as List).first,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      )
                                    : Container(
                                        color: Colors.grey[300],
                                        child: const Icon(
                                          Icons.image_not_supported,
                                          color: Colors.grey,
                                          size: 40,
                                        ),
                                      ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['name'],
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$${item['price'].toStringAsFixed(2)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Colors.grey[700],
                                          fontSize: 14,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_tabController.index) {
      case 0: // Products
        return _buildProductsServicesShowcaseSection(filterType: 'product');
      case 1: // Services
        return _buildProductsServicesShowcaseSection(filterType: 'service');
      case 2: // Reviews
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reviews',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                if (_averageRating != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        Row(
                          children: List.generate(
                            5,
                            (index) => Icon(
                              index < _averageRating!.round()
                                  ? Icons.star
                                  : Icons.star_border,
                              color: Colors.amber,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_averageRating!.toStringAsFixed(1)} ($_reviewCount reviews)',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.grey[700], fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                // Add comments content here if needed
              ],
            ),
          ),
        );
      case 3: // About
        return _business!['description'] != null &&
                _business!['description'].isNotEmpty
            ? Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'About',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _business!['description'],
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              )
            : Container();
      case 4: // Gallery
        return _galleryUrls.isNotEmpty
            ? SingleChildScrollView(child: _buildGallerySection())
            : Container();
      default:
        return _buildProductsServicesShowcaseSection(filterType: 'product');
    }
  }

  Widget _buildSkeleton() {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 200,
          flexibleSpace: Container(color: Colors.grey[300]),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  height: 120,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  height: 120,
                  color: Colors.grey[300],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: LiquidPullToRefresh(
        onRefresh: _handleRefresh,
        color: Color(0xFF00A651),
        height: 60,
        animSpeedFactor: 2,
        showChildOpacityTransition: false,
        child: _isLoading || _business == null
            ? _buildSkeleton()
            : DefaultTabController(
                length: 5,
                child: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) => [
                    SliverAppBar(
                      expandedHeight:
                          250, // Increased to accommodate card overlap
                      floating: false,
                      pinned: true,
                      backgroundColor: Color(0xFF00A651),
                      flexibleSpace: FlexibleSpaceBar(
                        background: Stack(
                          fit: StackFit.expand,
                          children: [
                            _buildImageWithEditOption(
                              image: _business!['cover_url'] != null
                                  ? Image.network(
                                      _business!['cover_url'],
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: 250,
                                    )
                                  : Container(color: Colors.grey[300]),
                              onEdit: () => _pickImage(false),
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: _buildBusinessInfoCard(),
                            ),
                          ],
                        ),
                      ),
                      leading: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: CircleAvatar(
                          backgroundColor: Colors.grey[200],
                          child: IconButton(
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.black,
                              size: 28,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                      actions: [
                        if (_business!['contact_number'] != null)
                          Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: CircleAvatar(
                              backgroundColor: const Color.fromARGB(
                                155,
                                238,
                                238,
                                238,
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.phone,
                                  color: Color.fromARGB(255, 25, 25, 26),
                                  size: 24,
                                ),

                                onPressed: () async {
                                  final contact = _business!['contact_number']
                                      ?.toString()
                                      .trim();
                                  if (contact != null && contact.isNotEmpty) {
                                    final uri = Uri(
                                      scheme: 'tel',
                                      path: contact,
                                    );
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    } else {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            "📞 Cannot make a call",
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                          ),
                        if (_business!['email'] != null)
                          Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: CircleAvatar(
                              backgroundColor: const Color.fromARGB(
                                155,
                                238,
                                238,
                                238,
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.email,
                                  color: Color.fromARGB(255, 25, 25, 26),
                                  size: 24,
                                ),
                                onPressed: () =>
                                    _launchUrl('mailto:${_business!['email']}'),
                              ),
                            ),
                          ),

                        if (_business!['facebook'] != null)
                          Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: CircleAvatar(
                              backgroundColor: const Color.fromARGB(
                                155,
                                238,
                                238,
                                238,
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.facebook,
                                  color: Color.fromARGB(255, 25, 25, 26),
                                  size: 24,
                                ),
                                onPressed: () =>
                                    _launchUrl(_business!['facebook']),
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: CircleAvatar(
                            backgroundColor: const Color.fromARGB(
                              155,
                              238,
                              238,
                              238,
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.share,
                                color: Color.fromARGB(255, 25, 25, 26),
                                size: 28,
                              ),
                              onPressed: () {},
                            ),
                          ),
                        ),
                      ],
                    ),
                    SliverPersistentHeader(
                      delegate: _SliverAppBarDelegate(
                        TabBar(
                          controller: _tabController,
                          indicatorColor: Colors.white,
                          labelColor: Colors.white,
                          unselectedLabelColor: Colors.white70,
                          tabs: const [
                            Tab(text: 'Products'),
                            Tab(text: 'Services'),
                            Tab(text: 'Reviews'),
                            Tab(text: 'About'),
                            Tab(text: 'Gallery'),
                          ],
                          onTap: (index) => setState(() {}),
                        ),
                      ),
                      pinned: true,
                    ),
                  ],
                  body: Stack(
                    children: [
                      Container(
                        color: Colors.grey[100],
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _buildProductsServicesShowcaseSection(
                              filterType: 'product',
                            ),
                            _buildProductsServicesShowcaseSection(
                              filterType: 'service',
                            ),
                            _buildTabContent(),
                            _buildTabContent(),
                            _buildTabContent(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;

  _SliverAppBarDelegate(this._tabBar);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: Color(0xFF00A651), child: _tabBar);
  }

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  bool shouldRebuild(covariant _SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
