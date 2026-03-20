import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({Key? key}) : super(key: key);

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final DatabaseReference _postsRef = FirebaseDatabase.instance.ref('posts');
  final DatabaseReference _usersRef = FirebaseDatabase.instance.ref('users');
  final _auth = FirebaseAuth.instance;
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  Future<String> _getUserName(String userId) async {
    if (userId.isEmpty) return 'Unknown User';
    try {
      debugPrint('Fetching username for userId: $userId');
      final snapshot = await _usersRef.child(userId).get();
      debugPrint('Snapshot for $userId: ${snapshot.value}');
      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        return data['name'] ?? 'Unknown User';
      }
    } catch (e) {
      debugPrint('Error fetching username: $e');
    }
    return 'Unknown User';
  }

  Future<void> _fetchPosts() async {
    try {
      final snapshot = await _postsRef.get();
      if (snapshot.exists) {
        List<Map<String, dynamic>> tempList = [];
        List<Future<void>> futures = [];

        for (var child in snapshot.children) {
          final data = Map<String, dynamic>.from(child.value as Map);

          futures.add(() async {
            String userId = data['userId'] ?? '';
            String userName = await _getUserName(userId);

            String address =
                data['address'] ??
                await _getAddressFromLatLng(
                  (data['latitude'] as num?)?.toDouble() ?? 0.0,
                  (data['longitude'] as num?)?.toDouble() ?? 0.0,
                );

            tempList.add({
              'key': child.key,
              'imageUrl': data['imageUrl'],
              'caption': data['caption'],
              'address': address,
              'userId': userId,
              'userName': userName,
            });
          }());
        }

        await Future.wait(futures);
        if (mounted) {
          setState(() {
            _posts = tempList.reversed.toList();
            _loading = false;
          });
        }
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      debugPrint('Error loading posts: $e');
      setState(() => _loading = false);
    }
  }

  Future<String> _getAddressFromLatLng(double lat, double lng) async {
    try {
      if (lat == 0.0 && lng == 0.0) return "Unknown Location";
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        String subLocality = place.subLocality ?? '';
        String locality = place.locality ?? '';
        String adminArea = place.administrativeArea ?? '';
        if (subLocality.isNotEmpty && locality.isNotEmpty) {
          return "$subLocality, $locality";
        } else if (locality.isNotEmpty && adminArea.isNotEmpty) {
          return "$locality, $adminArea";
        } else if (locality.isNotEmpty) {
          return locality;
        } else if (adminArea.isNotEmpty) {
          return adminArea;
        }
      }
    } catch (e) {
      debugPrint('Address error: $e');
    }
    return "Unknown Location";
  }

  Future<void> _deletePost(String postKey) async {
    try {
      await _postsRef.child(postKey).remove();
      setState(() {
        _posts.removeWhere((post) => post['key'] == postKey);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post deleted successfully')),
      );
    } catch (e) {
      debugPrint('Error deleting post: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Explore',
          style: GoogleFonts.abel(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 240, 177, 110),
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.deepOrange),
            )
          : _posts.isEmpty
          ? Center(
              child: Text(
                'No posts yet.',
                style: GoogleFonts.abel(fontSize: 18, color: Colors.grey),
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchPosts,
              child: ListView.builder(
                itemCount: _posts.length,
                itemBuilder: (context, index) {
                  final post = _posts[index];
                  final heroTag = post['key'] ?? post['imageUrl'];
                  final isOwner = post['userId'] == currentUser?.uid;
                  return _buildPostCard(post, heroTag, isOwner);
                },
              ),
            ),
    );
  }

  Widget _buildPostCard(
    Map<String, dynamic> post,
    String heroTag,
    bool isOwner,
  ) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.orangeAccent,
              child: Icon(Icons.person, color: Colors.white),
            ),
            title: Text(
              post['userName'],
              style: GoogleFonts.abel(
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            subtitle: Text(
              post['address'] ?? 'Unknown Location',
              style: GoogleFonts.abel(fontSize: 12, color: Colors.black54),
            ),
            trailing: isOwner
                ? IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () async {
                      bool confirm = await _confirmDeleteDialog(context);
                      if (confirm) _deletePost(post['key']);
                    },
                  )
                : null,
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FullScreenImageView(
                    imageUrl: post['imageUrl'],
                    heroTag: heroTag,
                  ),
                ),
              );
            },
            child: Hero(
              tag: heroTag,
              child: Image.network(
                post['imageUrl'],
                height: 300,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    height: 300,
                    color: Colors.grey[200],
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: Colors.deepOrange,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.abel(fontSize: 15, color: Colors.black87),
                children: [
                  TextSpan(
                    text: '${post['userName']} ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: post['caption'] ?? ''),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDeleteDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Post'),
            content: const Text('Are you sure you want to delete this post?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
  }
}

class FullScreenImageView extends StatelessWidget {
  final String imageUrl;
  final String heroTag;

  const FullScreenImageView({
    Key? key,
    required this.imageUrl,
    required this.heroTag,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Hero(
          tag: heroTag,
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            child: Image.network(imageUrl, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
