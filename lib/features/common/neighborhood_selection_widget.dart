import 'package:flutter/material.dart';
import '../../../services/category_service.dart';

class NeighborhoodSelectionWidget extends StatefulWidget {
  final String? selectedCity;
  final String? initialValue;
  final Function(String) onChanged;
  final Color primaryColor;

  const NeighborhoodSelectionWidget({
    Key? key,
    required this.selectedCity,
    this.initialValue,
    required this.onChanged,
    this.primaryColor = const Color(0xFF1A6B3C),
  }) : super(key: key);

  @override
  State<NeighborhoodSelectionWidget> createState() => _NeighborhoodSelectionWidgetState();
}

class _NeighborhoodSelectionWidgetState extends State<NeighborhoodSelectionWidget> {
  String? _selectedNeighborhood;
  final TextEditingController _customNeighborhoodController = TextEditingController();
  List<String> _neighborhoods = [];

  @override
  void initState() {
    super.initState();
    _updateNeighborhoodsList();
    _parseInitialValue();
    _customNeighborhoodController.addListener(_onCustomNeighborhoodChanged);
  }

  @override
  void didUpdateWidget(NeighborhoodSelectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCity != widget.selectedCity) {
      _updateNeighborhoodsList();
      _selectedNeighborhood = null;
      _customNeighborhoodController.clear();
      widget.onChanged("");
    }
  }

  void _updateNeighborhoodsList() {
    _neighborhoods = CategoryService.getNeighborhoodsForCity(widget.selectedCity);
    if (!_neighborhoods.contains("Autre")) {
      _neighborhoods.add("Autre");
    }
  }

  void _parseInitialValue() {
    if (widget.initialValue == null || widget.initialValue!.isEmpty) return;
    
    String val = widget.initialValue!.trim();
    if (_neighborhoods.contains(val)) {
      _selectedNeighborhood = val;
    } else {
      _selectedNeighborhood = "Autre";
      _customNeighborhoodController.text = val;
    }
  }

  @override
  void dispose() {
    _customNeighborhoodController.dispose();
    super.dispose();
  }

  void _onCustomNeighborhoodChanged() {
    if (_selectedNeighborhood == "Autre") {
      _notifyChanged();
    }
  }

  void _notifyChanged() {
    if (_selectedNeighborhood == "Autre") {
      widget.onChanged(_customNeighborhoodController.text.trim());
    } else {
      widget.onChanged(_selectedNeighborhood ?? "");
    }
  }

  void _setNeighborhood(String nbhd) {
    setState(() {
      _selectedNeighborhood = nbhd;
      _notifyChanged();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedCity == null || widget.selectedCity!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            text: "Quartier",
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 14),
            children: [TextSpan(text: " *", style: TextStyle(color: Colors.red, fontSize: 12))],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: _neighborhoods.map((nbhd) {
            final isSelected = _selectedNeighborhood == nbhd;
            return ChoiceChip(
              label: Text(nbhd),
              selected: isSelected,
              selectedColor: widget.primaryColor.withOpacity(0.2),
              backgroundColor: Colors.grey.shade100,
              labelStyle: TextStyle(
                color: isSelected ? widget.primaryColor : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              onSelected: (_) => _setNeighborhood(nbhd),
            );
          }).toList(),
        ),
        if (_selectedNeighborhood == "Autre") ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: _customNeighborhoodController,
            decoration: InputDecoration(
              hintText: "Précisez votre quartier",
              prefixIcon: Icon(Icons.home_work_outlined, color: widget.primaryColor),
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
