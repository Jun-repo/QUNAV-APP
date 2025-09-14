import 'package:flutter/material.dart';
import 'package:liquid_pull_to_refresh/liquid_pull_to_refresh.dart';
import 'package:q_nav/constants/category_skeleton.dart';
import 'package:q_nav/constants/constants.dart';
import 'package:q_nav/pages/business_details_page.dart';
import 'package:q_nav/pages/explore_quezon.dart';
import 'package:q_nav/pages/category_businesses_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _supabase = Supabase.instance.client;
  final Map<String, List<Map<String, dynamic>>> _businessesByCategory = {};
  bool _isLoading = true;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _fetchBusinesses();
  }

  @override
  void dispose() {
    _isDisposed = true;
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

      // Only update state if widget is still mounted
      if (!mounted || _isDisposed) return;

      // Group businesses by category
      final Map<String, List<Map<String, dynamic>>> grouped = {};
      for (var business in businesses) {
        final category = business['category'] as String;
        grouped.putIfAbsent(category, () => []).add(business);
      }

      setState(() {
        _businessesByCategory.clear();
        _businessesByCategory.addAll(grouped);
        _isLoading = false;
      });
    } catch (e) {
      // Only update state if widget is still mounted
      if (!mounted || _isDisposed) return;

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
              onPressed: _handleRefresh,
            ),
          ),
        );
      }
    }
  }

  Future<void> _handleRefresh() async {
    setState(() => _isLoading = true);
    await _fetchBusinesses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LiquidPullToRefresh(
        onRefresh: _handleRefresh,
        color: const Color(0xFF00A651),
        height: 75.0,
        backgroundColor: Colors.white,
        animSpeedFactor: 2,
        showChildOpacityTransition: false,
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(defaultPadding),
            color: Colors.white,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Explore Quezon',
                  style: TextStyle(
                    fontSize: 24.0,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00A651),
                  ),
                  textAlign: TextAlign.start,
                ),
                const Spacer(),
                Container(
                  width: 40.0,
                  height: 40.0,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.search, color: Colors.black),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ExploreQuezon(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Category Icons
          Container(
            color: Colors.white,
            child: SizedBox(
              height: 80.0,
              child: _isLoading
                  ? ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: defaultPadding,
                      ),
                      itemCount: 6,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: defaultPadding),
                      itemBuilder: (context, index) => const CategorySkelton(),
                    )
                  : ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: defaultPadding,
                      ),
                      children: [
                        _buildCategoryIcon('assets/icons/rents.png', 'Rents'),
                        _buildCategoryIcon('assets/icons/stores.png', 'Stores'),
                        _buildCategoryIcon(
                          'assets/icons/restaurants.png',
                          'Restaurants',
                        ),
                        _buildCategoryIcon('assets/icons/shops.png', 'Shops'),
                        _buildCategoryIcon('assets/icons/cares.png', 'Care'),
                      ],
                    ),
            ),
          ),
          // Business Sections
          ...(_isLoading
              ? [
                  const SectionSkelton(),
                  const SectionSkelton(),
                  const SectionSkelton(),
                ]
              : _getCategorySections()),
        ],
      ),
    );
  }

  List<Widget> _getCategorySections() {
    final sections = <Widget>[];

    // Accommodations and Rooms -> Go Rest
    final restBusinesses = [...?_businessesByCategory['Rents']];

    if (restBusinesses.isNotEmpty) {
      sections.add(
        _buildSection(
          title: 'Go Rest',
          subtitle: 'A mix of the charming, modern, and tried and true.',
          items: restBusinesses.map((business) {
            return _buildPlaceCard(
              business['name'] ?? 'Unknown',
              business['reviews_count'] ?? 0,
              business['avg_rating'] ?? 0.0,
              business['logo_url'],
              business['id'],
            );
          }).toList(),
        ),
      );
    }

    // Restaurants -> Go Eat
    final eatBusinesses = _businessesByCategory['Restaurants'] ?? [];
    if (eatBusinesses.isNotEmpty) {
      sections.add(
        _buildSection(
          title: 'Go Eat',
          subtitle: 'Can\'t-miss spots to dine, drink, and feast.',
          items: eatBusinesses.map((business) {
            return _buildPlaceCard(
              business['name'] ?? 'Unknown',
              business['reviews_count'] ?? 0,
              business['avg_rating'] ?? 0.0,
              business['logo_url'],
              business['id'],
            );
          }).toList(),
        ),
      );
    }

    // Stores and Shops -> Go Purchase
    final purchaseBusinesses = [
      ...?_businessesByCategory['Stores'],
      ...?_businessesByCategory['Shops'],
    ];

    if (purchaseBusinesses.isNotEmpty) {
      sections.add(
        _buildSection(
          title: 'Go Purchase',
          subtitle: 'Discover great shops and stores.',
          items: purchaseBusinesses.map((business) {
            return _buildPlaceCard(
              business['name'] ?? 'Unknown',
              business['reviews_count'] ?? 0,
              business['avg_rating'] ?? 0.0,
              business['logo_url'],
              business['id'],
            );
          }).toList(),
        ),
      );
    }

    // Care -> Go Care
    final careBusinesses = _businessesByCategory['Care'] ?? [];
    if (careBusinesses.isNotEmpty) {
      sections.add(
        _buildSection(
          title: 'Go Care',
          subtitle: 'Top spots for personal care and repairs.',
          items: careBusinesses.map((business) {
            return _buildPlaceCard(
              business['name'] ?? 'Unknown',
              business['reviews_count'] ?? 0,
              business['avg_rating'] ?? 0.0,
              business['logo_url'],
              business['id'],
            );
          }).toList(),
        ),
      );
    }

    return sections;
  }

  Widget _buildSection({
    required String title,
    required String subtitle,
    required List<Widget> items,
  }) {
    return Container(
      padding: const EdgeInsets.all(defaultPadding),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18.0,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00A651),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ExploreQuezon(),
                    ),
                  );
                },
                child: const Text(
                  'SEE ALL',
                  style: TextStyle(color: Color(0xFF00A651)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          Text(subtitle, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 16.0),
          SizedBox(
            height: 170.0, // Increased height to accommodate stars
            child: ListView(scrollDirection: Axis.horizontal, children: items),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryIcon(String assetPath, String label) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CategoryBusinessesPage(category: label),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(right: defaultPadding),
        child: Column(
          children: [
            Container(
              width: 50.0,
              height: 50.0,
              decoration: const BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Image.asset(
                  assetPath,
                  color: Colors.white,
                  height: 16,
                  width: 16,
                ),
              ),
            ),
            const SizedBox(height: 4.0),
            Text(label, style: const TextStyle(fontSize: 12.0)),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceCard(
    String title,
    int reviewsCount,
    double avgRating,
    String? imageUrl,
    String businessId,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BusinessDetailsPage(businessId: businessId),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(right: defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 150.0,
              height: 100.0,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8.0),
                image: imageUrl != null
                    ? DecorationImage(
                        image: NetworkImage(imageUrl),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: imageUrl == null
                  ? const Center(child: Icon(Icons.business, size: 40))
                  : null,
            ),
            const SizedBox(height: 8.0),
            SizedBox(
              width: 150,
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16.0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Row(
              children: List.generate(5, (index) {
                return Icon(
                  index < avgRating.round() ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 16,
                );
              }),
            ),
            Text(
              '$reviewsCount ${reviewsCount == 1 ? 'review' : 'reviews'}',
              style: const TextStyle(color: Colors.grey, fontSize: 12.0),
            ),
          ],
        ),
      ),
    );
  }
}
