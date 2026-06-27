import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../services/category_service.dart';
import '../../models/user_data.dart';
import '../common/trade_selection_widget.dart';
import '../common/city_selection_widget.dart';
import '../common/neighborhood_selection_widget.dart';

/// Screen shown when a Provider tries to publish an ad but their profile is incomplete.
/// Required fields: trade*, city*, neighborhood* — companyName is optional.
class CompleteProfileScreen extends StatefulWidget {
  final UserData userData;
  final VoidCallback? onCompleted;

  const CompleteProfileScreen({
    super.key,
    required this.userData,
    this.onCompleted,
  });

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final UserService _userService = UserService();
  bool _isLoading = false;

  final TextEditingController _tradeController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _neighborhoodController = TextEditingController();
  final TextEditingController _companyController = TextEditingController();

  String? _selectedTrade;
  String? _selectedCity;
  String? _selectedNeighborhood;

  @override
  void initState() {
    super.initState();
    // Pre-fill existing values if any
    _tradeController.text = widget.userData.trade ?? '';
    _cityController.text = widget.userData.city ?? '';
    _neighborhoodController.text = widget.userData.neighborhood ?? '';
    _companyController.text = widget.userData.companyName ?? '';
    if (widget.userData.city != null && CategoryService.commonCities.contains(widget.userData.city)) {
      _selectedCity = widget.userData.city;
    }
    if (widget.userData.trade != null && CategoryService.commonTrades.contains(widget.userData.trade)) {
      _selectedTrade = widget.userData.trade;
    }
  }

  @override
  void dispose() {
    _tradeController.dispose();
    _cityController.dispose();
    _neighborhoodController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (widget.userData.role == 'Provider' && _tradeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Le métier est obligatoire"), backgroundColor: Colors.red));
      return;
    }
    if (_cityController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("La ville est obligatoire"), backgroundColor: Colors.red));
      return;
    }
    if (_neighborhoodController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Le quartier est obligatoire"), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final trade = CategoryService.normalizeTrade(_tradeController.text.trim());
      await _userService.updateUserData(widget.userData.uid, {
        'trade': trade,
        'city': _cityController.text.trim(),
        'neighborhood': _neighborhoodController.text.trim(),
        'companyName': _companyController.text.trim().isEmpty ? null : _companyController.text.trim(),
      });

      if (widget.userData.role == 'Provider') {
        CategoryService.addCategory(trade);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profil complété avec succès !"), backgroundColor: Colors.green),
        );
        widget.onCompleted?.call();
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);
    final isProvider = widget.userData.role == 'Provider';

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
          "Compléter mon profil",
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
                // Header banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primaryColor, primaryColor.withOpacity(0.75)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.account_circle_outlined, color: Colors.white, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Profil incomplet",
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(
                              isProvider
                                  ? "Remplissez ces informations pour publier vos annonces."
                                  : "Précisez votre localisation pour profiter de toutes les fonctionnalités.",
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Trade (Provider only)
                if (isProvider) ...[
                  TradeSelectionWidget(
                    initialValue: _tradeController.text,
                    onChanged: (val) => setState(() => _tradeController.text = val),
                  ),
                  const SizedBox(height: 16),
                ],

                // City
                CitySelectionWidget(
                  initialValue: _cityController.text,
                  onChanged: (val) {
                    setState(() {
                      _cityController.text = val;
                      _selectedCity = val;
                      _neighborhoodController.text = "";
                    });
                  },
                ),

                const SizedBox(height: 16),

                // Neighborhood
                NeighborhoodSelectionWidget(
                  selectedCity: _selectedCity,
                  initialValue: _neighborhoodController.text,
                  onChanged: (val) => setState(() => _neighborhoodController.text = val),
                ),

                const SizedBox(height: 16),

                // Company name (optional, provider only)
                if (isProvider) ...[
                  _buildTextField(
                    label: "Nom d'entreprise (optionnel)",
                    icon: Icons.business_outlined,
                    controller: _companyController,
                    isRequired: false,
                  ),
                  const SizedBox(height: 16),
                ],

                const SizedBox(height: 16),

                ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    disabledBackgroundColor: Colors.grey.shade300,
                  ),
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("Enregistrer mon profil", style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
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
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: primaryColor),
            hintText: hint ?? label,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primaryColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          validator: (value) {
            if (isRequired && (value == null || value.isEmpty)) return "Ce champ est obligatoire";
            return null;
          },
        ),
      ],
    );
  }
}
