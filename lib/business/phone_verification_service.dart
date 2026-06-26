import 'package:ceptevar/business/app_repository.dart';

class PhoneVerificationService {
  static const String simulationCode = AppRepository.phoneSimulationCode;

  static Future<void> sendCode(String phoneNumber) async {
    await AppRepository.sendPhoneVerificationCode(phoneNumber);
  }

  static Future<bool> verifyCode(
    String phoneNumber,
    String verificationCode,
  ) async {
    return AppRepository.verifyPhone(phoneNumber, verificationCode);
  }

  static Future<bool> isVerified(String phoneNumber) async {
    return AppRepository.isPhoneVerified(phoneNumber);
  }
}
