import 'package:ceptevar/data/models/product.dart';
import 'package:ceptevar/data/database/database_helper.dart';

abstract class ProductDao {
  Future<List<Map<String, dynamic>>> getAll();
  Future<int> insert(Map<String, dynamic> data);
  Future<void> update(int id, Map<String, dynamic> data);
  Future<void> delete(int id);
  Future<List<Product>> getByIds(List<int> ids);
}
class ProductDaoImpl implements ProductDao {
  final DatabaseHelper _databaseHelper;

  ProductDaoImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getAll() async {
    final db = await _databaseHelper.database;
    return db.query('products', orderBy: 'id ASC');
  }

  Future<int> insert(Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    return db.insert('products', data);
  }

  Future<void> update(int id, Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    await db.update('products', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(int id) async {
    final db = await _databaseHelper.database;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Product>> getByIds(List<int> ids) async {
    if (ids.isEmpty) return [];
    final db = await _databaseHelper.database;
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = await db.query(
      'products',
      where: 'id IN ($placeholders)',
      whereArgs: ids,
    );
    return rows.map(Product.fromMap).toList();
  }
}
