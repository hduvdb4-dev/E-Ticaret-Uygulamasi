import 'package:ceptevar/data/database/database_helper.dart';

abstract class AddressDao {
  Future<List<Map<String, dynamic>>> getByUserId(int userId);
  Future<int> insertForUser(int userId, Map<String, dynamic> data);
  Future<void> update(int id, Map<String, dynamic> data);
  Future<void> deleteForUser(int userId, int addressId);
  Future<List<Map<String, dynamic>>> getRelations();
}
class AddressDaoImpl implements AddressDao {
  final DatabaseHelper _databaseHelper;

  AddressDaoImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getByUserId(int userId) async {
    final db = await _databaseHelper.database;
    return db.rawQuery('''
      SELECT a.*
      FROM address a
      INNER JOIN users_address ua ON ua.address_id = a.id
      WHERE ua.user_id = ?
      ORDER BY a.id DESC
    ''', [userId]);
  }

  Future<int> insertForUser(int userId, Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    return db.transaction((txn) async {
      final addressId = await txn.insert('address', {
        'city': data['city'] ?? '',
        'district': data['district'] ?? '',
        'neighbourhood': data['neighbourhood'] ?? '',
        'street_name': data['street_name'] ?? '',
        'address_name': data['address_name'] ?? '',
        'building_number': data['building_number']?.toString() ?? '',
        'apartment_number': data['apartment_number']?.toString() ?? '',
      });
      await txn.insert('users_address', {
        'user_id': userId,
        'address_id': addressId,
      });
      return addressId;
    });
  }

  Future<void> update(int id, Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    await db.update('address', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteForUser(int userId, int addressId) async {
    final db = await _databaseHelper.database;
    await db.transaction((txn) async {
      await txn.delete(
        'users_address',
        where: 'user_id = ? AND address_id = ?',
        whereArgs: [userId, addressId],
      );
      await txn.delete('address', where: 'id = ?', whereArgs: [addressId]);
    });
  }

  Future<List<Map<String, dynamic>>> getRelations() async {
    final db = await _databaseHelper.database;
    return db.query('users_address');
  }
}
