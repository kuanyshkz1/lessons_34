import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../repositories/transaction_repository.dart';
import '../models/transaction_model.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TransactionRepository _repository = TransactionRepository();
  String? _selectedCurrency;
  
  // Добавили переменную для пагинации
  int _currentLimit = 10;

  void _showEditDialog(BuildContext context, TransactionModel tx) {
    final controller = TextEditingController(text: tx.amount.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Изменить сумму'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Новая сумма'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              final newAmount = double.tryParse(controller.text) ?? tx.amount;
              _repository.updateTransactionAmount(tx.id, newAmount);
              Navigator.pop(context);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('История обменов'),
        actions: [
          // Бонус: Кнопка выхода, чтобы можно было проверять разных юзеров!
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: ['Все', 'USD', 'EUR', 'KZT', 'RUB'].map((currency) {
                final isAll = currency == 'Все';
                final isSelected = isAll 
                    ? _selectedCurrency == null 
                    : _selectedCurrency == currency;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: ChoiceChip(
                    label: Text(currency),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCurrency = isAll ? null : currency;
                        // Сбрасываем лимит при смене фильтра
                        _currentLimit = 10; 
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<TransactionModel>>(
              // Передаем наш лимит в репозиторий
              stream: _repository.getTransactionsStream(
                currencyFilter: _selectedCurrency, 
                limit: _currentLimit,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Ошибка: ${snapshot.error}'));
                }

                final transactions = snapshot.data ?? [];

                if (transactions.isEmpty) {
                  return const Center(child: Text('Транзакций нет'));
                }

                return ListView.builder(
                  // Увеличиваем количество элементов на 1 для кнопки "Загрузить еще"
                  itemCount: transactions.length + 1,
                  itemBuilder: (context, index) {
                    // Если мы дошли до конца списка, показываем кнопку
                    if (index == transactions.length) {
                      // Показываем кнопку только если вернулось столько же элементов, сколько мы просили
                      // (если их меньше, значит мы достигли конца базы)
                      if (transactions.length >= _currentLimit) {
                        return TextButton(
                          onPressed: () {
                            setState(() {
                              _currentLimit += 10; // Подгружаем еще 10
                            });
                          },
                          child: const Text('Загрузить ещё'),
                        );
                      } else {
                        return const SizedBox(height: 20); // Просто пустое место в самом конце
                      }
                    }

                    final tx = transactions[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.currency_exchange)),
                        title: Text('${tx.amount} ${tx.fromCurrency} ➡️ ${tx.toCurrency}'),
                        subtitle: Text('${tx.createdAt.day}.${tx.createdAt.month}.${tx.createdAt.year}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _showEditDialog(context, tx),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _repository.deleteTransaction(tx.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final currencies = ['USD', 'EUR', 'KZT', 'RUB'];
          final randomCurrency = currencies[DateTime.now().second % currencies.length];
          _repository.addTransaction(randomCurrency, 'GBP', 100.0);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}