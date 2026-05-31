import 'package:cloud_firestore/cloud_firestore.dart';

class DeliveryTrackingService {
  static final _fs = FirebaseFirestore.instance;

  static Stream<Map<String, dynamic>?> streamOrderLocation(String orderId) {
    return _fs
        .collection('delivery_tracking')
        .doc(orderId)
        .snapshots()
        .map((snap) => snap.exists ? snap.data() : null);
  }

  static Future<void> updateMyLocation(
    String orderId,
    String riderId,
    double lat,
    double lng,
  ) {
    return _fs.collection('delivery_tracking').doc(orderId).set(
      {
        'rider_id': riderId,
        'lat': lat,
        'lng': lng,
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
