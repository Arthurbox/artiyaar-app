import 'package:flutter/material.dart';
import '../../home/home_screen.dart';
import '../../../services/auth_service.dart';
import '../../../services/user_service.dart';
import '../../../models/user_data.dart';
import '../../auth/otp_verification_screen.dart';
class ProviderRegisterScreen extends StatefulWidget {
  const ProviderRegisterScreen({super.key});

  @override
  State<ProviderRegisterScreen> createState() => _ProviderRegisterScreenState();
}

class _ProviderRegisterScreenState extends State<ProviderRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _registerProcess() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Les mots de passe ne correspondent pas"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final String formattedPhone = "+226${_phoneController.text.trim()}";

    try {
      // Step 1: Send OTP SMS via Firebase Phone Auth
      await _authService.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        onCodeSent: (String verificationId) async {
          if (!mounted) return;
          setState(() => _isLoading = false);

          // Step 2: Navigate to OTP screen and wait for code
          final String? otpCode = await Navigator.push<String>(
            context,
            MaterialPageRoute(
              builder: (context) => OtpVerificationScreen(
                phoneNumber: formattedPhone,
                verificationId: verificationId,
              ),
            ),
          );

          if (otpCode == null || !mounted) return;

          setState(() => _isLoading = true);

          try {
            // Step 3: Verify the OTP code with Firebase
            await _authService.signInWithPhoneCredential(
              verificationId: verificationId,
              smsCode: otpCode,
            );

            // Step 4: Phone verified! Now sign out and create the email/password account
            await _authService.signOut();

            final String fakeEmail = "$formattedPhone@toumde.com";
            final userCredential = await _authService.registerWithEmail(
              fakeEmail,
              _passwordController.text.trim(),
            );

            if (userCredential != null && userCredential.user != null) {
              await userCredential.user!.updateDisplayName(_nameController.text.trim());

              final userData = UserData(
                uid: userCredential.user!.uid,
                name: _nameController.text.trim(),
                email: fakeEmail,
                role: 'Provider',
                phone: formattedPhone,
              );

              await _userService.saveUserData(userData);

              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const HomeScreen()),
                  (route) => false,
                );
              }
            }
          } catch (e) {
            if (mounted) {
              String errorMessage = "Code OTP invalide ou expiré";
              final err = e.toString();
              if (err.contains('invalid-verification-code')) {
                errorMessage = "Le code OTP est incorrect. Veuillez réessayer.";
              } else if (err.contains('session-expired')) {
                errorMessage = "Le code a expiré. Veuillez recommencer.";
              } else if (err.contains('email-already-in-use')) {
                errorMessage = "Ce numéro est déjà associé à un compte. Veuillez vous connecter.";
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
              );
            }
          } finally {
            if (mounted) setState(() => _isLoading = false);
          }
        },
        onError: (String error) {
          if (mounted) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error), backgroundColor: Colors.red),
            );
          }
        },
        onAutoVerify: (credential) async {
          // Auto-verification on Android: skip OTP screen
          try {
            await _authService.signInWithAutoCredential(credential);
            await _authService.signOut();

            final String fakeEmail = "$formattedPhone@toumde.com";
            final userCredential = await _authService.registerWithEmail(
              fakeEmail,
              _passwordController.text.trim(),
            );

            if (userCredential != null && userCredential.user != null) {
              await userCredential.user!.updateDisplayName(_nameController.text.trim());

              final userData = UserData(
                uid: userCredential.user!.uid,
                name: _nameController.text.trim(),
                email: fakeEmail,
                role: 'Provider',
                phone: formattedPhone,
              );

              await _userService.saveUserData(userData);

              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const HomeScreen()),
                  (route) => false,
                );
              }
            }
          } catch (e) {
            if (mounted) {
              setState(() => _isLoading = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Erreur: $e"), backgroundColor: Colors.red),
              );
            }
          }
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur lors de l'envoi du SMS: $e"), backgroundColor: Colors.red),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Inscription Prestataire",
          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),

                // Info banner
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: primaryColor.withOpacity(0.2)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: primaryColor, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Un code de vérification sera envoyé par SMS à votre numéro.",
                          style: TextStyle(color: primaryColor, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                _buildTextField(
                  label: "Nom d'utilisateur",
                  icon: Icons.person_outline,
                  controller: _nameController,
                  isRequired: true,
                ),

                const SizedBox(height: 16),

                _buildPhoneField(),

                const SizedBox(height: 16),

                _buildTextField(
                  label: "Mot de passe",
                  icon: Icons.lock_outline,
                  controller: _passwordController,
                  isRequired: true,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),

                const SizedBox(height: 16),

                _buildTextField(
                  label: "Confirmer le mot de passe",
                  icon: Icons.lock_outline,
                  controller: _confirmPasswordController,
                  isRequired: true,
                  obscureText: _obscureConfirm,
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),

                const SizedBox(height: 32),

                ElevatedButton(
                  onPressed: _isLoading ? null : _registerProcess,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    disabledBackgroundColor: Colors.grey.shade300,
                  ),
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("S'inscrire en tant que Prestataire", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    bool isRequired = false,
    bool obscureText = false,
    Widget? suffixIcon,
    String? hint,
  }) {
    const primaryColor = Color(0xFF1A6B3C);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
            children: isRequired ? [const TextSpan(text: " *", style: TextStyle(color: Colors.red))] : [],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: primaryColor),
            hintText: hint ?? label,
            suffixIcon: suffixIcon,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primaryColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          validator: (value) {
            if (isRequired && (value == null || value.isEmpty)) return "Ce champ est obligatoire";
            if (label == "Mot de passe" && value != null && value.length < 6) return "6 caractères minimum";
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPhoneField() {
    const primaryColor = Color(0xFF1A6B3C);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            text: "Numéro de téléphone",
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
            children: [TextSpan(text: " *", style: TextStyle(color: Colors.red))],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            prefixIcon: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(border: Border(right: BorderSide(color: Colors.grey.shade300))),
              child: const Text("+226", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            hintText: "57 42 89 29",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primaryColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return "Ce champ est obligatoire";
            if (value.length < 8) return "Numéro invalide (8 chiffres minimum)";
            return null;
          },
        ),
      ],
    );
  }
}
