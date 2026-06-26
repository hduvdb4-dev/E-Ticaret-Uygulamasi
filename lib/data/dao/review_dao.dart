import 'package:sqflite/sqflite.dart';
import 'package:ceptevar/data/database/database_helper.dart';

abstract class ReviewDao {
  Future<void> insert({required int productId, required int userId, required int orderId, required int rating, required String comment});
  Future<List<int>> getReviewedProductIdsForOrder(int userId, int orderId);
  Future<List<Map<String, dynamic>>> getRatingSummaries();
  Future<List<Map<String, dynamic>>> getByProductId(int productId);
}
class ReviewDaoImpl implements ReviewDao {
  final DatabaseHelper _databaseHelper;

  ReviewDaoImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<void> insert({
    required int productId,
    required int userId,
    required int orderId,
    required int rating,
    required String comment,
  }) async {
    final db = await _databaseHelper.database;
    await db.insert(
      'product_reviews',
      {
        'product_id': productId,
        'user_id': userId,
        'order_id': orderId,
        'rating': rating,
        'comment': comment,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<int>> getReviewedProductIdsForOrder(
    int userId,
    int orderId,
  ) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'product_reviews',
      columns: ['product_id'],
      where: 'user_id = ? AND order_id = ?',
      whereArgs: [userId, orderId],
    );
    return rows.map((row) => row['product_id'] as int).toList();
  }

  Future<List<Map<String, dynamic>>> getRatingSummaries() async {
    final db = await _databaseHelper.database;
    return db.rawQuery('''
      SELECT
        product_id,
        AVG(rating) AS average_rating,
        COUNT(*) AS review_count
      FROM product_reviews
      GROUP BY product_id
    ''');
  }

  Future<List<Map<String, dynamic>>> getByProductId(int productId) async {
    final db = await _databaseHelper.database;
    return db.rawQuery('''
      SELECT pr.*, u.name_surname AS user_name
      FROM product_reviews pr
      INNER JOIN users u ON u.id = pr.user_id
      WHERE pr.product_id = ?
      ORDER BY pr.id DESC
    ''', [productId]);
  }
}
