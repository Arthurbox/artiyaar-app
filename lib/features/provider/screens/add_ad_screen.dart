import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/ad.dart';
import '../../../models/user_data.dart';
import '../../../services/ad_service.dart';
import '../../../services/user_service.dart';
import '../../../services/category_service.dart';
import '../../../services/ai_service.dart';
import '../../premium/services/subscription_permissions.dart';
import '../../premium/screens/premium_plans_screen.dart';
import '../../settings/complete_profile_screen.dart';
import 'map_picker_screen.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class AddAdScreen extends StatefulWidget {
  const AddAdScreen({super.key});

  @override
  State<AddAdScreen> createState() => _AddAdScreenState();
}

class _AddAdScreenState extends State<AddAdScreen> {
  final _formKey = GlobalKey<FormState>();
  final AdService _adService = AdService();
  final UserService _userService = UserService();
  final AiService _aiService = AiService();
  final ImagePicker _picker = ImagePicker();
  
  final TextEditingController _biographyController = TextEditingController();
  
  final List<File> _selectedImages = [];
  bool _isPublishing = false;
  UserData? _userData;
  
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final data = await _userService.getUserData(user.uid);
      if (mounted) {
        setState(() {
          _userData = data;
        });
      }
    }
  }

  @override
  void dispose() {
    _biographyController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_selectedImages.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Maximum 3 images autorisées")),
      );
      return;
    }

    final List<XFile> images = await _picker.pickMultiImage();

    if (images.isNotEmpty) {
      setState(() {
        for (var image in images) {
          if (_selectedImages.length < 3) {
            _selectedImages.add(File(image.path));
          }
        }
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _publishAd() async {
    if (!_formKey.currentState!.validate()) return;

    // Seuls les Prestataires doivent compléter leur profil avant de publier
    // Les Clients n'ont aucune info supplémentaire à renseigner
    if (_userData != null && _userData!.role == 'Provider') {
      final bool profileIncomplete =
          (_userData!.trade == null || _userData!.trade!.isEmpty) ||
          (_userData!.city == null || _userData!.city!.isEmpty) ||
          (_userData!.neighborhood == null || _userData!.neighborhood!.isEmpty);

      if (profileIncomplete) {
        final completed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => CompleteProfileScreen(userData: _userData!),
          ),
        );
        if (completed == true) {
          // Recharger les données après complétion du profil
          await _loadUserData();
        } else {
          return; // L'utilisateur n'a pas complété son profil
        }
      }
    }

// Image check removed to allow text-only ads

    setState(() => _isPublishing = true);
    debugPrint("AddAdScreen: Starting publication process...");

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint("AddAdScreen: User not authenticated");
        throw Exception("Utilisateur non connecté");
      }

      debugPrint("AddAdScreen: Fetching user data for ${user.uid}...");
      final userData = _userData ?? await _userService.getUserData(user.uid);
      if (userData == null) {
        debugPrint("AddAdScreen: User data not found in Firestore");
        throw Exception("Données utilisateur introuvables");
      }

      // Check subscription limits (Admins bypass limits)
      final permissions = SubscriptionPermissions();
      if (!userData.isAdmin) {
        final canAdd = await permissions.canAddService(user.uid);
        
        if (!canAdd) {
          debugPrint("AddAdScreen: Service limit reached");
          final maxServices = permissions.getMaxServices(userData.subscriptionPlan);
          final upgradeMessage = permissions.getUpgradeMessage(userData.subscriptionPlan);

          
          if (mounted) {
            setState(() => _isPublishing = false);
            
            // Show upgrade dialog
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Limite atteinte'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Vous avez atteint la limite de $maxServices service(s) pour votre abonnement actuel.'),
                    const SizedBox(height: 16),
                    Text(
                      upgradeMessage,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PremiumPlansScreen()),
                      );
                    },
                    child: const Text('Voir les offres'),
                  ),
                ],
              ),
            );
          }
          return;
        }
      }

      // 1. Upload images (Base64 conversion)
      debugPrint("AddAdScreen: Starting image conversion...");
      final imageUrls = await _adService.uploadImages(_selectedImages, user.uid);
      debugPrint("AddAdScreen: Images converted successfully: ${imageUrls.length} images");

      // 1.1 Check total payload size (Firestore limit 1MB)
      int totalSize = 0;
      for (var img in imageUrls) {
        totalSize += img.length;
      }
      debugPrint("AddAdScreen: Total payload size: $totalSize bytes");
      
      // Limit to ~800KB to leave room for other data
      if (totalSize > 800 * 1024) {
        debugPrint("AddAdScreen: ERROR - Payload too large: $totalSize bytes");
        throw Exception("L'annonce est trop volumineuse (${(totalSize/1024).toStringAsFixed(0)} Ko). Réduisez le nombre d'images.");
      }

      // Classify ad using Gemini AI
      debugPrint("AddAdScreen: Classifying ad with Gemini AI...");
      final aiTrade = await _aiService.classifyAd(_biographyController.text.trim());
      debugPrint("AddAdScreen: Gemini AI classified as: $aiTrade");

      final normalizedTrade = CategoryService.normalizeTrade(aiTrade);

      // Check if user should have verified badge (Pro or Premium subscription)
      final hasVerifiedBadge = permissions.hasVerifiedBadge(userData.subscriptionPlan) || userData.isVerified;

      // 2. Create Ad object
      final ad = Ad(
        id: '', // Will be generated by Firestore
        providerId: user.uid,
        providerName: userData.name,
        title: normalizedTrade, // Title is now automatically the trade name
        description: _biographyController.text.trim(),
        imageUrls: imageUrls,
        createdAt: DateTime.now(),
        trade: normalizedTrade,
        city: userData.city,
        isProviderVerified: hasVerifiedBadge,
        latitude: _latitude,
        longitude: _longitude,
      );

      // 3. Save to Firestore
      debugPrint("AddAdScreen: Saving ad to Firestore...");
      await _adService.createAd(ad);

      debugPrint("AddAdScreen: Ad published successfully!");

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Annonce publiée avec succès !"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("AddAdScreen: ERROR during publication: $e");
      if (mounted) {
        String errorMessage = e.toString().replaceFirst("Exception: ", "");
        if (errorMessage.contains("too large")) {
          errorMessage = "L'annonce est trop lourde pour être enregistrée. Essayez avec moins de photos.";
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Erreur : $errorMessage"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 10),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Publier une Annonce"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Auto-title display (informative)
              Text(
                "Titre de l'annonce : ${CategoryService.normalizeTrade(_userData?.trade ?? "Veuillez patienter...")}",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor),
              ),
              const SizedBox(height: 16),
              
              // Biography (was Description)
              _buildTextField(
                label: "Biographie",
                controller: _biographyController,
                isRequired: true,
                maxLines: 4,
                hint: "Parlez de vous et de vos services...",
              ),
              const SizedBox(height: 24),
              
              // Images Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Photos (max 3)",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryColor),
                  ),
                  Text(
                    "${_selectedImages.length}/3",
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _selectedImages.length + 1,
                  itemBuilder: (context, index) {
                    if (index == _selectedImages.length) {
                      return _selectedImages.length < 3
                          ? GestureDetector(
                              onTap: _pickImage,
                              child: Container(
                                width: 100,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: const Icon(Icons.add_photo_alternate_outlined, color: primaryColor),
                              ),
                            )
                          : const SizedBox.shrink();
                    }
                    return Stack(
                      children: [
                        Container(
                          width: 100,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(
                              image: FileImage(_selectedImages[index]),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 12,
                          child: GestureDetector(
                            onTap: () => _removeImage(index),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                              child: const Icon(Icons.close, color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Location Button
              OutlinedButton.icon(
                onPressed: () async {
                  final LatLng? pickedLocation = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MapPickerScreen(
                        initialLatitude: _latitude,
                        initialLongitude: _longitude,
                        providerCity: _userData?.city,
                      ),
                    ),
                  );
                  if (pickedLocation != null) {
                    setState(() {
                      _latitude = pickedLocation.latitude;
                      _longitude = pickedLocation.longitude;
                    });
                  }
                },
                icon: Icon(
                  _latitude != null ? Icons.check_circle : Icons.location_on,
                  color: _latitude != null ? Colors.green : primaryColor,
                ),
                label: Text(
                  _latitude != null ? "Localisation ajoutée" : "Ajouter une localisation (Optionnel)",
                  style: TextStyle(
                    color: _latitude != null ? Colors.green : primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(
                    color: _latitude != null ? Colors.green : primaryColor,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Publish Button
              ElevatedButton(
                onPressed: _isPublishing ? null : _publishAd,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isPublishing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text("Publier l'Annonce", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    bool isRequired = false,
    int maxLines = 1,
    String? hint,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.all(16),
          ),
          validator: (value) {
            if (isRequired && (value == null || value.isEmpty)) {
              return "Ce champ est obligatoire";
            }
            return null;
          },
        ),
      ],
    );
  }
}
