import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/business/phone_verification_service.dart';
import 'package:ceptevar/data/models/session.dart';
import 'package:ceptevar/router/app_router.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';

class PhoneVerificationScreen extends StatefulWidget {
  final String phoneNumber;
  final Map<String, dynamic> userData; // Kayıt verileri
  final bool registerUserOnSuccess;
  
  const PhoneVerificationScreen({
    super.key,
    required this.phoneNumber,
    required this.userData,
    required this.registerUserOnSuccess,
  });

  @override
  State<PhoneVerificationScreen> createState() => _PhoneVerificationScreenState();
}

class _PhoneVerificationScreenState extends State<PhoneVerificationScreen>
    with TickerProviderStateMixin {
  final List<TextEditingController> _codeControllers = List.generate(
    6,
    (index) => TextEditingController(),
  );
  
  final List<FocusNode> _focusNodes = List.generate(
    6,
    (index) => FocusNode(),
  );
  
  bool _isLoading = false;
  bool _isResending = false;
  bool _isRegistrationCompleted = false; // Kayıt tamamlandı mı kontrolü
  int _countdown = 0;
  Timer? _timer;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  @override
  void initState() {
    super.initState();
    _startCountdown();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    _animationController.forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animationController.dispose();
    for (var controller in _codeControllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startCountdown() {
    setState(() {
      _countdown = 60; // 60 saniye
    });
    
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_countdown > 0) {
            _countdown--;
          } else {
            timer.cancel();
          }
        });
      } else {
        timer.cancel();
      }
    });
  }

  String _maskPhoneNumber(String phoneNumber) {
    if (phoneNumber.length <= 2) return phoneNumber;
    return '${'*' * (phoneNumber.length - 2)}${phoneNumber.substring(phoneNumber.length - 2)}';
  }

  void _onCodeChanged(String value, int index) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    
    // Tüm kodlar girildi mi kontrol et ve kayıt tamamlanmamışsa doğrula
    if (_codeControllers.every((controller) => controller.text.isNotEmpty) &&
        !_isRegistrationCompleted &&
        !_isLoading) {
      _verifyCode();
    }
  }

  Future<void> _verifyCode() async {
    if (_isRegistrationCompleted || _isLoading) {
      return;
    }

    final verificationCode = _codeControllers
        .map((controller) => controller.text)
        .join();

    if (verificationCode.length != 6) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final isVerified = await PhoneVerificationService.verifyCode(
        widget.phoneNumber,
        verificationCode,
      );

      if (isVerified) {
        await _completeVerification();
      } else if (mounted) {
        CustomDialog.showError(
          context: context,
          title: 'Doğrulama Hatası',
          message:
              'Kod hatalı. Simülasyon kodu: '
              '${PhoneVerificationService.simulationCode}',
        );
      }
    } catch (e) {
      if (mounted) {
        CustomDialog.showError(
          context: context,
          title: 'Hata',
          message: 'Kod doğrulanırken bir hata oluştu: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _completeVerification() async {
    if (_isRegistrationCompleted) {
      return;
    }

    try {
      if (widget.registerUserOnSuccess) {
        await AppRepository.registerUser({
          ...widget.userData,
          'phone_verified': 'verified',
        });
      } else if (Session.currentUser != null) {
        Session.currentUser = Session.currentUser!.copyWith(
          phoneVerified: 'verified',
        );
      }

      _isRegistrationCompleted = true;

      if (mounted) {
        CustomDialog.showSuccess(
          context: context,
          title: 'Başarılı',
          message: widget.registerUserOnSuccess
              ? 'Hesabınız başarıyla oluşturuldu! Giriş yapabilirsiniz.'
              : 'Telefon numaranız simülasyon ile doğrulandı.',
          onButtonPressed: () {
            if (widget.registerUserOnSuccess) {
              AppNavigation.goLogin();
            } else {
              Navigator.of(context).pop(true);
            }
          },
        );
      }
    } catch (e) {
      if (mounted) {
        CustomDialog.showError(
          context: context,
          title: widget.registerUserOnSuccess ? 'Kayıt Hatası' : 'Hata',
          message: widget.registerUserOnSuccess
              ? 'Hesap oluşturulurken bir hata oluştu: $e'
              : 'Telefon doğrulaması tamamlanamadı: $e',
        );
      }
    }
  }

  Future<void> _resendCode() async {
    if (_countdown > 0) return;

    setState(() {
      _isResending = true;
    });

    try {
      await PhoneVerificationService.sendCode(widget.phoneNumber);

      if (mounted) {
        _startCountdown();
        CustomDialog.showSuccess(
          context: context,
          title: 'Kod Hazır',
          message:
              'Simülasyon kodu: '
              '${PhoneVerificationService.simulationCode}',
        );
      }
    } catch (e) {
      if (mounted) {
        CustomDialog.showError(
          context: context,
          title: 'Hata',
          message: 'Simülasyon kodu hazırlanamadı: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isResending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Telefon Doğrulama',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 40),
            
            // Basit telefon ikonu
            Icon(
              Icons.phone_android,
              size: 60,
              color: const Color(0xFF1877F2),
            ),
            
            const SizedBox(height: 30),
            
            // Başlık
            const Text(
              'Doğrulama Kodu',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            
            const SizedBox(height: 10),
            
            // Açıklama
            Text(
              '${_maskPhoneNumber(widget.phoneNumber)} numarası için '
              'simülasyon kodu hazırlandı',
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF1877F2).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Test kodu: ${PhoneVerificationService.simulationCode}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF1877F2),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Basit kod girişi
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(6, (index) {
                return Container(
                  width: 45,
                  height: 55,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _focusNodes[index].hasFocus
                          ? const Color(0xFF1877F2)
                          : Colors.grey.shade300,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: _codeControllers[index],
                    focusNode: _focusNodes[index],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(1),
                    ],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (value) => _onCodeChanged(value, index),
                  ),
                );
              }),
            ),
            
            const SizedBox(height: 40),
            
            // Doğrula butonu
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (_isLoading || _isRegistrationCompleted) ? null : _verifyCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1877F2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Doğrula',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Yeniden gönder
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Kod gelmedi mi? ',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                  ),
                ),
                GestureDetector(
                  onTap: _countdown > 0 ? null : _resendCode,
                  child: Text(
                    _countdown > 0
                        ? 'Yeniden gönder (${_countdown}s)'
                        : 'Yeniden gönder',
                    style: TextStyle(
                      color: _countdown > 0
                          ? Colors.grey.shade400
                          : const Color(0xFF1877F2),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      decoration: _countdown > 0
                          ? TextDecoration.none
                          : TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
            
            if (_isResending) ...[
              const SizedBox(height: 20),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1877F2)),
              ),
            ],
            
            const Spacer(),
            
            // Basit bilgi
            Text(
              'Bu doğrulama yalnızca proje simülasyonudur',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
