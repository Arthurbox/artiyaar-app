import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/auth_service.dart';
import '../../../services/user_service.dart';
import '../../../models/user_data.dart';
import 'provider_dashboard_screen.dart';
import '../../common/verification_badge.dart';
import '../../premium/services/subscription_manager.dart';
import '../../../services/category_service.dart';

class ProviderProfileScreen extends StatefulWidget {
  final bool isTab;
  const ProviderProfileScreen({super.key, this.isTab = false});

  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();
  final ImagePicker _picker = ImagePicker();

  bool _isEditing = false;
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  bool _isSaving = false;
  String _selectedTrade = "";
  String _selectedCity = "";
  String _selectedNeighborhood = "";

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/role_selection',
        (route) => false,
      );
    }
  }

  Future<void> _pickProfilePicture() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 75,
    );

    if (image != null) {
      final bytes = await image.readAsBytes();
      final String base64Image = base64Encode(bytes);
      
      try {
        await _userService.updateUserData(_auth.currentUser!.uid, {
          'photoURL': base64Image,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo de profil mise à jour')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erreur lors de la mise à jour de la photo')),
          );
        }
      }
    }
  }

  Future<void> _deleteProfilePicture() async {
    try {
      await _userService.updateUserData(_auth.currentUser!.uid, {
        'photoURL': null,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo de profil supprimée')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors de la suppression')),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      await _userService.updateUserData(_auth.currentUser!.uid, {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'trade': _selectedTrade,
        'city': _selectedCity,
        'neighborhood': _selectedNeighborhood,
      });
      if (mounted) {
        setState(() {
          _isEditing = false;
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil mis à jour avec succès')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors de l\'enregistrement')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);
    final user = _auth.currentUser;

    if (user == null) return const Scaffold(body: Center(child: Text("Non connecté")));

    return Scaffold(
      backgroundColor: Colors.white,
      body: StreamBuilder<UserData?>(
        stream: _userService.getUserDataStream(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final userData = snapshot.data;
          if (userData != null && !_isEditing && !_isSaving) {
            _nameController.text = userData.name;
            _phoneController.text = userData.phone ?? '';
            _selectedTrade = userData.trade ?? '';
            _selectedCity = userData.city ?? '';
            _selectedNeighborhood = userData.neighborhood ?? '';
          }

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                backgroundColor: primaryColor,
                leading: widget.isTab ? null : IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                actions: [
                  if (!_isEditing)
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: Colors.white),
                      onPressed: () => setState(() => _isEditing = true),
                    )
                  else
                    IconButton(
                      icon: _isSaving 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.check, color: Colors.white),
                      onPressed: _isSaving ? null : _saveProfile,
                    ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: primaryColor),
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 40),
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 4),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4)),
                                    ],
                                  ),
                                  child: CircleAvatar(
                                    radius: 55,
                                    backgroundColor: Colors.grey.shade200,
                                    backgroundImage: (userData?.photoURL != null && userData!.photoURL!.isNotEmpty)
                                        ? (userData.photoURL!.startsWith('http') 
                                            ? NetworkImage(userData.photoURL!) 
                                            : MemoryImage(base64Decode(userData.photoURL!.split(',').last)) as ImageProvider)
                                        : null,
                                    child: (userData?.photoURL == null || userData!.photoURL!.isEmpty)
                                        ? const Icon(Icons.person, size: 55, color: primaryColor)
                                        : null,
                                  ),
                                ),
                                if (_isEditing) ...[
                                  Positioned(
                                    bottom: -5,
                                    right: -5,
                                    child: GestureDetector(
                                      onTap: _pickProfilePicture,
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: const BoxDecoration(
                                          color: Colors.orange,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                                      ),
                                    ),
                                  ),
                                  if (userData?.photoURL != null && userData!.photoURL!.isNotEmpty)
                                    Positioned(
                                      top: -5,
                                      right: -5,
                                      child: GestureDetector(
                                        onTap: _deleteProfilePicture,
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: const BoxDecoration(
                                            color: Colors.redAccent,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.delete, color: Colors.white, size: 16),
                                        ),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                  const SizedBox(height: 10),
                    _buildInfoSection(userData, primaryColor),
                    const SizedBox(height: 40),
                    _buildLogoutButton(),
                    const SizedBox(height: 40),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoSection(UserData? userData, Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Informations Personnelles",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        _buildInfoField(
          label: "Nom Complet",
          controller: _nameController,
          icon: Icons.person_outline,
          isEditable: _isEditing,
          primaryColor: primaryColor,
          isVerified: userData?.isVerified ?? false,
        ),
        const SizedBox(height: 16),
        _buildInfoField(
          label: "Téléphone",
          controller: _phoneController,
          icon: Icons.phone_outlined,
          isEditable: _isEditing,
          keyboardType: TextInputType.phone,
          primaryColor: primaryColor,
        ),
        const SizedBox(height: 16),
        if (_isEditing) ...[
          // --- Métier (dropdown) ---
          _buildDropdownField(
            label: "Métier",
            icon: Icons.work_outline,
            value: _selectedTrade.isEmpty ? null : _selectedTrade,
            items: CategoryService.commonTrades,
            onChanged: (val) => setState(() {
              _selectedTrade = val ?? "";
            }),
            primaryColor: primaryColor,
          ),
          const SizedBox(height: 16),
          // --- Ville (dropdown) ---
          _buildDropdownField(
            label: "Ville",
            icon: Icons.location_city_outlined,
            value: _selectedCity.isEmpty ? null : _selectedCity,
            items: CategoryService.commonCities,
            onChanged: (val) => setState(() {
              _selectedCity = val ?? "";
              _selectedNeighborhood = "";
            }),
            primaryColor: primaryColor,
          ),
          const SizedBox(height: 16),
          // --- Quartier (dropdown dynamique) ---
          _buildDropdownField(
            label: "Quartier",
            icon: Icons.holiday_village_outlined,
            value: _selectedNeighborhood.isEmpty ? null : _selectedNeighborhood,
            items: CategoryService.getNeighborhoodsForCity(_selectedCity.isEmpty ? null : _selectedCity),
            onChanged: _selectedCity.isEmpty ? null : (val) => setState(() {
              _selectedNeighborhood = val ?? "";
            }),
            primaryColor: primaryColor,
            hint: _selectedCity.isEmpty ? "Sélectionnez d'abord une ville" : "Sélectionnez un quartier",
          ),
        ] else ...[
          _buildInfoField(
            label: "Métier",
            value: userData?.trade ?? "Non renseigné",
            icon: Icons.work_outline,
            isEditable: false,
            primaryColor: primaryColor,
          ),
          const SizedBox(height: 16),
          _buildInfoField(
            label: "Ville",
            value: userData?.city ?? "Non renseignée",
            icon: Icons.location_on_outlined,
            isEditable: false,
            primaryColor: primaryColor,
          ),
          const SizedBox(height: 16),
          _buildInfoField(
            label: "Quartier",
            value: userData?.neighborhood ?? "Non renseigné",
            icon: Icons.home_work_outlined,
            isEditable: false,
            primaryColor: primaryColor,
          ),
        ],
        const SizedBox(height: 24),
        _buildSubscriptionStatus(userData, primaryColor),
      ],
    );
  }

  Widget _buildSubscriptionStatus(UserData? userData, Color primaryColor) {
    if (userData == null) return const SizedBox.shrink();

    final subscriptionManager = SubscriptionManager();
    final statusMessage = subscriptionManager.getSubscriptionStatus(
      userData.subscriptionPlan,
      userData.subscriptionEndDate,
      userData.isTrialActive,
    );
    final planName = subscriptionManager.getPlanDisplayName(userData.subscriptionPlan);

    Color statusColor = primaryColor;
    if (userData.subscriptionPlan == 'pro') {
      statusColor = Colors.blue;
    } else if (userData.subscriptionPlan == 'premium') {
      statusColor = Colors.orange;
    } else if (userData.subscriptionPlan == 'discovery') {
      statusColor = Colors.green;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Abonnement",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.star, color: statusColor, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      planName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusMessage,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoField({
    required String label,
    String? value,
    TextEditingController? controller,
    required IconData icon,
    required bool isEditable,
    required Color primaryColor,
    TextInputType keyboardType = TextInputType.text,
    bool isVerified = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isEditable ? primaryColor : Colors.transparent),
      ),
      child: Row(
        children: [
          Icon(icon, color: primaryColor, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                if (isEditable && controller != null)
                  TextField(
                    controller: controller,
                    keyboardType: keyboardType,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 4),
                      border: InputBorder.none,
                    ),
                  )
                else
                  Row(
                    children: [
                      Text(
                        value ?? controller?.text ?? "",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      if (label == "Nom Complet" && isVerified)
                        const VerificationBadge(size: 16),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Center(
      child: TextButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout, color: Colors.redAccent),
        label: const Text(
          "Se déconnecter",
          style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required Function(String?)? onChanged,
    required Color primaryColor,
    String? hint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primaryColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: primaryColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                hint: Text(
                  hint ?? "Sélectionner...",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
                ),
                icon: Icon(Icons.arrow_drop_down, color: primaryColor),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87),
                items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

