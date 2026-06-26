import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/data/models/session.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';
import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/ui/formatters/unicode_text_input_formatter.dart';

class AddCreditCardScreen extends StatefulWidget {
  final bool fromCheckout;
  
  const AddCreditCardScreen({Key? key, this.fromCheckout = false}) : super(key: key);

  @override
  State<AddCreditCardScreen> createState() => _AddCreditCardScreenState();
}

class _AddCreditCardScreenState extends State<AddCreditCardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardholderController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _cardholderController.dispose();
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  Future<void> _saveCreditCard() async {
    if (Session.currentUser?.id == null) {
      if (mounted) {
        CustomDialog.showError(
          context: context,
          title: LanguageService.translate('Hata'),
          message: LanguageService.translate('Kart eklemek için önce giriş yapmalısınız.'),
          buttonText: LanguageService.translate('Tamam'),
        );
      }
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final cleanNumber = _cardNumberController.text.replaceAll(' ', '');
      final expiry = _parseExpiry(_expiryController.text);
      // Kart numarası cihazda saklanmadan yerel bir demo tokenı üretilir.
      final tokenized = await AppRepository.tokenizeCard(
        userId: Session.currentUser!.id!,
        cardHolderName: _cardholderController.text.trim(),
        cardNumber: cleanNumber,
        expireMonth: expiry['month']!,
        expireYear: expiry['year']!,
        cvc: _cvvController.text,
      );

      // 2) Token bilgisiyle kartı kaydet
      await AppRepository.addCreditCard({
        'user_id': Session.currentUser!.id,
        'provider': 'local_simulation',
        'card_token': tokenized['card_token'],
        'cvc_hash': tokenized['cvc_hash'],
        'card_brand': tokenized['card_brand'],
        'last4': tokenized['last4'],
        'expiry_month': tokenized['expiry_month'],
        'expiry_year': tokenized['expiry_year'],
        'is_default': true,
      });

      if (mounted) {
        CustomDialog.showSuccess(
          context: context,
          title: LanguageService.translate('Başarılı!'),
          message: LanguageService.translate('Kart başarıyla eklendi'),
          buttonText: LanguageService.translate('Tamam'),
          onButtonPressed: () {
            if (widget.fromCheckout) {
              // Checkout sayfasından geldiyse true döndür
              Navigator.pop(context, true);
            } else {
              // Normal sayfadan geldiyse sadece kapat
              Navigator.pop(context);
            }
          },
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        
        // Yerel kayıt hatalarını kullanıcı dostu hale getir
        if (errorMessage.contains('Bu kart zaten eklenmiş')) {
          errorMessage = LanguageService.translate('Girilen kart zaten sistemde kayıtlıdır.');
        } else if (errorMessage.contains('Kart tokenleştirme başarısız')) {
          errorMessage = LanguageService.translate('Kart bilgileri doğrulanamadı. Lütfen bilgileri kontrol edin.');
        } else if (errorMessage.contains('Kart doğrulanamadı')) {
          errorMessage = LanguageService.translate('Kart bilgileri doğrulanamadı. Lütfen bilgileri kontrol edin.');
        } else if (errorMessage.contains('Kredi kartı eklenemedi')) {
          errorMessage = LanguageService.translate('Kart eklenirken bir hata oluştu. Lütfen tekrar deneyin.');
        } else {
          // Genel hata mesajı
          errorMessage = LanguageService.translate('Beklenmedik bir hata oluştu. Lütfen tekrar deneyin.');
        }
        
        CustomDialog.showError(
          context: context,
          title: LanguageService.translate('Hata'),
          message: errorMessage,
          buttonText: LanguageService.translate('Tamam'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(LanguageService.translate('Kart Ekle')),
        backgroundColor: const Color(0xFF6B73FF),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _cardholderController,
                              inputFormatters: const [UnicodeTextInputFormatter()],
                              decoration: InputDecoration(
                                labelText: LanguageService.translate('Kart Sahibi'),
                                border: const OutlineInputBorder(),
                                hintText: LanguageService.translate('Ad Soyad'),
                              ),
                              textCapitalization: TextCapitalization.words,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return LanguageService.translate('Kart sahibinin adı zorunludur');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _cardNumberController,
                              decoration: InputDecoration(
                                labelText: LanguageService.translate('Kart Numarası'),
                                border: const OutlineInputBorder(),
                                hintText: LanguageService.translate('1234 5678 9012 3456'),
                              ),
                              keyboardType: TextInputType.number,
                              maxLength: 19,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                CardNumberInputFormatter(),
                              ],
                              validator: (value) {
                                String cleanValue = (value ?? '').replaceAll(' ', '');
                                if (cleanValue.isEmpty) {
                                  return LanguageService.translate('Kart numarası zorunludur');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _expiryController,
                                    decoration: InputDecoration(
                                      labelText: LanguageService.translate('Son Kullanma Tarihi'),
                                      border: const OutlineInputBorder(),
                                      hintText: LanguageService.translate('AA/YY'),
                                    ),
                                    maxLength: 5,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      ExpiryDateInputFormatter(),
                                    ],
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return LanguageService.translate('Son kullanma tarihi zorunludur');
                                      }
                                      if (!_validateExpiry(value)) {
                                        return LanguageService.translate('Geçersiz son kullanma tarihi');
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextFormField(
                                    controller: _cvvController,
                                    decoration: InputDecoration(
                                      labelText: LanguageService.translate('CVV'),
                                      border: const OutlineInputBorder(),
                                    ),
                                    keyboardType: TextInputType.number,
                                    maxLength: 3,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return LanguageService.translate('CVV zorunludur');
                                      }
                                      if (value.length != 3) {
                                        return LanguageService.translate('CVV 3 haneli olmalıdır');
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _saveCreditCard,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        LanguageService.translate('Kartı Kaydet'),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// Güvenlik ve doğrulama yardımcıları
bool _validateExpiry(String value) {
  if (!RegExp(r'^(0[1-9]|1[0-2])/\d{2}$').hasMatch(value)) return false;
  final parts = value.split('/');
  final month = int.parse(parts[0]);
  final yearTwo = int.parse(parts[1]);
  final now = DateTime.now();
  final exp = DateTime(2000 + yearTwo, month + 1, 0);
  return exp.isAfter(DateTime(now.year, now.month, 0));
}

Map<String, int> _parseExpiry(String value) {
  final parts = value.split('/');
  return {
    'month': int.parse(parts[0]),
    'year': 2000 + int.parse(parts[1]),
  };
}


class CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final text = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      if (i > 0 && i % 4 == 0) {
        buffer.write(' ');
      }
      buffer.write(text[i]);
    }

    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: buffer.length),
    );
  }
}

class ExpiryDateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final text = newValue.text.replaceAll('/', '');
    if (text.length <= 2) {
      return newValue;
    }

    final formatted = '${text.substring(0, 2)}/${text.substring(2)}';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
} 