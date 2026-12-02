import '../models/transaction.dart';
import 'api_client.dart';
import '../demo/demo_store.dart';

class TransactionService {
  final _client = ApiClient();

  Future<List<Transaction>> getTransactions() async {
    if (kDemo) return DemoStore.instance.getTransactions();
    final data = await _client.get('/api/transactions') as List;
    return data.map((json) => Transaction.fromJson(json)).toList();
  }

  Future<void> updateTransaction(int id, Map<String, dynamic> data) async {
    if (kDemo) return DemoStore.instance.update(id, data);
    await _client.patch('/api/transactions/$id', data);
  }
}
