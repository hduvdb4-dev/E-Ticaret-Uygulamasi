import 'package:sqflite/sqflite.dart';
import 'package:ceptevar/data/models/user.dart';
import 'package:ceptevar/data/security/password_hash.dart';
import 'package:ceptevar/data/database/database_helper.dart';

abstract class UserDao {
  Future<List<Map<String, dynamic>>> getAll();
  Future<User?> getByEmail(String email);
  Future<User?> authenticate(String email, String password);
  Future<int> insert(Map<String, dynamic> data);
  Future<void> update(int id, Map<String, dynamic> data);
  Future<void> setPhoneVerified(String phoneNumber);
  Future<void> setEmailVerified(String email);
  Future<void> delete(int id);
}
class UserDaoImpl implements UserDao {
  final DatabaseHelper _databaseHelper;

  UserDaoImpl({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getAll() async {
    final db = await _databaseHelper.database;
    return db.query('users', orderBy: 'id DESC');
  }

  Future<User?> getByEmail(String email) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  Future<User?> authenticate(String email, String password) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final userRow = Map<String, dynamic>.from(rows.first);
    final storedPassword = userRow['password']?.toString() ?? '';
    if (!PasswordHash.verifyPassword(password, storedPassword)) {
      return null;
    }

    if (!PasswordHash.isHashed(storedPassword)) {
      final hashedPassword = PasswordHash.hashPassword(password);
      await db.update(
        'users',
        {
          'password': hashedPassword,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [userRow['id']],
      );
      userRow['password'] = hashedPassword;
    }

    return User.fromMap(userRow);
  }

  Future<int> insert(Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    final now = DateTime.now().toIso8601String();
    return db.insert('users', {
      'name_surname': data['name_surname'] ?? data['nameSurname'] ?? '',
      'password': PasswordHash.hashIfNeeded(
        (data['password'] ?? '').toString(),
      ),
      'email': data['email'] ?? '',
      'phone_number': data['phone_number'] ?? data['phoneNumber'] ?? '',
      'phone_verified': data['phone_verified'] ?? 'pending',
      'email_verified': data['email_verified'] ?? 'pending',
      'created_at': data['created_at'] ?? now,
      'updated_at': now,
    });
  }

  Future<void> update(int id, Map<String, dynamic> data) async {
    final db = await _databaseHelper.database;
    final values = <String, Object?>{
      if (data.containsKey('name_surname')) 'name_surname': data['name_surname'],
      if (data.containsKey('password'))
        'password': PasswordHash.hashIfNeeded(
          (data['password'] ?? '').toString(),
        ),
      if (data.containsKey('email')) 'email': data['email'],
      if (data.containsKey('phone_number')) 'phone_number': data['phone_number'],
      if (data.containsKey('phone_verified')) 'phone_verified': data['phone_verified'],
      if (data.containsKey('email_verified')) 'email_verified': data['email_verified'],
      'updated_at': DateTime.now().toIso8601String(),
    };
    await db.update('users', values, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setPhoneVerified(String phoneNumber) async {
    final db = await _databaseHelper.database;
    await db.update(
      'users',
      {
        'phone_verified': 'verified',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'phone_number = ?',
      whereArgs: [phoneNumber],
    );
  }

  Future<void> setEmailVerified(String email) async {
    final db = await _databaseHelper.database;
    await db.update(
      'users',
      {
        'email_verified': 'verified',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'email = ?',
      whereArgs: [email],
    );
  }

  Future<void> delete(int id) async {
    final db = await _databaseHelper.database;
    await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }
}
