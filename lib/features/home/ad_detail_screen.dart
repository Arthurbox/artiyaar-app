import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/ad.dart';
import '../../models/user_data.dart';
import '../../services/user_service.dart';
import '../chat/chat_detail_screen.dart';
import '../common/verification_badge.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/ad_service.dart';

class AdDetailScreen extends StatefulWidget {
  final Ad ad;

  const AdDetailScreen({super.key, required this.ad});

  @override
  State<AdDetailScreen> createState() => _AdDetailScreenState();
}

class _AdDetailScreenState extends State<AdDetailScreen> {
  final UserService _userService = UserService();
  UserData? _providerData;
  bool _isLoadingProvider = true;
  int _userRating = 0;
  bool _isRating = false;
  late double _currentAverageRating;
  late int _currentRatingCount;

  @override
  void initState() {
    super.initState();
    _currentAverageRating = widget.ad.averageRating;
    _currentRatingCount = widget.ad.ratingCount;
    _fetchProviderData();
  }

  Future<void> _fetchProviderData() async {
    try {
      final data = await _userService.getUserData(widget.ad.providerId);
      if (mounted) {
        setState(() {
          _providerData = data;
          _isLoadingProvider = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingProvider = false);
      }
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Future<void> _openWhatsApp(String phoneNumber) async {
    // Format: https://wa.me/226XXXXXXXX
    String cleanNumber = phoneNumber.replaceAll(' ', '').replaceAll('+', '');
    final Uri whatsappUri = Uri.parse("https://wa.me/$cleanNumber");
    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildImage(String imageSource) {
    if (imageSource.startsWith('http')) {
      return Image.network(
        imageSource,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.grey.shade200,
          child: const Icon(Icons.broken_image, color: Colors.grey),
        ),
      );
    } else {
      try {
        return Image.memory(
          base64Decode(imageSource),
          fit: BoxFit.cover,
          width: double.infinity,
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image, color: Colors.grey),
          ),
        );
      } catch (e) {
        return Container(
          color: Colors.grey.shade200,
          child: const Icon(Icons.broken_image, color: Colors.grey),
        );
      }
    }
  }

  Future<void> _submitRating(int rating) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vous devez être connecté pour noter.')),
      );
      return;
    }
    
    if (user.uid == widget.ad.providerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vous ne pouvez pas noter votre propre annonce.')),
      );
      return;
    }

    setState(() {
      _userRating = rating;
      _isRating = true;
    });

    try {
      await AdService().rateAd(widget.ad.id, user.uid, rating);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Merci pour votre évaluation !')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l\'évaluation.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRating = false;
        });
      }
    }
  }

  void _showContactOptions(String phoneNumber, String providerName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Contacter $providerName",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A6B3C),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              const SizedBox(height: 10),
              // Option Appel
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  _makePhoneCall(phoneNumber);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.phone, color: Colors.blue, size: 28),
                      ),
                      const SizedBox(width: 20),
                      const Text(
                        "Appel téléphonique",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Option WhatsApp
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  _openWhatsApp(phoneNumber);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.chat_bubble, color: Colors.green, size: 28),
                      ),
                      const SizedBox(width: 20),
                      const Text(
                        "WhatsApp",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "Annuler",
                  style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Détails de l'annonce"),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Photo profile + Profession + Ville
            Row(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: (_providerData?.photoURL != null && _providerData!.photoURL!.isNotEmpty)
                      ? NetworkImage(_providerData!.photoURL!)
                      : null,
                  child: (_providerData?.photoURL == null || _providerData!.photoURL!.isEmpty)
                      ? const Icon(Icons.person, size: 40, color: Colors.grey)
                      : null,
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.ad.trade ?? "Prestataire",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            widget.ad.city ?? "Ville non spécifiée",
                            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            
            // 2. Nom utilisateur
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                children: [
                   Text(
                    widget.ad.providerName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_providerData?.isVerified == true)
                    const VerificationBadge(size: 20),
                ],
              ),
            ),
            const SizedBox(height: 25),

            // 3. Maximum 3 images
            const Text(
              "Annonces / Services",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            if (widget.ad.imageUrls.isNotEmpty)
              SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.ad.imageUrls.length,
                  itemBuilder: (context, index) {
                    return Container(
                      width: MediaQuery.of(context).size.width * 0.8,
                      margin: const EdgeInsets.only(right: 15),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: _buildImage(widget.ad.imageUrls[index]),
                      ),
                    );
                  },
                ),
              )
            else
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Center(child: Text("Aucune image disponible")),
              ),
            
            const SizedBox(height: 30),

            // 4. Biographie
            const Text(
              "Biographie",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              widget.ad.description,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade800,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 30),

            // 5. Localisation (only if coordinates are available)
            if (widget.ad.latitude != null && widget.ad.longitude != null)
              ..._buildLocationSection(primaryColor),

            const SizedBox(height: 30),

            // 6. Évaluation
            const Text(
              "Évaluation",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 28),
                const SizedBox(width: 8),
                Text(
                  "${_currentAverageRating.toStringAsFixed(1)} / 5",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Text(
                  "($_currentRatingCount avis)",
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 15),
            const Text(
              "Noter cette annonce :",
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 10),
            Row(
              children: List.generate(5, (index) {
                int starIndex = index + 1;
                return IconButton(
                  icon: Icon(
                    starIndex <= _userRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 32,
                  ),
                  onPressed: _isRating ? null : () => _submitRating(starIndex),
                );
              }),
            ),
            if (_isRating)
              const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            
            const SizedBox(height: 30),

            // 7. Contact (Circular icons based on image)
            const Text(
              "Contacts",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // WhatsApp Icon (Orange outline)
                _buildCircularContactButton(
                  icon: Icons.chat_bubble_outline,
                  iconColor: Colors.orange[700]!,
                  bgColor: Colors.white,
                  borderColor: Colors.orange[700],
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatDetailScreen(
                          otherUserId: widget.ad.providerId,
                          otherUserName: widget.ad.providerName,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 40),
                // Call Icon (Blue background)
                _buildCircularContactButton(
                  icon: Icons.phone,
                  iconColor: Colors.white,
                  bgColor: primaryColor,
                  onTap: (_providerData?.phone != null)
                      ? () => _showContactOptions(_providerData!.phone!, widget.ad.providerName)
                      : null,
                ),
              ],
            ),
            if (_providerData?.phone == null && !_isLoadingProvider)
              const Center(
                child: Padding(
                  padding: EdgeInsets.only(top: 16.0),
                  child: Text(
                    "Coordonnées non disponibles",
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularContactButton({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    Color? borderColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          border: borderColor != null ? Border.all(color: borderColor, width: 2) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: iconColor, size: 35),
      ),
    );
  }

  /// Opens the location in the native maps app
  Future<void> _openInMaps(double lat, double lng, String label) async {
    final encodedLabel = Uri.encodeComponent(label);
    final Uri geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng($encodedLabel)');
    final Uri mapsUri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng');

    if (await canLaunchUrl(geoUri)) {
      await launchUrl(geoUri);
    } else if (await canLaunchUrl(mapsUri)) {
      await launchUrl(mapsUri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d\'ouvrir la carte')),
        );
      }
    }
  }

  /// Location section: Google Maps widget + "Open in Maps" button
  List<Widget> _buildLocationSection(Color primaryColor) {
    final lat = widget.ad.latitude!;
    final lng = widget.ad.longitude!;
    final providerName = widget.ad.providerName;

    final marker = Marker(
      markerId: const MarkerId('provider_location'),
      position: LatLng(lat, lng),
      infoWindow: InfoWindow(title: providerName),
    );

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Localisation',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          TextButton.icon(
            onPressed: () => _openInMaps(lat, lng, providerName),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Ouvrir dans Maps'),
            style: TextButton.styleFrom(
              foregroundColor: primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 200,
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(lat, lng),
              zoom: 15,
            ),
            markers: {marker},
            zoomControlsEnabled: false,
            myLocationButtonEnabled: false,
            scrollGesturesEnabled: false,
            zoomGesturesEnabled: false,
            rotateGesturesEnabled: false,
            tiltGesturesEnabled: false,
            liteModeEnabled: true, // lightweight static-like rendering
            onTap: (_) => _openInMaps(lat, lng, providerName),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Icon(Icons.location_pin, size: 14, color: Colors.grey.shade500),
          const SizedBox(width: 4),
          Text(
            '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    ];
  }
}
