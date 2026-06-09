import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../models/order.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== PRODUCTS ====================

  Stream<QuerySnapshot> getProductsStream({
    String? searchQuery,
    String? category,
  }) {
    Query query = _firestore
        .collection('products')
        .where('isActive', isEqualTo: true);

    if (category != null && category.isNotEmpty) {
      query = query.where('category', isEqualTo: category);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      query = query
          .where('name', isGreaterThanOrEqualTo: searchQuery)
          .where('name', isLessThanOrEqualTo: searchQuery + '\uf8ff');
    }

    return query.snapshots();
  }

  Stream<QuerySnapshot> searchProducts(String query) {
    return _firestore
        .collection('products')
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: query + '\uf8ff')
        .limit(20)
        .snapshots();
  }

  Future<void> addProduct(Product product) async {
    await _firestore.collection('products').add({
      'name': product.name,
      'description': product.description,
      'price': product.price,
      'stock': product.stock,
      'category': product.category,
      'imageUrl': product.imageUrl,
      'isActive': product.isActive,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProduct(Product product) async {
    await _firestore.collection('products').doc(product.id).update({
      'name': product.name,
      'description': product.description,
      'price': product.price,
      'stock': product.stock,
      'category': product.category,
      'imageUrl': product.imageUrl,
    });
  }

  Future<void> deleteProduct(String id) async {
    await _firestore.collection('products').doc(id).delete();
  }

  Future<DocumentSnapshot> getProduct(String id) async {
    return await _firestore.collection('products').doc(id).get();
  }

  // ==================== ORDERS ====================

  Stream<QuerySnapshot> getOrdersStream({String? status}) {
    Query query = _firestore
        .collection('orders')
        .orderBy('orderDate', descending: true);

    if (status != null && status.isNotEmpty) {
      query = query.where('status', isEqualTo: status);
    }

    return query.snapshots();
  }

  Stream<QuerySnapshot> getUserOrders(String userId) {
    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('orderDate', descending: true)
        .snapshots();
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> verifyPayment(String orderId) async {
    await _firestore.collection('orders').doc(orderId).update({
      'paymentStatus': 'verified',
      'paymentVerifiedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==================== USERS ====================

  Stream<QuerySnapshot> getUsersStream({String? searchQuery}) {
    Query query = _firestore.collection('users');

    if (searchQuery != null && searchQuery.isNotEmpty) {
      query = query
          .where('name', isGreaterThanOrEqualTo: searchQuery)
          .where('name', isLessThanOrEqualTo: searchQuery + '\uf8ff');
    }

    return query.snapshots();
  }

  Future<DocumentSnapshot> getUser(String userId) async {
    return await _firestore.collection('users').doc(userId).get();
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(userId).update(data);
  }

  Future<void> makeAdmin(String userId) async {
    await _firestore.collection('users').doc(userId).update({
      'isAdmin': true,
      'userType': 'admin',
    });
  }

  // ==================== FEEDBACKS ====================

  Stream<QuerySnapshot> getFeedbacksStream({double? minRating}) {
    Query query = _firestore
        .collection('feedbacks')
        .orderBy('createdAt', descending: true);

    if (minRating != null && minRating > 0) {
      query = query.where('rating', isGreaterThanOrEqualTo: minRating);
    }

    return query.snapshots();
  }

  Future<void> deleteFeedback(String id) async {
    await _firestore.collection('feedbacks').doc(id).delete();
  }

  // ==================== STATS ====================

  Future<Map<String, dynamic>> getKPIs() async {
    final ordersSnapshot = await _firestore.collection('orders').get();
    final usersSnapshot = await _firestore.collection('users').get();
    final pendingOrders = await _firestore
        .collection('orders')
        .where('status', isEqualTo: 'pending')
        .get();

    double totalRevenue = 0;
    for (var doc in ordersSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['paymentStatus'] == 'verified') {
        totalRevenue += (data['totalAmount'] ?? 0).toDouble();
      }
    }

    return {
      'totalOrders': ordersSnapshot.size,
      'totalRevenue': totalRevenue,
      'activeUsers': usersSnapshot.size,
      'pendingOrders': pendingOrders.size,
      'lastUpdated': DateTime.now(),
    };
  }
}
