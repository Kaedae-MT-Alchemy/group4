import 'package:cloud_firestore/cloud_firestore.dart';

/// A card the learner chose to save for next time.
///
/// ONLY these safe details are stored (users/{uid}/paymentMethods/{id}):
/// brand, last four digits, expiry month and year, name on card.
/// The full card number and the CVC are NEVER stored anywhere. A real shop
/// stores a token from its payment provider instead; this demo has no
/// payment provider, so it keeps only the safe summary.
class SavedCard {
  final String id;
  final String brand;
  final String last4;
  final int expMonth;
  final int expYear; // four digits
  final String name;

  const SavedCard({
    required this.id,
    required this.brand,
    required this.last4,
    required this.expMonth,
    required this.expYear,
    required this.name,
  });

  String get expiry =>
      '${expMonth.toString().padLeft(2, '0')}/${(expYear % 100).toString().padLeft(2, '0')}';

  String get label => '$brand •••• $last4';

  bool get expired {
    final now = DateTime.now();
    return expYear < now.year || (expYear == now.year && expMonth < now.month);
  }

  factory SavedCard.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return SavedCard(
      id: doc.id,
      brand: (d['brand'] ?? 'Card') as String,
      last4: (d['last4'] ?? '') as String,
      expMonth: ((d['expMonth'] ?? 1) as num).toInt(),
      expYear: ((d['expYear'] ?? 2000) as num).toInt(),
      name: (d['name'] ?? '') as String,
    );
  }
}

class SavedCardService {
  SavedCardService._();
  static final SavedCardService instance = SavedCardService._();

  CollectionReference<Map<String, dynamic>> _col(String uid) => FirebaseFirestore
      .instance
      .collection('users')
      .doc(uid)
      .collection('paymentMethods');

  Stream<List<SavedCard>> forUser(String uid) {
    return _col(uid).snapshots().map((s) {
      final list = s.docs.map(SavedCard.fromDoc).toList();
      list.sort((a, b) => a.label.compareTo(b.label));
      return list;
    });
  }

  /// The same card saved twice is stored once (id = brand + last4 + expiry).
  Future<void> add(
    String uid, {
    required String brand,
    required String last4,
    required int expMonth,
    required int expYear,
    required String name,
  }) {
    return _col(uid).doc('${brand}_${last4}_${expMonth}_$expYear').set({
      'brand': brand,
      'last4': last4,
      'expMonth': expMonth,
      'expYear': expYear,
      'name': name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> remove(String uid, String cardId) => _col(uid).doc(cardId).delete();
}
