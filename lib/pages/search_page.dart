// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:q_nav/constants/skeleton.dart';
import 'package:q_nav/pages/business_details_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' hide Codec;
import 'dart:async';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final MapController _mapController = MapController();
  final _supabase = Supabase.instance.client;
  LatLng _center = const LatLng(9.233995, 117.997385); // Quezon coordinates
  double _zoom = 13.0;
  bool _isSatelliteView = false;
  Position? _userLocation;
  bool _isLoadingLocation = false;
  List<Map<String, dynamic>> _businesses = [];
  bool _isLoadingBusinesses = false;
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _getUserLocation();
    _fetchBusinesses();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _fetchBusinesses() async {
    setState(() => _isLoadingBusinesses = true);
    try {
      // Step 1: Fetch approved businesses with valid coordinates
      final businessesResponse = await _supabase
          .from('businesses')
          .select()
          .eq('is_approved', true)
          .not('latitude', 'is', null)
          .not('longitude', 'is', null);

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
        _businesses = businesses;
        _isLoadingBusinesses = false;
      });
    } catch (e) {
      setState(() => _isLoadingBusinesses = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading businesses: $e'),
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

  Future<void> _getUserLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Location services are disabled.'),
              action: SnackBarAction(
                label: 'Open Settings',
                onPressed: () async {
                  await Geolocator.openLocationSettings();
                  if (mounted) _getUserLocation();
                },
              ),
            ),
          );
        }
        throw Exception('Location services are disabled.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Location permissions are denied.'),
                action: SnackBarAction(
                  label: 'Open Settings',
                  onPressed: () async {
                    await Geolocator.openAppSettings();
                    if (mounted) _getUserLocation();
                  },
                ),
              ),
            );
          }
          throw Exception('Location permissions are denied.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Location permissions are permanently denied.',
              ),
              action: SnackBarAction(
                label: 'Open Settings',
                onPressed: () async {
                  await Geolocator.openAppSettings();
                  if (mounted) _getUserLocation();
                },
              ),
            ),
          );
        }
        throw Exception('Location permissions are permanently denied.');
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _userLocation = position;
        _center = LatLng(position.latitude, position.longitude);
        _mapController.move(_center, _zoom);
        _isLoadingLocation = false;
      });
    } catch (e) {
      setState(() => _isLoadingLocation = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error getting location: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _getUserLocation,
            ),
          ),
        );
      }
    }
  }

  void _recenterToUserLocation() {
    if (_userLocation != null) {
      setState(() {
        _center = LatLng(_userLocation!.latitude, _userLocation!.longitude);
        _mapController.move(_center, _zoom);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User location not available')),
      );
    }
  }

  void _zoomIn() {
    setState(() {
      _zoom = (_zoom + 1).clamp(2.0, 18.0);
      _mapController.move(_center, _zoom);
    });
  }

  void _zoomOut() {
    setState(() {
      _zoom = (_zoom - 1).clamp(2.0, 18.0);
      _mapController.move(_center, _zoom);
    });
  }

  void _toggleMapLayer() {
    setState(() {
      _isSatelliteView = !_isSatelliteView;
    });
  }

  void _selectCategory(String? category) {
    setState(() {
      _selectedCategory = category;
    });
  }

  void _navigateToSearchPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchPlacesPage(
          businesses: _businesses,
          onSelectLocation: (LatLng newCenter) {
            setState(() {
              _center = newCenter;
              _mapController.move(_center, _zoom);
            });
          },
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getFilteredBusinesses() {
    List<Map<String, dynamic>> filtered = _businesses;

    if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
      filtered = filtered
          .where((b) => b['category'] == _selectedCategory)
          .toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final filteredBusinesses = _getFilteredBusinesses();
    final categories = _businesses
        .map((b) => b['category'] as String?)
        .whereType<String>()
        .toSet()
        .toList();

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: _zoom,
              onTap: (_, LatLng latlng) {
                setState(() {
                  _center = latlng;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _isSatelliteView
                    ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                    : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.q_nav',
                tileProvider: NetworkTileProvider(),
              ),
              if (_userLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(
                        _userLocation!.latitude,
                        _userLocation!.longitude,
                      ),
                      child: const Icon(
                        Icons.person_pin_circle,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: filteredBusinesses.map((business) {
                  final lat = business['latitude'] as double?;
                  final lng = business['longitude'] as double?;
                  if (lat == null || lng == null) {
                    return Marker(point: LatLng(0, 0), child: Container());
                  }

                  return Marker(
                    point: LatLng(lat, lng),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (context) =>
                              BusinessMapPopup(business: business),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 5,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: business['logo_url'] != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image.network(
                                  business['logo_url'],
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Icon(
                                Icons.business,
                                color: Theme.of(context).primaryColor,
                                size: 30,
                              ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: SafeArea(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _navigateToSearchPage,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            'Search businesses and places...',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 50,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return ChoiceChip(
                          label: Text(category),
                          selected: _selectedCategory == category,
                          onSelected: (selected) {
                            _selectCategory(selected ? category : null);
                          },
                          backgroundColor: Colors.grey[200],
                          selectedColor: const Color(0xFF00A651),
                          labelStyle: TextStyle(
                            color: _selectedCategory == category
                                ? Colors.white
                                : Colors.black,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoadingLocation || _isLoadingBusinesses)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: _recenterToUserLocation,
            heroTag: 'recenter',
            child: _isLoadingLocation
                ? const CircularProgressIndicator(color: Colors.white)
                : const Icon(Icons.my_location),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: _zoomIn,
            heroTag: 'zoomIn',
            child: const Icon(Icons.zoom_in),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: _zoomOut,
            heroTag: 'zoomOut',
            child: const Icon(Icons.zoom_out),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: _toggleMapLayer,
            heroTag: 'toggleLayer',
            child: Icon(_isSatelliteView ? Icons.map : Icons.satellite),
          ),
        ],
      ),
    );
  }
}

class BusinessMapPopup extends StatelessWidget {
  final Map<String, dynamic> business;

  const BusinessMapPopup({super.key, required this.business});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (business['cover_url'] != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                business['cover_url'],
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          const SizedBox(height: 10),
          Text(
            business['name'] ?? 'Unknown Business',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Text(
                business['category'] ?? '',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(width: 8),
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
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${business['reviews_count'] ?? 0} ${business['reviews_count'] == 1 ? 'review' : 'reviews'}',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
          const SizedBox(height: 10),
          Text(business['address'] ?? ''),
          if (business['contact_number'] != null || business['email'] != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (business['contact_number'] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.phone, size: 16),
                          const SizedBox(width: 8),
                          Text(business['contact_number']),
                        ],
                      ),
                    ),
                  if (business['email'] != null)
                    Row(
                      children: [
                        const Icon(Icons.email, size: 16),
                        const SizedBox(width: 8),
                        Text(business['email']),
                      ],
                    ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              backgroundColor: const Color(0xFF00A651),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      BusinessDetailsPage(businessId: business['id']),
                ),
              );
            },
            child: const Text(
              'View Details',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class SearchPlacesPage extends StatefulWidget {
  final List<Map<String, dynamic>> businesses;
  final Function(LatLng) onSelectLocation;

  const SearchPlacesPage({
    super.key,
    required this.businesses,
    required this.onSelectLocation,
  });

  @override
  State<SearchPlacesPage> createState() => _SearchPlacesPageState();
}

class _SearchPlacesPageState extends State<SearchPlacesPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _debounce;
  bool _isLoadingSearch = false;
  List<dynamic> _searchResults = [];

  // OpenRouteService API key
  static const String _orsApiKey =
      '5b3ce3597851110001cf62484cfa751ff91f42f89a932931aab7022f';

  // Category icons mapping
  final Map<String, IconData> _categoryIcons = {
    'Rents': Icons.hotel,
    'Restaurants': Icons.restaurant,
    'Stores': Icons.store,
    'Shops': Icons.shop,
    'Rooms': Icons.meeting_room,
    'Care': Icons.favorite,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _searchAll(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isLoadingSearch = false;
      });
      return;
    }

    setState(() {
      _isLoadingSearch = true;
    });

    try {
      // Search businesses locally
      final businessResults = widget.businesses.where((business) {
        final name = business['name']?.toString().toLowerCase() ?? '';
        final category = business['category']?.toString().toLowerCase() ?? '';
        final address = business['address']?.toString().toLowerCase() ?? '';
        return name.contains(query.toLowerCase()) ||
            category.contains(query.toLowerCase()) ||
            address.contains(query.toLowerCase());
      }).toList();

      // Search places using OpenRouteService
      final placeResponse = await http.get(
        Uri.parse(
          'https://api.openrouteservice.org/geocode/autocomplete?api_key=$_orsApiKey&text=$query&size=5',
        ),
        headers: {'Accept': 'application/json'},
      );

      List<dynamic> placeResults = [];
      if (placeResponse.statusCode == 200) {
        final data = jsonDecode(placeResponse.body);
        placeResults = data['features'] as List<dynamic>;
      }

      if (mounted) {
        setState(() {
          _searchResults = [
            ...businessResults.map((b) => {'type': 'business', 'data': b}),
            ...placeResults.map((p) => {'type': 'place', 'data': p}),
          ];
          _isLoadingSearch = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingSearch = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error searching: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _searchAll(query);
    });
  }

  void _handleResultSelection(dynamic result) {
    if (result['type'] == 'business') {
      final business = result['data'] as Map<String, dynamic>;
      final lat = business['latitude'] as double?;
      final lng = business['longitude'] as double?;
      if (lat != null && lng != null) {
        widget.onSelectLocation(LatLng(lat, lng));
        Navigator.pop(context);
      }
    } else if (result['type'] == 'place') {
      final place = result['data'] as Map<String, dynamic>;
      final coordinates = place['geometry']['coordinates'] as List<dynamic>;
      final lon = coordinates[0] as double;
      final lat = coordinates[1] as double;
      widget.onSelectLocation(LatLng(lat, lon));
      Navigator.pop(context);
    }
  }

  // Get icon for business category
  IconData _getCategoryIcon(String category) {
    return _categoryIcons[category] ?? Icons.business;
  }

  Widget _buildSkeletonItem() {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.symmetric(vertical: 1.0, horizontal: 0.0),
      elevation: 0.2,
      shadowColor: const Color.fromARGB(255, 246, 246, 246),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0.0)),
      child: ListTile(
        leading: const CircleSkeleton(size: 40),
        title: const Skeleton(width: 150, height: 16),
        subtitle: const Skeleton(width: 80, height: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16.0),
          child: AppBar(
            backgroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.grey.withOpacity(0.1),
                child: Image.asset(
                  'assets/icons/right_direction.png',
                  color: const Color.fromARGB(255, 80, 80, 80),
                  width: 20,
                  height: 20,
                ),
              ),
            ),
            title: const Center(
              child: Text(
                'Search',
                style: TextStyle(
                  color: Color.fromARGB(255, 80, 80, 80),
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            automaticallyImplyLeading: false,
            actions: [
              CircleAvatar(
                backgroundColor: Colors.grey.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(6.0),
                  child: IconButton(
                    icon: Image.asset(
                      'assets/icons/close.png',
                      width: 20,
                      height: 20,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              decoration: InputDecoration(
                hintText: 'Search businesses and places...',
                filled: true,
                fillColor: const Color.fromARGB(255, 246, 246, 246),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: _isLoadingSearch
                    ? const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Image.asset(
                          'assets/icons/location.png',
                          width: 18,
                          height: 18,
                        ),
                      ),
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _isLoadingSearch
                ? ListView.builder(
                    itemCount: 5,
                    itemBuilder: (context, index) => _buildSkeletonItem(),
                  )
                : ListView.builder(
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      final result = _searchResults[index];
                      if (result['type'] == 'business') {
                        final business = result['data'] as Map<String, dynamic>;
                        final category = business['category'] as String?;
                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.symmetric(
                            vertical: 1.0,
                            horizontal: 0.0,
                          ),
                          elevation: 0.2,
                          shadowColor: const Color.fromARGB(255, 246, 246, 246),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(0.0),
                          ),
                          child: ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(
                                _getCategoryIcon(category ?? ''),
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            title: Text(business['name'] ?? 'Unknown Business'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(category ?? ''),
                                Row(
                                  children: List.generate(5, (index) {
                                    return Icon(
                                      index <
                                              (business['avg_rating'] ?? 0.0)
                                                  .round()
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: Colors.amber,
                                      size: 16,
                                    );
                                  }),
                                ),
                                Text(
                                  '${business['reviews_count'] ?? 0} ${business['reviews_count'] == 1 ? 'review' : 'reviews'}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () => _handleResultSelection(result),
                          ),
                        );
                      } else {
                        final place = result['data'] as Map<String, dynamic>;
                        final properties =
                            place['properties'] as Map<String, dynamic>;
                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.symmetric(
                            vertical: 1.0,
                            horizontal: 0.0,
                          ),
                          elevation: 0.2,
                          shadowColor: const Color.fromARGB(255, 246, 246, 246),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(0.0),
                          ),
                          child: ListTile(
                            leading: Image.asset(
                              'assets/icons/location.png',
                              color: Colors.blue,
                              width: 24,
                              height: 24,
                            ),
                            title: Text(properties['label'] ?? 'Unknown Place'),
                            onTap: () => _handleResultSelection(result),
                          ),
                        );
                      }
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
