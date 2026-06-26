import 'package:ceptevar/data/database/database_helper.dart';

abstract class VerificationDao {
  Future<void> createEmailCode(String email, String code);
  Future<bool> verifyEmail(String email, String code);
  Future<void> createPhoneCode(String phoneNumber, String code);
  Future<bool> verifyPhone(String phoneNumber, String code);
  Future<bool> isPhoneVerified(String phoneNumber);
}
class VerificationDaoImpl implements VerificationDao {
  final DatabaseHelper _databaseHelper;

  VerificationDaoImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<void> createEmailCode(String email, String code) async {
    final db = await _databaseHelper.database;
    final now = DateTime.now();
    final normalizedEmail = email.trim().toLowerCase();

    await db.transaction((txn) async {
      await txn.delete(
        'email_verifications',
        where: 'LOWER(TRIM(email)) = ?',
        whereArgs: [normalizedEmail],
      );
      await txn.insert('email_verifications', {
        'email': normalizedEmail,
        'verification_code': code.trim(),
        'is_verified': 'pending',
        'attempts': 0,
        'created_at': now.toIso8601String(),
        'expires_at': now.add(const Duration(minutes: 5)).toIso8601String(),
      });
    });
  }

  Future<bool> verifyEmail(String email, String code) async {
    return _verify(
      table: 'email_verifications',
      ownerColumn: 'email',
      ownerValue: email.trim().toLowerCase(),
      code: code.trim(),
      caseInsensitiveOwner: true,
    );
  }

  Future<void> createPhoneCode(String phoneNumber, String code) async {
    final db = await _databaseHelper.database;
    final now = DateTime.now();
    await db.insert('phone_verifications', {
      'phone_number': phoneNumber,
      'verification_code': code,
      'is_verified': 'pending',
      'attempts': 0,
      'created_at': now.toIso8601String(),
      'expires_at': now.add(const Duration(minutes: 5)).toIso8601String(),
    });
  }

  Future<bool> verifyPhone(String phoneNumber, String code) async {
    return _verify(
      table: 'phone_verifications',
      ownerColumn: 'phone_number',
      ownerValue: phoneNumber,
      code: code,
    );
  }

  Future<bool> isPhoneVerified(String phoneNumber) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'phone_verifications',
      columns: ['id'],
      where: 'phone_number = ? AND is_verified = ?',
      whereArgs: [phoneNumber, 'verified'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> _verify({
    required String table,
    required String ownerColumn,
    required String ownerValue,
    required String code,
    bool caseInsensitiveOwner = false,
  }) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      table,
      where: caseInsensitiveOwner
          ? 'LOWER(TRIM($ownerColumn)) = ?'
          : '$ownerColumn = ?',
      whereArgs: [ownerValue],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return false;

    final record = rows.first;
    final id = record['id'] as int;
    final attempts = (record['attempts'] as int? ?? 0) + 1;
    final expiresAt = DateTime.tryParse(record['expires_at'].toString());
    final isValid = record['verification_code']?.toString() == code.trim() &&
        expiresAt != null &&
        expiresAt.isAfter(DateTime.now());

    await db.update(
      table,
      {
        'attempts': attempts,
        if (isValid) 'is_verified': 'verified',
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    return isValid;
  }
}
