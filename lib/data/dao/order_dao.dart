import 'package:ceptevar/data/database/database_helper.dart';

abstract class OrderDao {
  Future<List<Map<String, dynamic>>> getByUserId(int userId);
  Future<List<Map<String, dynamic>>> getAllForManagement();
  Future<void> updateStatus(int id, String status);
  Future<int> insertWithProducts({required int userId, required Map<String, dynamic> order, required List<dynamic> cartItems});
  Future<List<Map<String, dynamic>>> getRelations();
  Future<List<int>> getProductIds(int orderId, int userId);
  Future<void> update(int id, Map<String, dynamic> data);
  Future<void> delete(int id);
}
class OrderDaoImpl implements OrderDao {
  final DatabaseHelper _databaseHelper;

  OrderDaoImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getByUserId(int userId) async {
    final db = await _databaseHelper.database;
    return db.rawQuery('''
      SELECT DISTINCT o.*
      FROM orders o
      INNER JOIN users_order uo ON uo.order_id = o.id
      WHERE uo.user_id = ?
      ORDER BY o.id DESC
    ''', [userId]);
  }

  Future<List<Map<String, dynamic>>> getAllForManagement() async {
    final db = await _databaseHelper.database;
    return db.rawQuery('''
      SELECT
        o.*,
        u.name_surname AS user_name,
        u.email AS user_email,
        COUNT(uo.product_id) AS product_count
      FROM orders o
      LEFT JOIN users_order uo ON uo.order_id = o.id
      LEFT JOIN users u ON u.id = uo.user_id
      GROUP BY o.id
      ORDER BY o.id DESC
    ''');
  }

  Future<void> updateStatus(int id, String status) async {
    final db = await _databaseHelper.database;
    await db.update(
      'orders',
      {
        'order_status': status,
        'order_delivered_date':
            status == 'delivered' ? DateTime.now().toIso8601String() : null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> insertWithProducts({
    required int userId,
    required Map<String, dynamic> order,
    required List<dynamic> cartItems,
  }) async {
    final db = await _databaseHelper.database;
    return db.transaction((txn) async {
      final orderId = await txn.insert('orders', {
        'order_code': order['order_code'],
        'order_created_date': order['order_created_date'],
        'order_estimated_delivery': order['order_estimated_delivery'],
        'order_cargo_company': order['order_cargo_company'],
        'order_address': order['order_address'],
        'order_status': order['order_status'] ?? 'pending',
        'order_delivered_date': order['order_delivered_date'],
      });

      for (final item in cartItems) {
        final product = Map<String, dynamic>.from(item['product'] as Map);
        final productId = int.tryParse(product['id'].toString());
        if (productId == null) continue;
        await txn.insert('users_order', {
          'user_id': userId,
          'product_id': productId,
          'order_id': orderId,
        });
      }
      return orderId;
    });
  }

  Future<List<Map<String, dynamic>>> getRelations() async {
    final db = await _databaseHelper.database;
    return db.query('users_order');
  }

  Future<List<int>> getProductIds(int orderId, int userId) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'users_order',
      columns: ['product_id'],
      where: 'order_id = ? AND user_id = ?',
      whereArgs: [orderId, userId],
    );
    return rows.map((row) => row['product_id'] as int).toList();
  }

  Future<void> update(int id, Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    await db.update('orders', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(int id) async {
    final db = await _databaseHelper.database;
    await db.delete('orders', where: 'id = ?', whereArgs: [id]);
  }
}
