import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _collection => 
      _firestore.collection('transactions');

  String get currentUserId {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Пользователь не авторизован');
    return user.uid;
  }

  Future<void> addTransaction(String from, String to, double amount) async {
    final newTransaction = TransactionModel(
      id: '',
      userId: currentUserId,
      fromCurrency: from,
      toCurrency: to,
      amount: amount,
      createdAt: DateTime.now(),
    );

    await _collection.add(newTransaction.toJson());
  }

  Stream<List<TransactionModel>> getTransactionsStream({String? currencyFilter, int limit = 10}) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    Query query = _firestore
        .collection('transactions')
        .where('userId', isEqualTo: user.uid);

    if (currencyFilter != null) {
      query = query.where('fromCurrency', isEqualTo: currencyFilter);
    }

    return query
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                // ИСПРАВЛЕНО: fromMap заменено на fromJson
                TransactionModel.fromJson(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  Future<void> updateTransactionAmount(String transactionId, double newAmount) async {
    await _collection.doc(transactionId).update({
      'amount': newAmount,
    });
  }

  Future<void> deleteTransaction(String transactionId) async {
    await _collection.doc(transactionId).delete();
  }
}