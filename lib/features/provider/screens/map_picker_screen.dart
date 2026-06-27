import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

class MapPickerScreen extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final String? providerCity;

  const MapPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.providerCity,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  LatLng? _pickedLocation;
  GoogleMapController? _mapController;
  MapType _currentMapType = MapType.normal;
  bool _isLocating = false;
  
  // Default coordinate mapping for cities in Burkina Faso
  static const Map<String, LatLng> _cityCoordinates = {
    "Ouagadougou": LatLng(12.3714, -1.5197),
    "Bobo-Dioulasso": LatLng(11.1771, -4.2973),
    "Koudougou": LatLng(12.2500, -2.3667),
    "Banfora": LatLng(10.6333, -4.7500),
    "Ouahigouya": LatLng(13.5833, -2.4167),
    "Kaya": LatLng(13.0833, -1.0833),
    "Tenkodogo": LatLng(11.7800, -0.3700),
    "Fada N'gourma": LatLng(12.0600, 0.3600),
    "Dédougou": LatLng(12.4633, -3.4600),
    "Houndé": LatLng(11.5000, -3.5167),
    "Pouytenga": LatLng(12.2500, -0.4333),
    "Koupéla": LatLng(12.1833, -0.4667),
    "Ziniaré": LatLng(12.5833, -1.3000),
    "Réo": LatLng(12.3167, -2.4667),
    "Gaoua": LatLng(10.3333, -3.2500),
  };

  late final LatLng _initialCameraPosition;

  @override
  void initState() {
    super.initState();
    
    // Determine the initial map position
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _initialCameraPosition = LatLng(widget.initialLatitude!, widget.initialLongitude!);
    } else if (widget.providerCity != null && _cityCoordinates.containsKey(widget.providerCity)) {
      _initialCameraPosition = _cityCoordinates[widget.providerCity]!;
    } else {
      // Default to Ouagadougou
      _initialCameraPosition = const LatLng(12.3714, -1.5197);
    }
    
    _pickedLocation = _initialCameraPosition;
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  Future<void> _recenterMap() async {
    if (_mapController == null) return;
    setState(() => _isLocating = true);

    try {
      // Check location service state
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception("Service de localisation désactivé");
      }

      // Check permission state
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception("Permission refusée");
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception("Permission refusée définitivement");
      }

      // Fetch current location with high accuracy
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final currentLatLng = LatLng(position.latitude, position.longitude);

      await _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: currentLatLng, zoom: 18),
        ),
      );

      setState(() {
        _pickedLocation = currentLatLng;
      });
    } catch (e) {
      debugPrint("MapPickerScreen: GPS positioning failed: $e");
      
      // Fallback to initial camera center (default city)
      await _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: _initialCameraPosition, zoom: 17),
        ),
      );

      setState(() {
        _pickedLocation = _initialCameraPosition;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Impossible d'obtenir la position GPS. Alignement sur la ville par défaut."),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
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
        iconTheme: const IconThemeData(color: primaryColor),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          "Sélectionner l'...",
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(_pickedLocation);
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check, color: primaryColor, size: 20),
                SizedBox(width: 4),
                Text(
                  "Confirmer",
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Google Map
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: CameraPosition(
              target: _initialCameraPosition,
              zoom: 17, // Zoom initial plus précis (17 au lieu de 15)
            ),
            mapType: _currentMapType,
            myLocationEnabled: true,
            myLocationButtonEnabled: false, // Cache le bouton par défaut
            zoomControlsEnabled: false,
            onCameraMove: (CameraPosition position) {
              setState(() {
                _pickedLocation = position.target;
              });
            },
          ),
          
          // Visual target dot in the center of the map (exact coordinates indicator)
          Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: primaryColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),
          
          // Fixed central marker pin (aligned mathematically to point exactly at the Y-center dot)
          Center(
            child: Transform.translate(
              offset: const Offset(0, -24), // Tip of pin exactly at the Y-center dot (which is 0, 0)
              child: const Icon(
                Icons.location_on,
                size: 48,
                color: primaryColor,
              ),
            ),
          ),
          
          // Floating Top Info Card
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: primaryColor, size: 24),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Faites glisser la carte pour positionner le centre exactement",
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Custom Floating Controls (Pill: Location + Satellite)
          Positioned(
            bottom: 120, // Floating above the bottom card
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Current location / Reset camera button (GPS high accuracy)
                  IconButton(
                    icon: _isLocating
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primaryColor,
                            ),
                          )
                        : const Icon(Icons.gps_fixed, color: primaryColor, size: 24),
                    onPressed: _isLocating ? null : _recenterMap,
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(),
                  ),
                  Container(
                    width: 24,
                    height: 1,
                    color: Colors.grey.shade200,
                  ),
                  // Satellite View toggle button
                  IconButton(
                    icon: Icon(
                      _currentMapType == MapType.satellite 
                          ? Icons.map_outlined 
                          : Icons.satellite_alt_outlined, 
                      color: primaryColor, 
                      size: 24
                    ),
                    onPressed: () {
                      setState(() {
                        _currentMapType = _currentMapType == MapType.normal
                            ? MapType.satellite
                            : MapType.normal;
                      });
                    },
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ),

          // Bottom detailed location sheet
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.only(top: 24, bottom: 32, left: 24, right: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 15,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.orange,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          "COORDONNÉES PRÉCISES",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _pickedLocation != null
                              ? "${_pickedLocation!.latitude.toStringAsFixed(6)}, ${_pickedLocation!.longitude.toStringAsFixed(6)}"
                              : "Calcul en cours...",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
