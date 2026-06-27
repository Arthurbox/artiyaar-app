import 'package:flutter/material.dart';

class CitySelectionWidget extends StatefulWidget {
  final String? initialValue;
  final Function(String) onChanged;
  final Color primaryColor;

  const CitySelectionWidget({
    Key? key,
    this.initialValue,
    required this.onChanged,
    this.primaryColor = const Color(0xFF1A6B3C),
  }) : super(key: key);

  @override
  State<CitySelectionWidget> createState() => _CitySelectionWidgetState();
}

class _CitySelectionWidgetState extends State<CitySelectionWidget> {
  final List<String> _predefinedCities = [
    "Ouagadougou", "Bobo-Dioulasso", "Koudougou", "Banfora", "Ouahigouya",
    "Kaya", "Tenkodogo", "Fada N'gourma", "Dédougou", "Houndé",
    "Pouytenga", "Koupéla", "Ziniaré", "Réo", "Gaoua",
    "Autre"
  ];

  String? _selectedCity;
  final TextEditingController _customCityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _parseInitialValue();
    _customCityController.addListener(_onCustomCityChanged);
  }

  void _parseInitialValue() {
    if (widget.initialValue == null || widget.initialValue!.isEmpty) return;
    
    String val = widget.initialValue!.trim();
    if (_predefinedCities.contains(val)) {
      _selectedCity = val;
    } else {
      _selectedCity = "Autre";
      _customCityController.text = val;
    }
  }

  @override
  void dispose() {
    _customCityController.dispose();
    super.dispose();
  }

  void _onCustomCityChanged() {
    if (_selectedCity == "Autre") {
      _notifyChanged();
    }
  }

  void _notifyChanged() {
    if (_selectedCity == "Autre") {
      widget.onChanged(_customCityController.text.trim());
    } else {
      widget.onChanged(_selectedCity ?? "");
    }
  }

  void _setCity(String city) {
    setState(() {
      _selectedCity = city;
      _notifyChanged();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            text: "Ville",
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 14),
            children: [TextSpan(text: " *", style: TextStyle(color: Colors.red, fontSize: 12))],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: _predefinedCities.map((city) {
            final isSelected = _selectedCity == city;
            return ChoiceChip(
              label: Text(city),
              selected: isSelected,
              selectedColor: widget.primaryColor.withOpacity(0.2),
              backgroundColor: Colors.grey.shade100,
              labelStyle: TextStyle(
                color: isSelected ? widget.primaryColor : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              onSelected: (_) => _setCity(city),
            );
          }).toList(),
        ),
        if (_selectedCity == "Autre") ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: _customCityController,
            decoration: InputDecoration(
              hintText: "Précisez votre ville",
              prefixIcon: Icon(Icons.location_city, color: widget.primaryColor),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: widget.primaryColor, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ]
      ],
    );
  }
}
