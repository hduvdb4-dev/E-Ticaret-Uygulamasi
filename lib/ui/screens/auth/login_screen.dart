import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:ceptevar/ui/screens/auth/sign_up_screen.dart';
import 'package:ceptevar/ui/screens/auth/forgot_password_screen.dart';
import 'package:ceptevar/business/cart_service.dart';
import 'package:ceptevar/data/models/session.dart';
import 'package:ceptevar/data/models/user.dart';
import 'package:ceptevar/router/app_router.dart';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';
import 'package:ceptevar/business/language_service.dart';

// Tema ve stil sabitleri
class AppTheme {
  static const Color primaryColor = Color(0xFF1877F2);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color whiteColor = Colors.white;
  static const Color blackColor = Colors.black;
  static const Color textColor = Color(0xFF1877F2);
  static const Color greyColor = Color(0xFF6C757D);
  static const Color lightGreyColor = Color(0xFFE9ECEF);
  static const Color errorColor = Color(0xFFDC3545);
  
  static const TextStyle appBarTextStyle = TextStyle(
    fontSize: 24,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    color: whiteColor,
  );
  
  static const TextStyle buttonTextStyle = TextStyle(
    fontSize: 18,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600,
    color: whiteColor,
  );
  
  static const TextStyle signUpTextStyle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    fontFamily: 'Poppins',
    color: primaryColor,
  );

  static const TextStyle forgotPasswordStyle = TextStyle(
    fontSize: 14,
    color: primaryColor,
    fontWeight: FontWeight.w500,
    fontFamily: 'Poppins',
  );

  static const TextStyle titleStyle = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    fontFamily: 'Poppins',
    color: blackColor,
  );

  static const TextStyle subtitleStyle = TextStyle(
    fontSize: 16,
    color: greyColor,
    fontFamily: 'Poppins',
  );
}

class LoginScreen extends StatefulWidget {
  final String? infoMessage;
  const LoginScreen({super.key, this.infoMessage});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _infoShown = false;
  
  // Focus nodes for validation
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  
  // Validation states
  bool _isEmailValid = true;
  bool _isPasswordValid = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    
    _animationController.forward();
    
    // Add focus listeners for validation
    _emailFocusNode.addListener(_onEmailFocusChange);
    _passwordFocusNode.addListener(_onPasswordFocusChange);
  }

  void _handleLogin() async {
    if (_usernameController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      CustomDialog.showError(
        context: context,
        title: LanguageService.translate('Hata'),
        message: LanguageService.translate('Lütfen tüm alanları doldurunuz!'),
        buttonText: LanguageService.translate('Tamam'),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final email = _usernameController.text.trim();
    final password = _passwordController.text;

    try {
      final foundUser = await AppRepository.loginUser(email, password);
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (foundUser == null) {
        CustomDialog.showError(
          context: context,
          title: LanguageService.translate('Giriş Başarısız'),
          message: LanguageService.translate('E-posta veya şifre hatalı!'),
          buttonText: LanguageService.translate('Tamam'),
        );
        return;
      }

      Session.currentUser = foundUser;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_email', email);
      await CartService.mergeGuestCartToUserCart(email);
      await CartService.loadCart();

      if (!mounted) return;
      CustomDialog.showSuccess(
        context: context,
        title: LanguageService.translate('Giriş Başarılı'),
        message: LanguageService.translate('Başarıyla giriş yaptınız!'),
        buttonText: LanguageService.translate('Tamam'),
        onButtonPressed: () {
          AppNavigation.goHome();
        },
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      CustomDialog.showError(
        context: context,
        title: LanguageService.translate('Giriş Başarısız'),
        message: LanguageService.translate('Giriş sırasında bir hata oluştu.'),
        buttonText: LanguageService.translate('Tamam'),
      );
    }
  }

  void _onEmailFocusChange() {
    if (!_emailFocusNode.hasFocus && _usernameController.text.trim().isNotEmpty) {
      setState(() {
        _isEmailValid = _isValidEmail(_usernameController.text.trim());
      });
    } else if (_emailFocusNode.hasFocus) {
      setState(() {
        _isEmailValid = true;
      });
    }
  }

  void _onPasswordFocusChange() {
    if (!_passwordFocusNode.hasFocus && _passwordController.text.isNotEmpty) {
      setState(() {
        _isPasswordValid = _passwordController.text.length >= 6;
      });
    } else if (_passwordFocusNode.hasFocus) {
      setState(() {
        _isPasswordValid = true;
      });
    }
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}');
    return emailRegex.hasMatch(email);
  }

  void _togglePasswordVisibility() {
    setState(() {
      _obscurePassword = !_obscurePassword;
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.infoMessage != null && !_infoShown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        CustomDialog.showWarning(
          context: context,
          title: LanguageService.translate('Bilgi'),
          message: widget.infoMessage!,
          buttonText: LanguageService.translate('Tamam'),
        );
      });
      _infoShown = true;
    }
    
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            AppNavigation.goHome();
          },
        ),
        title: Text(
          LanguageService.translate("Giriş Yap"),
          style: AppTheme.appBarTextStyle,
        ),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo ve başlık - kutudan çıkarıldı
                    const SizedBox(height: 20),
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Icon(
                        Icons.shopping_cart,
                        size: 50,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      LanguageService.translate("Hoş Geldiniz"),
                      style: AppTheme.titleStyle.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      LanguageService.translate("Hesabınıza giriş yapın"),
                      style: AppTheme.subtitleStyle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 30),
                    
                    // Form alanları
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.whiteColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildTextField(
                            controller: _usernameController,
                            hintText: LanguageService.translate("E-posta adresiniz"),
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            focusNode: _emailFocusNode,
                            isValid: _isEmailValid,
                            errorText: LanguageService.translate("Geçerli bir e-posta adresi giriniz"),
                            onChanged: (_) {
                              setState(() {
                                _isEmailValid = _isValidEmail(_usernameController.text.trim());
                              });
                            },
                          ),
                          const SizedBox(height: 20),
                          _buildTextField(
                            controller: _passwordController,
                            hintText: LanguageService.translate("Şifreniz"),
                            icon: Icons.lock_outlined,
                            isPassword: true,
                            focusNode: _passwordFocusNode,
                            isValid: _isPasswordValid,
                            errorText: LanguageService.translate("Şifre en az 6 karakter olmalıdır"),
                            onChanged: (_) {
                              setState(() {
                                _isPasswordValid = _passwordController.text.length >= 6;
                              });
                            },
                          ),
                          const SizedBox(height: 20),
                          
                          // Giriş butonu
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: AppTheme.whiteColor,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: AppTheme.whiteColor,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      LanguageService.translate("Giriş Yap"),
                                      style: AppTheme.buttonTextStyle,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Şifremi unuttum linki
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (context, animation, secondaryAnimation) => const ForgotPasswordScreen(),
                            transitionsBuilder: (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                            transitionDuration: const Duration(milliseconds: 300),
                          ),
                        );
                      },
                      child: Text(
                        LanguageService.translate("Şifremi Unuttum"),
                        style: AppTheme.forgotPasswordStyle,
                      ),
                    ),
                    
                    const SizedBox(height: 30),
                    
                    // Kayıt ol linki
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.lightGreyColor,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            LanguageService.translate("Hesabınız yok mu?"),
                            style: AppTheme.subtitleStyle,
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                PageRouteBuilder(
                                  pageBuilder: (context, animation, secondaryAnimation) => const SignUpScreen(),
                                  transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                    return SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(1, 0),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    );
                                  },
                                  transitionDuration: const Duration(milliseconds: 300),
                                ),
                              );
                            },
                            child: Text(
                              LanguageService.translate("Kayıt Olun"),
                              style: AppTheme.signUpTextStyle.copyWith(
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool isPassword = false,
    TextInputType? keyboardType,
    FocusNode? focusNode,
    bool isValid = true,
    String? errorText,
    void Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: focusNode?.hasFocus == true ? AppTheme.whiteColor : AppTheme.lightGreyColor,
            borderRadius: BorderRadius.circular(15),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            obscureText: isPassword ? _obscurePassword : false,
            keyboardType: keyboardType,
            style: const TextStyle(
              fontSize: 16,
              fontFamily: 'Poppins',
            ),
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: AppTheme.greyColor,
                fontFamily: 'Poppins',
              ),
              filled: true,
              fillColor: Colors.transparent,
              prefixIcon: Icon(icon, color: AppTheme.primaryColor),
              suffixIcon: isPassword
                  ? IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off : Icons.visibility,
                        color: AppTheme.primaryColor,
                      ),
                      onPressed: _togglePasswordVisibility,
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(
                  color: isValid ? AppTheme.primaryColor : AppTheme.errorColor,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
            ),
          ),
        ),
        if (!isValid && errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 12),
            child: Text(
              errorText,
              style: TextStyle(
                color: AppTheme.errorColor,
                fontSize: 12,
                fontFamily: 'Poppins',
              ),
            ),
          ),
      ],
    );
  }
}
