import 'package:flutter/material.dart';
import 'package:q_nav/constants/skeleton.dart';
import 'package:q_nav/pages/business_details_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ExploreQuezon extends StatefulWidget {
  const ExploreQuezon({super.key});

  @override
  State<ExploreQuezon> createState() => _ExploreQuezonState();
}

class _ExploreQuezonState extends State<ExploreQuezon>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _showClearIcon = false;
  bool _isLoading = true;
  List<Map<String, dynamic>> _allBusinesses = [];
  List<Map<String, dynamic>> _filteredBusinesses = [];

  // Categories with icons
  final List<Map<String, dynamic>> _categories = [
    {'name': 'Rents', 'icon': Icons.hotel, 'selected': false},
    {'name': 'Restaurants', 'icon': Icons.restaurant, 'selected': false},
    {'name': 'Stores', 'icon': Icons.store, 'selected': false},
    {'name': 'Shops', 'icon': Icons.shopping_bag, 'selected': false},
    {'name': 'Rooms', 'icon': Icons.meeting_room, 'selected': false},
    {'name': 'Care', 'icon': Icons.favorite, 'selected': false},
  ];

  @override
  void initState() {
    super.initState();
    _fetchBusinesses();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusNode.requestFocus();
    });
    _searchController.addListener(_filterBusinesses);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _fetchBusinesses() async {
    try {
      // Step 1: Fetch approved businesses
      final businessesResponse = await _supabase
          .from('businesses')
          .select()
          .eq('is_approved', true)
          .order('created_at', ascending: false);

      // Step 2: Fetch review statistics for all businesses
      final reviewsResponse = await _supabase
          .from('reviews')
          .select('business_id, rating')
          .inFilter(
            'business_id',
            businessesResponse.map((b) => b['id']).toList(),
          );

      // Calculate review count and average rating per business
      final Map<String, Map<String, dynamic>> reviewStats = {};
      for (var review in reviewsResponse) {
        final businessId = review['business_id'] as String;
        reviewStats.putIfAbsent(
          businessId,
          () => {'count': 0, 'totalRating': 0.0},
        );
        reviewStats[businessId]!['count'] += 1;
        reviewStats[businessId]!['totalRating'] += review['rating'] as num;
      }

      // Combine business data with review stats
      final List<Map<String, dynamic>> businesses = businessesResponse.map((
        business,
      ) {
        final businessId = business['id'] as String;
        final stats = reviewStats[businessId];
        return {
          ...business,
          'reviews_count': stats != null ? stats['count'] : 0,
          'avg_rating': stats != null && stats['count'] > 0
              ? stats['totalRating'] / stats['count']
              : 0.0,
        };
      }).toList();

      setState(() {
        _allBusinesses = businesses;
        _filteredBusinesses = _allBusinesses;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load businesses: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _fetchBusinesses,
            ),
          ),
        );
      }
    }
  }

  void _filterBusinesses() {
    final searchQuery = _searchController.text.toLowerCase();
    final selectedCategories = _categories
        .where((category) => category['selected'] as bool)
        .map((category) => category['name'] as String)
        .toList();

    setState(() {
      _showClearIcon = searchQuery.isNotEmpty;

      if (searchQuery.isEmpty && selectedCategories.isEmpty) {
        // No filters - show all businesses
        _filteredBusinesses = _allBusinesses;
      } else {
        _filteredBusinesses = _allBusinesses.where((business) {
          // Check if matches search query
          final nameMatches =
              business['name']?.toString().toLowerCase().contains(
                searchQuery,
              ) ??
              false;
          final categoryMatches =
              business['category']?.toString().toLowerCase().contains(
                searchQuery,
              ) ??
              false;

          // Check if matches selected categories
          final matchesCategory =
              selectedCategories.isEmpty ||
              (business['category'] != null &&
                  selectedCategories.contains(business['category']));

          // If searching, must match search AND category (if any selected)
          if (searchQuery.isNotEmpty) {
            return (nameMatches || categoryMatches) &&
                (selectedCategories.isEmpty || matchesCategory);
          }
          // If not searching, just match category
          else {
            return matchesCategory;
          }
        }).toList();
      }
    });
  }

  void _toggleCategory(int index) {
    setState(() {
      _categories[index]['selected'] =
          !(_categories[index]['selected'] as bool);
      _filterBusinesses();
    });
  }

  Widget _buildCategoryChip(int index) {
    final category = _categories[index];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The main category card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: category['selected'] as bool
                ? const Color.fromARGB(45, 0, 166, 80)
                : Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: category['selected'] as bool
                  ? const Color(0xFF00A651)
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  category['icon'] as IconData,
                  color: category['selected'] as bool
                      ? const Color(0xFF00A651)
                      : Colors.grey[600],
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  category['name'] as String,
                  style: TextStyle(
                    color: category['selected'] as bool
                        ? const Color(0xFF00A651)
                        : Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ),

        // The checkmark icon (positioned behind)
        if (category['selected'] as bool)
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: 14,
              height: 14,
              decoration: const BoxDecoration(
                color: Color(0xFF00A651),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(Icons.check, color: Colors.white, size: 12),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCategorySkeleton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleSkeleton(size: 20),
            const SizedBox(width: 8),
            const Skeleton(width: 60, height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          decoration: InputDecoration(
            hintText: 'Search in Quezon, Palawan...',
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 10.0),
            suffixIcon: _showClearIcon
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.black),
                    onPressed: () {
                      _searchController.clear();
                      _searchFocusNode.requestFocus();
                      _filterBusinesses();
                    },
                  )
                : null,
          ),
          autofocus: true,
          onChanged: (_) => _filterBusinesses(),
        ),
      ),
      body: _isLoading
          ? Column(
              children: [
                // Categories skeleton
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: 6,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 4),
                      itemBuilder: (context, index) => _buildCategorySkeleton(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                // Business list skeleton
                Expanded(child: _buildBusinessListSkeleton()),
              ],
            )
          : Column(
              children: [
                // Categories filter chips with icons
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      children: List.generate(_categories.length, (index) {
                        return GestureDetector(
                          onTap: () => _toggleCategory(index),
                          child: _buildCategoryChip(index),
                        );
                      }),
                    ),
                  ),
                ),
                const Divider(height: 1),
                // Business list
                Expanded(
                  child: _filteredBusinesses.isEmpty
                      ? const Center(
                          child: Text(
                            'No businesses found',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: _filteredBusinesses.length,
                          itemBuilder: (context, index) {
                            final business = _filteredBusinesses[index];
                            return _buildBusinessCard(business);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildBusinessListSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey[200],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Skeleton(width: 150, height: 16),
                      const SizedBox(height: 4),
                      const Skeleton(width: 100, height: 14),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Skeleton(width: 16, height: 16),
                          const SizedBox(width: 4),
                          const Skeleton(width: 30, height: 14),
                          const SizedBox(width: 8),
                          const Skeleton(width: 70, height: 14),
                        ],
                      ),
                    ],
                  ),
                ),
                const Skeleton(width: 24, height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBusinessCard(Map<String, dynamic> business) {
    return Card(
      color: const Color.fromARGB(255, 237, 237, 237),
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      elevation: 1,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  BusinessDetailsPage(businessId: business['id'].toString()),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Business image
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: business['logo_url'] != null
                      ? DecorationImage(
                          image: NetworkImage(business['logo_url']),
                          fit: BoxFit.cover,
                        )
                      : const DecorationImage(
                          image: AssetImage('assets/placeholder_business.png'),
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              // Business info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      business['name'] ?? 'Unknown Business',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      business['category'] ?? 'No Category',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Row(
                          children: List.generate(5, (index) {
                            return Icon(
                              index < (business['avg_rating'] ?? 0.0).round()
                                  ? Icons.star
                                  : Icons.star_border,
                              color: Colors.amber,
                              size: 16,
                            );
                          }),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${business['reviews_count'] ?? 0} ${business['reviews_count'] == 1 ? 'review' : 'reviews'}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
