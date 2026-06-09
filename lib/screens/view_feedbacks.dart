import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../widgets/loading_widget.dart';

class ViewFeedbacksScreen extends StatefulWidget {
  const ViewFeedbacksScreen({super.key});

  @override
  State<ViewFeedbacksScreen> createState() => _ViewFeedbacksScreenState();
}

class _ViewFeedbacksScreenState extends State<ViewFeedbacksScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  double _minRating = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feedbacks & Reviews'),
        backgroundColor: const Color(0xFFFF6B35),
        actions: [
          PopupMenuButton<double>(
            icon: const Icon(Icons.filter_alt),
            onSelected: (value) {
              setState(() {
                _minRating = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 0, child: Text('All Ratings')),
              const PopupMenuItem(value: 1, child: Text('1★ & Above')),
              const PopupMenuItem(value: 2, child: Text('2★ & Above')),
              const PopupMenuItem(value: 3, child: Text('3★ & Above')),
              const PopupMenuItem(value: 4, child: Text('4★ & Above')),
              const PopupMenuItem(value: 5, child: Text('5★ Only')),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getFeedbacksStream(minRating: _minRating),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget();
          }

          final feedbacks = snapshot.data?.docs ?? [];

          if (feedbacks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.feedback, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No feedbacks yet'),
                  SizedBox(height: 8),
                  Text('Be the first to leave a review!'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: feedbacks.length,
            itemBuilder: (context, index) {
              final feedback = feedbacks[index];
              final data = feedback.data() as Map<String, dynamic>;
              return _buildFeedbackCard(feedback.id, data);
            },
          );
        },
      ),
    );
  }

  Widget _buildFeedbackCard(String id, Map<String, dynamic> data) {
    final rating = (data['rating'] ?? 0).toDouble();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: FutureBuilder<DocumentSnapshot>(
        future: _firestoreService.getUser(data['userId']),
        builder: (context, userSnapshot) {
          String userName = 'User';
          String userPhoto = '';

          if (userSnapshot.hasData && userSnapshot.data!.exists) {
            final userData = userSnapshot.data!.data() as Map<String, dynamic>;
            userName = userData['name'] ?? 'User';
            userPhoto = userData['photoUrl'] ?? '';
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundImage: userPhoto.isNotEmpty
                          ? NetworkImage(userPhoto)
                          : null,
                      child: userPhoto.isEmpty
                          ? const Icon(Icons.person, size: 20)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: List.generate(5, (index) {
                              return Icon(
                                index < rating ? Icons.star : Icons.star_border,
                                size: 16,
                                color: const Color(0xFFFFB74D),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _formatDate(data['createdAt']),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.grey[500] : Colors.grey[400],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (data['productId'] != null &&
                    data['productId'].toString().isNotEmpty)
                  FutureBuilder<DocumentSnapshot>(
                    future: _firestoreService.getProduct(data['productId']),
                    builder: (context, productSnapshot) {
                      if (productSnapshot.hasData &&
                          productSnapshot.data!.exists) {
                        final productData =
                            productSnapshot.data!.data()
                                as Map<String, dynamic>;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF6B35).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Product: ${productData['name']}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFFF6B35),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                const SizedBox(height: 8),
                Text(
                  data['comment'] ?? 'No comment provided',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: isDark ? Colors.grey[300] : Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _deleteFeedback(id),
                      icon: const Icon(
                        Icons.delete,
                        size: 18,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown date';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 7) {
        return '${date.day}/${date.month}/${date.year}';
      } else if (difference.inDays > 0) {
        return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
      } else {
        return 'Just now';
      }
    }
    return 'Unknown date';
  }

  void _deleteFeedback(String id) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Feedback'),
        content: const Text('Are you sure you want to delete this feedback?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await _firestoreService.deleteFeedback(id);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Feedback deleted')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
