import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../store/product_models.dart' show kShippingFee;

/// Store-wide values an administrator can change without touching the code
/// (Admin Portal > Settings). They live in one Firestore document,
/// settings/site, and fall back to safe defaults until it is loaded.
class SiteSettings {
  SiteSettings._();
  static final SiteSettings instance = SiteSettings._();

  /// Flat shipping fee for orders that contain a physical product (RM).
  final ValueNotifier<double> shippingFee = ValueNotifier<double>(kShippingFee);

  /// Shipping is free when the subtotal reaches this amount. 0 = never free.
  final ValueNotifier<double> freeShippingOver = ValueNotifier<double>(0);

  bool _started = false;

  /// Starts listening once. Safe to call many times.
  void ensureStarted() {
    if (_started) return;
    _started = true;
    FirebaseFirestore.instance
        .collection('settings')
        .doc('site')
        .snapshots()
        .listen((snap) {
      final d = snap.data();
      if (d == null) return;
      shippingFee.value =
          ((d['shippingFee'] ?? kShippingFee) as num).toDouble();
      freeShippingOver.value = ((d['freeShippingOver'] ?? 0) as num).toDouble();
    }, onError: (Object e) {
      // Rules not published yet, or offline: keep the defaults.
      debugPrint('Site settings not loaded: $e');
    });
  }

  Future<void> save({
    required double shippingFee,
    required double freeShippingOver,
  }) {
    return FirebaseFirestore.instance.collection('settings').doc('site').set({
      'shippingFee': shippingFee,
      'freeShippingOver': freeShippingOver,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
