import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OrderService {
  static Future<String?> placeOrder(
    List<Map<String, dynamic>> items,
    double total,
    Map<String, dynamic> address, {
    String paymentMethod = "cod",
    bool isPaid = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("User not logged in");

    // ✅ Auto-generate order doc ID — never empty
    final orderRef = FirebaseFirestore.instance.collection('orders').doc();
    print("📝 Creating order: ${orderRef.id} for uid: ${user.uid}");

    final normalizedItems = items.map((item) {
      return {
        'productId': (item['productId'] ?? '').toString(),
        'name': (item['name'] ?? '').toString(),
        'price': item['price'] ?? 0,
        'quantity': item['quantity'] ?? 1,
        'image': (item['image'] ?? '').toString(),
        'color': (item['color'] ?? '').toString(),
        'colorHex': (item['colorHex'] ?? '').toString(),
        'size': (item['size'] ?? '').toString(),
      };
    }).toList();

    final orderData = <String, dynamic>{
      'orderId': orderRef.id,
      'userId': user.uid,
      'userEmail': user.email ?? '',
      'items': normalizedItems,
      'total': total,
      'status': 'pending',
      'paymentMethod': paymentMethod,
      'isPaid': isPaid,
      'name': (address['name'] ?? '').toString(),
      'phone': (address['phone'] ?? '').toString(),
      'address': (address['address'] ?? '').toString(),
      'city': (address['city'] ?? '').toString(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (isPaid) {
      orderData['paidAt'] = FieldValue.serverTimestamp();
    }

    await orderRef.set(orderData);
    print("✅ Order created: ${orderRef.id}");

    // ✅ Clear cart using uid — consistent with CartService
    try {
      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid) // ✅ always uid
          .collection('cart');

      final snapshot = await cartRef.get();
      if (snapshot.docs.isNotEmpty) {
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        print("🧹 Cart cleared for uid: ${user.uid}");
      }
    } catch (e) {
      print("⚠️ Cart clear failed (non-fatal): $e");
    }

    return orderRef.id;
  }
}
