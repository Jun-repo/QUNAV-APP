import 'package:flutter/material.dart';
import 'package:q_nav/constants/skeleton.dart';
import 'package:q_nav/pages/business_details_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CategoryBusinessesPage extends StatefulWidget {
  final String category;

  const CategoryBusinessesPage({super.key, required this.category});

  @override
  State<CategoryBusinessesPage> createState() => _CategoryBusinessesPageState();
}

class _CategoryBusinessesPageState extends State<CategoryBusinessesPage> {
  final _supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _showClearIcon = false;
  bool _isLoading = true;
  List<Map<String, dynamic>> _allBusinesses = [];
  List<Map<String, dynamic>> _filteredBusinesses = [];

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
      // Step 1: Fetch approved businesses for the specific category
      final businessesResponse = await _supabase
          .from('businesses')
          .select()
          .eq('is_approved', true)
          .eq('category', widget.category)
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
    }
  }

  void _filterBusinesses() {
    final searchQuery = _searchController.text.toLowerCase();

    setState(() {
      _showClearIcon = searchQuery.isNotEmpty;

      if (searchQuery.isEmpty) {
        _filteredBusinesses = _allBusinesses;
      } else {
        _filteredBusinesses = _allBusinesses.where((business) {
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
          return nameMatches || categoryMatches;
        }).toList();
      }
    });
  }

  Widget _buildBusinessListSkeleton() {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.75,
      ),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.grey[200],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Skeleton(width: 100, height: 16),
                const SizedBox(height: 4),
                const Skeleton(width: 80, height: 14),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Skeleton(width: 16, height: 16),
                    const SizedBox(width: 4),
                    const Skeleton(width: 60, height: 14),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
            hintText: 'Search in ${widget.category}...',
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
          ? _buildBusinessListSkeleton()
          : _filteredBusinesses.isEmpty
          ? const Center(
              child: Text(
                'No businesses found',
                style: TextStyle(color: Colors.grey),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.75,
              ),
              itemCount: _filteredBusinesses.length,
              itemBuilder: (context, index) {
                final business = _filteredBusinesses[index];
                return _buildBusinessCard(business);
              },
            ),
    );
  }

  Widget _buildBusinessCard(Map<String, dynamic> business) {
    return Card(
      color: const Color.fromARGB(255, 237, 237, 237),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Business image - full width
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    image: business['logo_url'] != null
                        ? DecorationImage(
                            image: NetworkImage(business['logo_url']),
                            fit: BoxFit.cover,
                          )
                        : const DecorationImage(
                            image: AssetImage(
                              'assets/placeholder_business.png',
                            ),
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Business info
              Text(
                business['name'] ?? 'Unknown Business',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                business['category'] ?? 'No Category',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
                        size: 14,
                      );
                    }),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${business['reviews_count'] ?? 0} ${business['reviews_count'] == 1 ? 'review' : 'reviews'}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
