import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Order {
  String id;
  String userId;
  List<Map<String, dynamic>> items;
  double totalAmount;
  String status;
  Map<String, dynamic> deliveryAddress;
  String paymentMethod;
  String paymentStatus;
  DateTime orderDate;
  DateTime? estimatedDelivery;
  String? notes;

  Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.orderDate,
    this.estimatedDelivery,
    this.notes,
  });

  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Order(
      id: doc.id,
      userId: data['userId'] ?? '',
      items: List<Map<String, dynamic>>.from(data['items'] ?? []),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
      deliveryAddress: Map<String, dynamic>.from(data['deliveryAddress'] ?? {}),
      paymentMethod: data['paymentMethod'] ?? 'COD',
      paymentStatus: data['paymentStatus'] ?? 'pending',
      orderDate: (data['orderDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      estimatedDelivery: (data['estimatedDelivery'] as Timestamp?)?.toDate(),
      notes: data['notes'],
    );
  }

  factory Order.fromMap(String id, Map<String, dynamic> data) {
    return Order(
      id: id,
      userId: data['userId'] ?? '',
      items: List<Map<String, dynamic>>.from(data['items'] ?? []),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
      deliveryAddress: Map<String, dynamic>.from(data['deliveryAddress'] ?? {}),
      paymentMethod: data['paymentMethod'] ?? 'COD',
      paymentStatus: data['paymentStatus'] ?? 'pending',
      orderDate: (data['orderDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      estimatedDelivery: (data['estimatedDelivery'] as Timestamp?)?.toDate(),
      notes: data['notes'],
    );
  }
}