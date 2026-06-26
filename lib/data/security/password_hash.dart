import 'dart:convert';
import 'dart:math';

class PasswordHash {
  PasswordHash._();

  static const String _algorithm = 'sha256_iter';
  static const int _iterations = 4000;
  static const int _saltLength = 16;

  static const List<int> _k = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
    0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
    0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
    0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
    0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
    0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static bool isHashed(String value) {
    final parts = value.split(r'$');
    return parts.length == 4 && parts.first == _algorithm;
  }

  static String hashPassword(String password) {
    final salt = _randomBytes(_saltLength);
    final digest = _deriveDigest(password, salt, _iterations);

    return [
      _algorithm,
      _iterations.toString(),
      base64UrlEncode(salt),
      base64UrlEncode(digest),
    ].join(r'$');
  }

  static String hashIfNeeded(String password) {
    return isHashed(password) ? password : hashPassword(password);
  }

  static bool verifyPassword(String password, String storedPassword) {
    if (!isHashed(storedPassword)) {
      return storedPassword == password;
    }

    try {
      final parts = storedPassword.split(r'$');
      final iterations = int.parse(parts[1]);
      final salt = base64Url.decode(parts[2]);
      final expectedDigest = base64Url.decode(parts[3]);
      final actualDigest = _deriveDigest(password, salt, iterations);
      return _constantTimeEquals(actualDigest, expectedDigest);
    } catch (_) {
      return false;
    }
  }

  static List<int> _randomBytes(int length) {
    Random random;
    try {
      random = Random.secure();
    } catch (_) {
      random = Random(DateTime.now().microsecondsSinceEpoch);
    }

    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  static List<int> _deriveDigest(
    String password,
    List<int> salt,
    int iterations,
  ) {
    final passwordBytes = utf8.encode(password);
    var digest = _sha256([...salt, ...passwordBytes]);

    for (var i = 1; i < iterations; i++) {
      digest = _sha256([...digest, ...salt, ...passwordBytes]);
    }

    return digest;
  }

  static List<int> _sha256(List<int> input) {
    final bytes = List<int>.from(input);
    final bitLength = bytes.length * 8;
    bytes.add(0x80);

    while (bytes.length % 64 != 56) {
      bytes.add(0);
    }

    for (var i = 7; i >= 0; i--) {
      bytes.add((bitLength >> (8 * i)) & 0xff);
    }

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    for (var chunkStart = 0; chunkStart < bytes.length; chunkStart += 64) {
      final w = List<int>.filled(64, 0);

      for (var i = 0; i < 16; i++) {
        final j = chunkStart + i * 4;
        w[i] = _uint32(
          (bytes[j] << 24) |
              (bytes[j + 1] << 16) |
              (bytes[j + 2] << 8) |
              bytes[j + 3],
        );
      }

      for (var i = 16; i < 64; i++) {
        final s0 = _rightRotate(w[i - 15], 7) ^
            _rightRotate(w[i - 15], 18) ^
            (w[i - 15] >> 3);
        final s1 = _rightRotate(w[i - 2], 17) ^
            _rightRotate(w[i - 2], 19) ^
            (w[i - 2] >> 10);
        w[i] = _uint32(w[i - 16] + s0 + w[i - 7] + s1);
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = _rightRotate(e, 6) ^ _rightRotate(e, 11) ^ _rightRotate(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final temp1 = _uint32(h + s1 + ch + _k[i] + w[i]);
        final s0 = _rightRotate(a, 2) ^ _rightRotate(a, 13) ^ _rightRotate(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = _uint32(s0 + maj);

        h = g;
        g = f;
        f = e;
        e = _uint32(d + temp1);
        d = c;
        c = b;
        b = a;
        a = _uint32(temp1 + temp2);
      }

      h0 = _uint32(h0 + a);
      h1 = _uint32(h1 + b);
      h2 = _uint32(h2 + c);
      h3 = _uint32(h3 + d);
      h4 = _uint32(h4 + e);
      h5 = _uint32(h5 + f);
      h6 = _uint32(h6 + g);
      h7 = _uint32(h7 + h);
    }

    final digest = <int>[];
    for (final value in [h0, h1, h2, h3, h4, h5, h6, h7]) {
      digest
        ..add((value >> 24) & 0xff)
        ..add((value >> 16) & 0xff)
        ..add((value >> 8) & 0xff)
        ..add(value & 0xff);
    }

    return digest;
  }

  static int _rightRotate(int value, int amount) {
    return _uint32((value >> amount) | (value << (32 - amount)));
  }

  static int _uint32(int value) {
    return value & 0xffffffff;
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    var diff = a.length ^ b.length;
    final length = min(a.length, b.length);

    for (var i = 0; i < length; i++) {
      diff |= a[i] ^ b[i];
    }

    return diff == 0;
  }
}
