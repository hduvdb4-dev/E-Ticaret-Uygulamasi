import 'package:ceptevar/data/database/database_helper.dart';

abstract class CreditCardDao {
  Future<List<Map<String, dynamic>>> getByUserId(int userId);
  Future<int> insertForUser(int userId, Map<String, dynamic> data);
  Future<void> update(int id, Map<String, dynamic> data);
  Future<void> deleteForUser(int userId, int cardId);
  Future<List<Map<String, dynamic>>> getRelations();
}
class CreditCardDaoImpl implements CreditCardDao {
  final DatabaseHelper _databaseHelper;

  CreditCardDaoImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getByUserId(int userId) async {
    final db = await _databaseHelper.database;
    return db.query(
      'credit_card',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_default DESC, id DESC',
    );
  }

  Future<int> insertForUser(int userId, Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    return db.transaction((txn) async {
      final isDefault = data['is_default'] == true || data['is_default'] == 1;
      if (isDefault) {
        await txn.update(
          'credit_card',
          {'is_default': 0},
          where: 'user_id = ?',
          whereArgs: [userId],
        );
      }
      final now = DateTime.now().toIso8601String();
      final cardId = await txn.insert('credit_card', {
        'user_id': userId,
        'provider': data['provider'] ?? 'local',
        'card_token': data['card_token'],
        'cvc_hash': data['cvc_hash'] ?? '',
        'card_brand': data['card_brand'] ?? 'Kart',
        'last4': data['last4'],
        'expiry_month': data['expiry_month'],
        'expiry_year': data['expiry_year'],
        'is_default': isDefault ? 1 : 0,
        'created_at': now,
        'updated_at': now,
      });
      await txn.insert('users_credit_card', {
        'user_id': userId,
        'credit_card_id': cardId,
      });
      return cardId;
    });
  }

  Future<void> update(int id, Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    final values = Map<String, Object?>.from(data);
    if (values['is_default'] is bool) {
      values['is_default'] = values['is_default'] == true ? 1 : 0;
    }
    values['updated_at'] = DateTime.now().toIso8601String();
    await db.update('credit_card', values, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteForUser(int userId, int cardId) async {
    final db = await _databaseHelper.database;
    await db.delete(
      'credit_card',
      where: 'id = ? AND user_id = ?',
      whereArgs: [cardId, userId],
    );
  }

  Future<List<Map<String, dynamic>>> getRelations() async {
    final db = await _databaseHelper.database;
    return db.query('users_credit_card');
  }
}
