class TransactionModel {
  final String id;
  final String userId;
  final String fromCurrency;
  final String toCurrency;
  final double amount;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.userId,
    required this.fromCurrency,
    required this.toCurrency,
    required this.amount,
    required this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json, String documentId) {
    return TransactionModel(
      id: documentId,
      userId: json['userId'] ?? '',
      fromCurrency: json['fromCurrency'] ?? '',
      toCurrency: json['toCurrency'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      createdAt: (json['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'fromCurrency': fromCurrency,
      'toCurrency': toCurrency,
      'amount': amount,
      'createdAt': createdAt,
    };
  }
}