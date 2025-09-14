import 'package:flutter/material.dart';
import 'package:q_nav/pages/contribute_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:q_nav/pages/business_details_page.dart';
import 'package:liquid_pull_to_refresh/liquid_pull_to_refresh.dart';
import 'package:q_nav/constants/skeleton.dart'; // Assuming you have skeleton widgets

class UserBusinessesPage extends StatefulWidget {
  const UserBusinessesPage({super.key});

  @override
  State<UserBusinessesPage> createState() => _UserBusinessesPageState();
}

class _UserBusinessesPageState extends State<UserBusinessesPage> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _businesses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserBusinesses();
  }

  Future<void> _fetchUserBusinesses() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final response = await _supabase
          .from('businesses')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      setState(() {
        _businesses = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      // if (mounted) {
      //   ScaffoldMessenger.of(context).showSnackBar(
      //     SnackBar(content: Text('Error loading businesses: $e')),
      //   );
      // }
    }
  }

  Future<void> _handleRefresh() async {
    setState(() => _isLoading = true);
    await _fetchUserBusinesses();
  }

  Widget _buildSkeletonItem() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            const CircleSkeleton(size: 48),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Skeleton(width: 150, height: 20),
                  const SizedBox(height: 8),
                  const Skeleton(width: 100, height: 16),
                ],
              ),
            ),
            const SizedBox(width: 16),
            const Skeleton(width: 24, height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Businesses')),
      body: LiquidPullToRefresh(
        onRefresh: _handleRefresh,
        color: const Color(0xFF00A651),
        height: 75,
        backgroundColor: Colors.white,
        animSpeedFactor: 2,
        showChildOpacityTransition: false,
        child: _isLoading
            ? ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 5, // Show 5 skeleton items
                itemBuilder: (context, index) => _buildSkeletonItem(),
              )
            : _businesses.isEmpty
            ? const Center(child: Text('You have no businesses yet'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _businesses.length,
                itemBuilder: (context, index) {
                  final business = _businesses[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: ListTile(
                      leading: business['logo_url'] != null
                          ? CircleAvatar(
                              backgroundImage: NetworkImage(
                                business['logo_url'],
                              ),
                            )
                          : const CircleAvatar(child: Icon(Icons.business)),
                      title: Text(business['name']),
                      subtitle: Text(
                        business['is_approved']
                            ? 'Approved'
                            : 'Pending Approval',
                        style: TextStyle(
                          color: business['is_approved']
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!business['is_approved'])
                            const Icon(Icons.pending, color: Colors.orange),
                          if (business['is_approved'])
                            const Icon(Icons.verified, color: Colors.blue),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BusinessDetailsPage(
                              businessId: business['id'].toString(),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ContributePage()),
          ).then((_) => _handleRefresh()); // Refresh after returning
        },
        backgroundColor: const Color(0xFF00A651),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
