import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:ceptevar/data/security/password_hash.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  Future<Database> get database async {
    return _database ??= await _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final databasePath = join(await getDatabasesPath(), 'ecommerce.db');
    return openDatabase(
      databasePath,
      version: 7,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createSchema,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _dropLegacySchema(db);
          await _createSchema(db, newVersion);
          return;
        }
        if (oldVersion < 3) {
          await _addCreditCardCvcHash(db);
        }
        if (oldVersion < 4) {
          await _migrateProductImagePaths(db);
        }
        if (oldVersion < 5) {
          await _migrateUserPasswords(db);
        }
        if (oldVersion < 6) {
          await _backfillEmailVerificationRecords(db);
        }
        if (oldVersion < 7) {
          await _addOrderIdToProductReviews(db);
        }
      },
    );
  }

  Future<void> _addOrderIdToProductReviews(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name = 'product_reviews'",
    );
    if (tables.isEmpty) return;

    final columns = await db.rawQuery('PRAGMA table_info(product_reviews)');
    if (columns.any((column) => column['name'] == 'order_id')) return;

    await db.transaction((txn) async {
      await txn.execute('''
        CREATE TABLE product_reviews_v7 (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          product_id INTEGER NOT NULL,
          user_id INTEGER NOT NULL,
          order_id INTEGER,
          rating INTEGER NOT NULL CHECK(rating BETWEEN 1 AND 5),
          comment TEXT NOT NULL DEFAULT '',
          created_at TEXT NOT NULL,
          UNIQUE(product_id, user_id, order_id),
          FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE,
          FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
          FOREIGN KEY(order_id) REFERENCES orders(id) ON DELETE CASCADE
        )
      ''');
      await txn.execute('''
        INSERT INTO product_reviews_v7 (
          id, product_id, user_id, order_id, rating, comment, created_at
        )
        SELECT
          pr.id,
          pr.product_id,
          pr.user_id,
          (
            SELECT MAX(uo.order_id)
            FROM users_order uo
            WHERE uo.user_id = pr.user_id
              AND uo.product_id = pr.product_id
          ),
          pr.rating,
          pr.comment,
          pr.created_at
        FROM product_reviews pr
      ''');
      await txn.execute('DROP TABLE product_reviews');
      await txn.execute(
        'ALTER TABLE product_reviews_v7 RENAME TO product_reviews',
      );
      await txn.execute(
        'CREATE INDEX idx_reviews_product ON product_reviews(product_id)',
      );
      await txn.execute(
        'CREATE INDEX idx_reviews_order ON product_reviews(order_id)',
      );
    });
  }

  Future<void> _backfillEmailVerificationRecords(Database db) async {
    final requiredTables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name IN ('users', 'email_verifications')",
    );
    if (requiredTables.length < 2) return;

    final users = await db.query(
      'users',
      columns: ['email'],
      where: 'email_verified != ?',
      whereArgs: ['verified'],
    );
    final now = DateTime.now();

    for (final user in users) {
      final email = user['email']?.toString().trim().toLowerCase() ?? '';
      if (email.isEmpty) continue;

      final existing = await db.query(
        'email_verifications',
        columns: ['id'],
        where: 'LOWER(TRIM(email)) = ?',
        whereArgs: [email],
        limit: 1,
      );
      if (existing.isNotEmpty) continue;

      await db.insert('email_verifications', {
        'email': email,
        'verification_code': '654321',
        'is_verified': 'pending',
        'attempts': 0,
        'created_at': now.toIso8601String(),
        'expires_at': now.add(const Duration(minutes: 5)).toIso8601String(),
      });
    }
  }

  Future<void> _addCreditCardCvcHash(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'credit_card'",
    );
    if (tables.isEmpty) return;

    final columns = await db.rawQuery('PRAGMA table_info(credit_card)');
    final exists = columns.any((column) => column['name'] == 'cvc_hash');
    if (!exists) {
      await db.execute(
        "ALTER TABLE credit_card ADD COLUMN cvc_hash TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<void> _migrateUserPasswords(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'users'",
    );
    if (tables.isEmpty) return;

    final rows = await db.query('users', columns: ['id', 'password']);
    final now = DateTime.now().toIso8601String();
    for (final row in rows) {
      final id = row['id'];
      final password = row['password']?.toString() ?? '';
      if (id != null && !PasswordHash.isHashed(password)) {
        await db.update(
          'users',
          {
            'password': PasswordHash.hashPassword(password),
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
  }

  Future<void> _migrateProductImagePaths(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'products'",
    );
    if (tables.isEmpty) return;

    final rows = await db.query('products', columns: ['id', 'product_image_url']);
    for (final row in rows) {
      final id = row['id'];
      final currentPath = row['product_image_url']?.toString() ?? '';
      final normalizedPath = _normalizeProductAssetPath(currentPath);
      if (id != null && normalizedPath != currentPath) {
        await db.update(
          'products',
          {'product_image_url': normalizedPath},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
  }

  String _normalizeProductAssetPath(String value) {
    var imagePath = value.trim().replaceAll('\\', '/');
    while (imagePath.startsWith('/')) {
      imagePath = imagePath.substring(1);
    }

    if (imagePath.startsWith('Images/')) {
      imagePath = 'assets/$imagePath';
    }

    if (imagePath.startsWith('assets/Images/products/')) {
      return 'assets/Images/Products/' +
          imagePath.substring('assets/Images/products/'.length);
    }

    if (imagePath.startsWith('assets/Images/Products/')) {
      return imagePath;
    }

    if (imagePath.startsWith('assets/Images/')) {
      final fileName = imagePath.substring('assets/Images/'.length);
      if (!fileName.contains('/')) {
        return 'assets/Images/Products/$fileName';
      }
    }

    return imagePath;
  }

  Future<void> _dropLegacySchema(Database db) async {
    const tables = [
      'product_reviews',
      'phone_verifications',
      'email_verifications',
      'users_order',
      'users_credit_card',
      'users_address',
      'Users_Order',
      'Users-Credit-Card',
      'Users-Address',
      'orders',
      'Order',
      'products',
      'Products',
      'credit_card',
      'Credit-Card',
      'address',
      'Address',
      'users',
    ];

    for (final table in tables) {
      await db.execute('DROP TABLE IF EXISTS "' + table + '"');
    }
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name_surname TEXT NOT NULL,
        password TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE COLLATE NOCASE,
        phone_number TEXT NOT NULL UNIQUE,
        phone_verified TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        email_verified TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE address (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        city TEXT NOT NULL,
        district TEXT NOT NULL,
        neighbourhood TEXT NOT NULL,
        street_name TEXT NOT NULL,
        address_name TEXT NOT NULL,
        building_number TEXT NOT NULL,
        apartment_number TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE credit_card (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        provider TEXT NOT NULL,
        card_token TEXT NOT NULL UNIQUE,
        cvc_hash TEXT NOT NULL DEFAULT '',
        card_brand TEXT NOT NULL,
        last4 TEXT NOT NULL,
        expiry_month INTEGER NOT NULL,
        expiry_year INTEGER NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_name TEXT NOT NULL,
        product_price REAL NOT NULL,
        product_description TEXT NOT NULL,
        product_category TEXT NOT NULL,
        product_image_url TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_code TEXT NOT NULL UNIQUE,
        order_created_date TEXT NOT NULL,
        order_estimated_delivery TEXT NOT NULL,
        order_cargo_company TEXT NOT NULL,
        order_address INTEGER NOT NULL,
        order_status TEXT NOT NULL DEFAULT 'pending',
        order_delivered_date TEXT,
        FOREIGN KEY(order_address) REFERENCES address(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE users_address (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        address_id INTEGER NOT NULL,
        UNIQUE(user_id, address_id),
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY(address_id) REFERENCES address(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE users_credit_card (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        credit_card_id INTEGER NOT NULL,
        UNIQUE(user_id, credit_card_id),
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY(credit_card_id) REFERENCES credit_card(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE users_order (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        order_id INTEGER NOT NULL,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE RESTRICT,
        FOREIGN KEY(order_id) REFERENCES orders(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE email_verifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL,
        verification_code TEXT NOT NULL,
        is_verified TEXT NOT NULL DEFAULT 'pending',
        attempts INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        expires_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE phone_verifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        phone_number TEXT NOT NULL,
        verification_code TEXT NOT NULL,
        is_verified TEXT NOT NULL DEFAULT 'pending',
        attempts INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        expires_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE product_reviews (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        order_id INTEGER NOT NULL,
        rating INTEGER NOT NULL CHECK(rating BETWEEN 1 AND 5),
        comment TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        UNIQUE(product_id, user_id, order_id),
        FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY(order_id) REFERENCES orders(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_users_order_user ON users_order(user_id)');
    await db.execute('CREATE INDEX idx_users_order_order ON users_order(order_id)');
    await db.execute('CREATE INDEX idx_reviews_product ON product_reviews(product_id)');
    await db.execute('CREATE INDEX idx_reviews_order ON product_reviews(order_id)');

    await _seedProducts(db);
  }

  Future<void> _seedProducts(Database db) async {
    const products = [
      {
        'product_name': 'iPhone 14 Pro',
        'product_price': 59999.0,
        'product_description': 'Güçlü kamera sistemi ve yüksek performanslı akıllı telefon.',
        'product_category': 'Elektronik',
        'product_image_url': 'assets/Images/Products/Iphone-14-Pro.jpg',
      },
      {
        'product_name': 'Samsung Galaxy S23',
        'product_price': 39999.0,
        'product_description': 'Canlı ekranı ve gelişmiş kamerasıyla Android telefon.',
        'product_category': 'Elektronik',
        'product_image_url': 'assets/Images/Products/Samsung-Galaxy-S23.png',
      },
      {
        'product_name': 'MacBook Pro',
        'product_price': 74999.0,
        'product_description': 'Profesyonel işler için yüksek performanslı dizüstü bilgisayar.',
        'product_category': 'Elektronik',
        'product_image_url': 'assets/Images/Products/Macbook-Pro.jpeg',
      },
      {
        'product_name': 'Gömlek',
        'product_price': 899.0,
        'product_description': 'Günlük kullanıma uygun klasik kesim gömlek.',
        'product_category': 'Kıyafet',
        'product_image_url': 'assets/Images/Products/Gomlek.jpg',
      },
      {
        'product_name': 'Kazak',
        'product_price': 1299.0,
        'product_description': 'Soğuk havalar için rahat ve sıcak kazak.',
        'product_category': 'Kıyafet',
        'product_image_url': 'assets/Images/Products/Kazak.jpg',
      },
      {
        'product_name': 'Pantolon',
        'product_price': 1099.0,
        'product_description': 'Günlük kullanıma uygun rahat kesim pantolon.',
        'product_category': 'Kıyafet',
        'product_image_url': 'assets/Images/Products/Pantolon.png',
      },
      {
        'product_name': 'Koltuk',
        'product_price': 18999.0,
        'product_description': 'Modern tasarımlı ve konforlu salon koltuğu.',
        'product_category': 'Mobilya',
        'product_image_url': 'assets/Images/Products/Koltuk.png',
      },
      {
        'product_name': 'Gardırop',
        'product_price': 22999.0,
        'product_description': 'Geniş depolama alanına sahip gardırop.',
        'product_category': 'Mobilya',
        'product_image_url': 'assets/Images/Products/Gardrop.png',
      },
      {
        'product_name': 'Dambıl Seti',
        'product_price': 1499.0,
        'product_description': 'Ev egzersizleri için ayarlanabilir dambıl seti.',
        'product_category': 'Spor',
        'product_image_url': 'assets/Images/Products/Dumbell.jpg',
      },
      {
        'product_name': 'Monopoly',
        'product_price': 1299.0,
        'product_description': 'Aile ve arkadaşlarla oynanabilen klasik kutu oyunu.',
        'product_category': 'Oyuncak',
        'product_image_url': 'assets/Images/Products/Monopoly.png',
      },
      {
        'product_name': 'UNO',
        'product_price': 249.0,
        'product_description': 'Hızlı ve eğlenceli klasik kart oyunu.',
        'product_category': 'Oyuncak',
        'product_image_url': 'assets/Images/Products/Uno.jpg',
      },
    ];

    final batch = db.batch();
    for (final product in products) {
      batch.insert('products', product);
    }
    await batch.commit(noResult: true);
  }
}
