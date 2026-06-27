import 'package:flutter/material.dart';

class TradeSelectionWidget extends StatefulWidget {
  final String? initialValue;
  final Function(String) onChanged;
  final Color primaryColor;

  const TradeSelectionWidget({
    Key? key,
    this.initialValue,
    required this.onChanged,
    this.primaryColor = const Color(0xFF1A6B3C),
  }) : super(key: key);

  @override
  State<TradeSelectionWidget> createState() => _TradeSelectionWidgetState();
}

class _TradeSelectionWidgetState extends State<TradeSelectionWidget> {
  final List<String> _predefinedTrades = [
    "Plombier",
    "Électricien",
    "Menuisier",
    "Mécanicien",
    "Coiffeur / Coiffeuse",
    "Jardinier",
    "Peintre",
    "Maçon",
    "Nettoyage",
    "Informaticien",
    "Tailleur",
    "Froid et Climatisation",
    "Autre"
  ];

  List<String> _selectedTrades = [];
  final TextEditingController _customTradeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _parseInitialValue();
    _customTradeController.addListener(_onCustomTradeChanged);
  }

  void _parseInitialValue() {
    if (widget.initialValue == null || widget.initialValue!.isEmpty || widget.initialValue == "Prestataire") return;
    final parts = widget.initialValue!.split(",").map((e) => e.trim()).toList();
    for (var part in parts) {
      if (_predefinedTrades.contains(part)) {
        _selectedTrades.add(part);
      } else if (part.isNotEmpty) {
        if (!_selectedTrades.contains("Autre")) {
          _selectedTrades.add("Autre");
        }
        _customTradeController.text = part;
      }
    }
  }

  @override
  void dispose() {
    _customTradeController.dispose();
    super.dispose();
  }

  void _onCustomTradeChanged() {
    if (_selectedTrades.contains("Autre")) {
      _notifyChanged();
    }
  }

  void _notifyChanged() {
    List<String> finalTrades = [];
    for (var t in _selectedTrades) {
      if (t == "Autre") {
        if (_customTradeController.text.trim().isNotEmpty) {
          finalTrades.add(_customTradeController.text.trim());
        }
      } else {
        finalTrades.add(t);
      }
    }
    widget.onChanged(finalTrades.join(", "));
  }

  void _toggleTrade(String trade) {
    setState(() {
      if (_selectedTrades.contains(trade)) {
        _selectedTrades.remove(trade);
      } else {
        if (_selectedTrades.length >= 2) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Vous pouvez sélectionner 2 métiers au maximum.")),
          );
          return;
        }
        _selectedTrades.add(trade);
      }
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
            text: "Métier(s)",
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 14),
            children: [TextSpan(text: " * (Max 2)", style: TextStyle(color: Colors.red, fontSize: 12))],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: _predefinedTrades.map((trade) {
            final isSelected = _selectedTrades.contains(trade);
            return ChoiceChip(
              label: Text(trade),
              selected: isSelected,
              selectedColor: widget.primaryColor.withOpacity(0.2),
              backgroundColor: Colors.grey.shade100,
              labelStyle: TextStyle(
                color: isSelected ? widget.primaryColor : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              onSelected: (_) => _toggleTrade(trade),
            );
          }).toList(),
        ),
        if (_selectedTrades.contains("Autre")) ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: _customTradeController,
            decoration: InputDecoration(
              hintText: "Précisez votre métier",
              prefixIcon: Icon(Icons.work_outline, color: widget.primaryColor),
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
