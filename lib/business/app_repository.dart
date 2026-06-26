import 'package:sqflite/sqflite.dart';
import 'package:ceptevar/data/dao/address_dao.dart';
import 'package:ceptevar/data/dao/credit_card_dao.dart';
import 'package:ceptevar/data/dao/order_dao.dart';
import 'package:ceptevar/data/dao/product_dao.dart';
import 'package:ceptevar/data/dao/review_dao.dart';
import 'package:ceptevar/data/dao/user_dao.dart';
import 'package:ceptevar/data/dao/verification_dao.dart';
import 'package:ceptevar/data/models/user.dart';
import 'package:ceptevar/data/models/session.dart';

class AppRepository {
  AppRepository._();

  static final UserDao _userDao = UserDaoImpl();
  static final ProductDao _productDao = ProductDaoImpl();
  static final AddressDao _addressDao = AddressDaoImpl();
  static final CreditCardDao _creditCardDao = CreditCardDaoImpl();
  static final OrderDao _orderDao = OrderDaoImpl();
  static final VerificationDao _verificationDao = VerificationDaoImpl();
  static final ReviewDao _reviewDao = ReviewDaoImpl();

  static const String emailSimulationCode = '654321';
  static const String phoneSimulationCode = '123456';

  static Future<List<dynamic>> fetchProducts() async {
    return _productDao.getAll();
  }

  static Map<String, dynamic> _normalizeProductData(Map<String, dynamic> data) {
    return {
      'product_name': data['product_name']?.toString().trim() ?? '',
      'product_price': data['product_price'],
      'product_description':
          data['product_description']?.toString().trim() ?? '',
      'product_category': data['product_category']?.toString() ?? '',
      'product_image_url': data['product_image_url']?.toString() ?? '',
    };
  }

  static Future<int> addProduct(Map<String, dynamic> data) async {
    return _productDao.insert(_normalizeProductData(data));
  }

  static Future<void> updateProduct(int id, Map<String, dynamic> data) async {
    await _productDao.update(id, _normalizeProductData(data));
  }

  static Future<void> deleteProduct(int id) async {
    await _productDao.delete(id);
  }

  static Future<List<dynamic>> fetchUsers() async {
    return _userDao.getAll();
  }

  static Future<User?> findUserByEmail(String email) async {
    return _userDao.getByEmail(email);
  }

  static Future<User?> loginUser(String email, String password) async {
    return _userDao.authenticate(email, password);
  }

  static Future<Map<String, dynamic>> registerUser(
    Map<String, dynamic> data,
  ) async {
    try {
      final normalizedData = Map<String, dynamic>.from(data);
      final email = data['email'].toString().trim().toLowerCase();
      normalizedData['email'] = email;

      await _userDao.insert(normalizedData);
      await _verificationDao.createEmailCode(email, emailSimulationCode);

      final user = await _userDao.getByEmail(email);
      if (user == null) {
        throw Exception('Kullanıcı kaydı oluşturulamadı');
      }
      return Map<String, dynamic>.from(user.toMap());
    } on DatabaseException catch (error) {
      final message = error.toString().toLowerCase();
      if (message.contains('users.email')) {
        throw Exception('Bu e-posta adresi zaten kullanımda');
      }
      if (message.contains('users.phone_number')) {
        throw Exception('Bu telefon numarası zaten kullanımda');
      }
      throw Exception('Kullanıcı kaydı oluşturulamadı');
    }
  }

  static Future<void> updateUser(int id, Map<String, dynamic> data) async {
    await _userDao.update(id, data);
  }

  static Future<Map<String, dynamic>> sendEmailVerificationCode(
    String email, {
    String? language,
  }) async {
    await _verificationDao.createEmailCode(email, emailSimulationCode);
    return {
      'success': true,
      'simulation_code': emailSimulationCode,
    };
  }

  static Future<Map<String, dynamic>> verifyEmail(
    String email,
    String verificationCode,
  ) async {
    final verified = await _verificationDao.verifyEmail(
      email,
      verificationCode,
    );
    if (!verified) {
      throw Exception('Doğrulama kodu hatalı veya süresi dolmuş');
    }
    await _userDao.setEmailVerified(email);
    if (Session.currentUser?.email == email) {
      Session.currentUser = Session.currentUser!.copyWith(
        emailVerified: 'verified',
      );
    }
    return {'success': true};
  }

  static Future<void> sendPhoneVerificationCode(String phoneNumber) async {
    await _verificationDao.createPhoneCode(phoneNumber, phoneSimulationCode);
  }

  static Future<bool> verifyPhone(
    String phoneNumber,
    String verificationCode,
  ) async {
    final verified = await _verificationDao.verifyPhone(
      phoneNumber,
      verificationCode,
    );
    if (verified) {
      await _userDao.setPhoneVerified(phoneNumber);
    }
    return verified;
  }

  static Future<bool> isPhoneVerified(String phoneNumber) async {
    return _verificationDao.isPhoneVerified(phoneNumber);
  }

  static Future<List<dynamic>> fetchAddresses() async {
    final userId = _currentUserId;
    return _addressDao.getByUserId(userId);
  }

  static Future<void> addAddress(Map<String, dynamic> data) async {
    await _addressDao.insertForUser(_currentUserId, data);
  }

  static Future<void> updateAddress(int id, Map<String, dynamic> data) async {
    await _addressDao.update(id, data);
  }

  static Future<void> deleteAddress(int id) async {
    await _addressDao.deleteForUser(_currentUserId, id);
  }

  static Future<List<dynamic>> fetchCreditCards() async {
    return _creditCardDao.getByUserId(_currentUserId);
  }

  static Future<Map<String, dynamic>> tokenizeCard({
    required int userId,
    required String cardHolderName,
    required String cardNumber,
    required int expireMonth,
    required int expireYear,
    required String cvc,
  }) async {
    final normalized = cardNumber.replaceAll(RegExp(r'\D'), '');
    final cleanCvc = cvc.replaceAll(RegExp(r'\D'), '');
    if (normalized.isEmpty || cleanCvc.length != 3) {
      throw Exception('Kart doğrulanamadı');
    }
    final brand = normalized.startsWith('4')
        ? 'Visa'
        : normalized.startsWith('5')
            ? 'Mastercard'
            : 'Banka Kartı';
    final last4 = normalized.length >= 4
        ? normalized.substring(normalized.length - 4)
        : normalized.padLeft(4, '0');
    return {
      'card_token':
          'local_${DateTime.now().microsecondsSinceEpoch}_$last4',
      'cvc_hash': _hashCvc(cleanCvc),
      'card_brand': brand,
      'last4': last4,
      'expiry_month': expireMonth,
      'expiry_year': expireYear,
    };
  }

  static Future<bool> verifyCardCvc(int cardId, String cvc) async {
    final cleanCvc = cvc.replaceAll(RegExp(r'\D'), '');
    if (cleanCvc.length != 3) return false;

    final cards = await _creditCardDao.getByUserId(_currentUserId);
    for (final card in cards) {
      if (card['id'] == cardId) {
        final storedHash = card['cvc_hash']?.toString() ?? '';
        return storedHash.isNotEmpty && storedHash == _hashCvc(cleanCvc);
      }
    }
    return false;
  }

  static String _hashCvc(String cvc) {
    var hash = 17;
    for (final codeUnit in cvc.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash.toRadixString(16);
  }

  static Future<void> addCreditCard(Map<String, dynamic> data) async {
    await _creditCardDao.insertForUser(_currentUserId, data);
  }

  static Future<void> updateCreditCard(
    int id,
    Map<String, dynamic> data,
  ) async {
    await _creditCardDao.update(id, data);
  }

  static Future<void> deleteCreditCard(int id) async {
    await _creditCardDao.deleteForUser(_currentUserId, id);
  }

  static Future<List<dynamic>> fetchOrders() async {
    return _orderDao.getByUserId(_currentUserId);
  }

  static Future<List<dynamic>> fetchAllOrdersForManagement() async {
    return _orderDao.getAllForManagement();
  }

  static Future<void> updateOrderStatus(int id, String status) async {
    const validStatuses = {
      'pending',
      'processing',
      'shipped',
      'delivered',
      'cancelled',
    };
    if (!validStatuses.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Geçersiz sipariş durumu');
    }
    await _orderDao.updateStatus(id, status);
  }

  static Future<void> addOrder(
    Map<String, dynamic> data, {
    int? cardId,
    double? amount,
    List<dynamic>? cartItems,
  }) async {
    if (cardId == null || amount == null || cartItems == null) {
      throw Exception('Sipariş bilgileri eksik');
    }
    final cards = await _creditCardDao.getByUserId(_currentUserId);
    if (!cards.any((card) => card['id'] == cardId)) {
      throw Exception('Ödeme kartı bulunamadı');
    }
    await _orderDao.insertWithProducts(
      userId: _currentUserId,
      order: data,
      cartItems: cartItems,
    );
  }

  static Future<List<int>> fetchUserOrderProductIds(
    int? orderId,
    int? userId,
  ) async {
    if (orderId == null || userId == null) return [];
    return _orderDao.getProductIds(orderId, userId);
  }

  static Future<void> submitProductReview({
    required String productId,
    required int orderId,
    required int rating,
    required String comment,
  }) async {
    await _reviewDao.insert(
      productId: int.parse(productId),
      userId: _currentUserId,
      orderId: orderId,
      rating: rating,
      comment: comment,
    );
  }

  static Future<List<int>> fetchUserReviewedProductIdsForOrder(
    int userId,
    int orderId,
  ) async {
    return _reviewDao.getReviewedProductIdsForOrder(userId, orderId);
  }

  static Future<Map<int, Map<String, dynamic>>>
      fetchProductRatingSummaries() async {
    final rows = await _reviewDao.getRatingSummaries();
    return {
      for (final row in rows)
        row['product_id'] as int: Map<String, dynamic>.from(row),
    };
  }

  static Future<List<dynamic>> getProductReviews(int productId) async {
    return _reviewDao.getByProductId(productId);
  }

  static int get _currentUserId {
    final userId = Session.currentUser?.id;
    if (userId == null) {
      throw Exception('Kullanıcı oturumu bulunamadı');
    }
    return userId;
  }
}
