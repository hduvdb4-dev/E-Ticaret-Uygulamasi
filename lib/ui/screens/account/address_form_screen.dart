import 'package:flutter/material.dart';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/data/models/address.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';
import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/ui/formatters/unicode_text_input_formatter.dart';

class AddressFormScreen extends StatefulWidget {
  final Address? address;
  final bool fromCheckout;

  const AddressFormScreen({
    super.key,
    this.address,
    this.fromCheckout = false,
  });

  bool get isEditing => address != null;

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cityController = TextEditingController();
  final _districtController = TextEditingController();
  final _neighbourhoodController = TextEditingController();
  final _streetController = TextEditingController();
  final _buildingNumberController = TextEditingController();
  final _apartmentNumberController = TextEditingController();
  final _addressNameController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    if (address == null) return;

    _cityController.text = address.city;
    _districtController.text = address.district;
    _neighbourhoodController.text = address.neighbourhood;
    _streetController.text = address.streetName;
    _buildingNumberController.text = address.buildingNumber;
    _apartmentNumberController.text = address.apartmentNumber;
    _addressNameController.text = address.addressName;
  }

  @override
  void dispose() {
    _cityController.dispose();
    _districtController.dispose();
    _neighbourhoodController.dispose();
    _streetController.dispose();
    _buildingNumberController.dispose();
    _apartmentNumberController.dispose();
    _addressNameController.dispose();
    super.dispose();
  }

  Future<void> _saveAddress() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final addressData = <String, dynamic>{
        'city': _cityController.text.trim(),
        'district': _districtController.text.trim(),
        'neighbourhood': _neighbourhoodController.text.trim(),
        'street_name': _streetController.text.trim(),
        'building_number': _buildingNumberController.text.trim(),
        'apartment_number': _apartmentNumberController.text.trim(),
        'address_name': _addressNameController.text.trim(),
      };

      if (widget.isEditing) {
        await AppRepository.updateAddress(widget.address!.id!, addressData);
      } else {
        await AppRepository.addAddress(addressData);
      }

      if (mounted) {
        CustomDialog.showSuccess(
          context: context,
          title: LanguageService.translate('Başarılı!'),
          message: LanguageService.translate(
            widget.isEditing
                ? 'Adres başarıyla güncellendi'
                : 'Adres başarıyla eklendi',
          ),
          buttonText: LanguageService.translate('Tamam'),
          onButtonPressed: () {
            Navigator.pop(context, true);
          },
        );
      }
    } catch (e) {
      if (mounted) {
        CustomDialog.showError(
          context: context,
          title: LanguageService.translate('Hata'),
          message: LanguageService.translate(
            widget.isEditing
                ? 'Adres güncellenirken hata oluştu'
                : 'Adres eklenirken hata oluştu. Lütfen bilgilerinizi kontrol edip tekrar deneyin.',
          ),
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
        title: Text(
          LanguageService.translate(
            widget.isEditing ? 'Adres Düzenle' : 'Adres Ekle',
          ),
        ),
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
                              controller: _cityController,
                              inputFormatters: const [UnicodeTextInputFormatter()],
                              decoration: InputDecoration(
                                labelText: LanguageService.translate('Şehir'),
                                border: const OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return LanguageService.translate('Şehir zorunludur');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _districtController,
                              inputFormatters: const [UnicodeTextInputFormatter()],
                              decoration: InputDecoration(
                                labelText: LanguageService.translate('İlçe'),
                                border: const OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return LanguageService.translate('İlçe zorunludur');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _neighbourhoodController,
                              inputFormatters: const [UnicodeTextInputFormatter()],
                              decoration: InputDecoration(
                                labelText: LanguageService.translate('Mahalle'),
                                border: const OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return LanguageService.translate('Mahalle zorunludur');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _streetController,
                              inputFormatters: const [UnicodeTextInputFormatter()],
                              decoration: InputDecoration(
                                labelText: LanguageService.translate('Sokak'),
                                border: const OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return LanguageService.translate('Sokak zorunludur');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _buildingNumberController,
                                    inputFormatters: const [UnicodeTextInputFormatter()],
                                    decoration: InputDecoration(
                                      labelText: LanguageService.translate('Bina No'),
                                      border: const OutlineInputBorder(),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return LanguageService.translate('Bina no zorunludur');
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextFormField(
                                    controller: _apartmentNumberController,
                                    inputFormatters: const [UnicodeTextInputFormatter()],
                                    decoration: InputDecoration(
                                      labelText: LanguageService.translate('Daire No'),
                                      border: const OutlineInputBorder(),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return LanguageService.translate('Daire no zorunludur');
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _addressNameController,
                              inputFormatters: const [UnicodeTextInputFormatter()],
                              decoration: InputDecoration(
                                labelText: LanguageService.translate('Adres Adı (Ev, İş vb.)'),
                                border: const OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return LanguageService.translate('Adres adı zorunludur');
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _saveAddress,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        LanguageService.translate('Adresi Kaydet'),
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