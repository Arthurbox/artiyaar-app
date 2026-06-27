import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CategoryService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _categoriesCollection = 'categories';

  static const List<String> commonTrades = [
    "Maçon",
    "Menuisier",
    "Charpentier",
    "Plombier",
    "Électricien",
    "Peintre en bâtiment",
    "Carreleur",
    "Soudeur",
    "Serrurier",
    "Plâtrier",
    "Bois et ameublement",
    "Ébéniste",
    "Sculpteur sur bois",
    "Fabricant de meubles",
    "Tourneur sur bois",
    "Textile et habillement",
    "Couturier",
    "Styliste",
    "Brodeur",
    "Tisserand",
    "Teinturier",
    "Cordonnier",
    "Maroquinier",
    "Métaux et bijoux",
    "Forgeron",
    "Bijoutier",
    "Orfèvre",
    "Ferronnier",
    "Alimentation",
    "Boulanger",
    "Pâtissier",
    "Boucher",
    "Charcutier",
    "Chocolatier",
    "Glacier",
    "Arts et décoration",
    "Potier",
    "Céramiste",
    "Sculpteur",
    "Peintre d'art",
    "Calligraphe",
    "Encadreur",
    "Entretien et services",
    "Coiffeur",
    "Esthéticien",
    "Mécanicien automobile",
    "Réparateur de motos",
    "Réparateur de téléphones",
    "Horloger",
    "Artisanat traditionnel",
    "Fabricant de paniers",
    "Vannier",
    "Tanneur",
    "Fabricant de chaussures en cuir",
    "Fabricant de bijoux traditionnels",
    "Sculpteur de masques",
    "Fabricant de calebasses décorées",
    "Tisserand de pagnes traditionnels",
    "Autre"
  ];

  static const List<String> commonCities = [
    "Ouagadougou", "Bobo-Dioulasso", "Koudougou", "Banfora", "Ouahigouya",
    "Kaya", "Tenkodogo", "Fada N'gourma", "Dédougou", "Houndé",
    "Pouytenga", "Koupéla", "Ziniaré", "Réo", "Gaoua",
    "Autre"
  ];

  static const Map<String, List<String>> cityNeighborhoods = {
    "Ouagadougou": [
      "Patte d'Oie", "Dassasgho", "Wemtenga", "Gounghin", "Paspanga", 
      "Koulouba", "Larlé", "Tampouy", "Somgandé", "Cissin", "Karpala", 
      "Zabré Daaga", "Ouaga 2000", "Saaba", "Boassa", "Baskuy", "Nongr-Massom"
    ],
    "Bobo-Dioulasso": [
      "Accart-ville", "Bolomakoté", "Colma", "Diarradougou", "Dogona", 
      "Koko", "Lafiabougou", "Niéneta", "Sarfalao", "Tounouma", "Yelembougou"
    ],
    "Koudougou": [
      "Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4", "Secteur 5", 
      "Secteur 10", "Bourkina", "Nayala", "Palogo", "Sig-Noghin"
    ],
    "Banfora": [
      "Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4", "Secteur 5", "Tatana"
    ],
    "Ouahigouya": [
      "Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4", "Secteur 5"
    ],
    "Kaya": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4", "Secteur 5", "Secteur 6"],
    "Tenkodogo": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4", "Secteur 5"],
    "Fada N'gourma": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4", "Secteur 5"],
    "Dédougou": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4", "Secteur 5"],
    "Houndé": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4", "Secteur 5"],
    "Pouytenga": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4"],
    "Koupéla": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4"],
    "Ziniaré": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4"],
    "Réo": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4"],
    "Gaoua": ["Secteur 1", "Secteur 2", "Secteur 3", "Secteur 4"],
  };

  static List<String> getNeighborhoodsForCity(String? city) {
    if (city == null || city == "Autre" || !cityNeighborhoods.containsKey(city)) {
      return ["Autre"];
    }
    final list = List<String>.from(cityNeighborhoods[city]!);
    list.sort();
    list.add("Autre");
    return list;
  }

  // Map of keywords to icons
  static final Map<String, IconData> _iconMap = {
    'elec': Icons.bolt,
    'maçon': Icons.foundation,
    'informati': Icons.computer,
    'soud': Icons.precision_manufacturing,
    'photo': Icons.camera_alt,
    'coutu': Icons.content_cut,
    'plomb': Icons.water_drop,
    'menui': Icons.carpenter,
    'peint': Icons.format_paint,
    'jardin': Icons.yard,
    'mecani': Icons.car_repair,
    'coiff': Icons.content_cut,
    'nettoy': Icons.cleaning_services,
    'cuisin': Icons.restaurant,
    'patiss': Icons.cake,
    'transp': Icons.local_shipping,
    'livrai': Icons.delivery_dining,
    'enseign': Icons.school,
    'sante': Icons.medical_services,
    'sport': Icons.sports_soccer,
    'art': Icons.palette,
    'froid': Icons.ac_unit,
    'clim': Icons.ac_unit,
    'securit': Icons.security,
    'nounou': Icons.child_care,
    'boutique': Icons.store,
    'vitr': Icons.window,
  };

  static dynamic getIconOrImageForTrade(String trade) {
    final lowerTrade = trade.toLowerCase();
    
    // Custom images check
    if (lowerTrade.contains('coiff')) {
      return 'assets/images/tondeuse_icon.png';
    }

    for (var entry in _iconMap.entries) {
      if (lowerTrade.contains(entry.key)) {
        return entry.value;
      }
    }
    return Icons.work_outline;
  }
  
  static Widget buildTradeIcon(String trade, {Color? color, double size = 24.0}) {
    final iconOrImage = getIconOrImageForTrade(trade);
    if (iconOrImage is String) {
      return Image.asset(
        iconOrImage,
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
    } else if (iconOrImage is IconData) {
      return Icon(iconOrImage, color: color, size: size);
    }
    return Icon(Icons.work_outline, color: color, size: size);
  }
  
  /// Removes French diacritics for accent-insensitive comparison
  static String _removeDiacritics(String s) {
    const withAccents    = 'àáâäãåāæçćčèéêëēėęîïíīįìðłñńôòóõœøōùúûüūűůýÿžźżÀÁÂÄÃÅĀÆÇĆČÈÉÊËĒĖĘÎÏÍĪĮÌÐŁÑŃÔÒÓÕŒØŌÙÚÛÜŪŰŮÝŸŽŹŻ';
    const withoutAccents = 'aaaaaaaceecceeeeeeeiiiiiidlnnoooooooouuuuuuuyyzzaaaaaaaeccceeeeeeeiiiiiidlnnoooooooouuuuuuuyyzz';
    var result = s;
    for (var i = 0; i < withAccents.length; i++) {
      result = result.replaceAll(withAccents[i], withoutAccents[i]);
    }
    return result;
  }

  /// Canonical trade names — single source of truth
  static const List<String> _canonicalTrades = [
    'Électricien', 'Plombier', 'Maçon', 'Menuisier', 'Peintre', 'Vitrier',
    'Mécanicien', 'Soudeur', 'Jardinier', 'Coiffeur', 'Couturier',
    'Cuisinier', 'Pâtissier', 'Photographe', 'Informaticien',
    'Technicien Froid/Clim', 'Femme de ménage', 'Chauffeur',
    'Livreur', 'Agent de sécurité', 'Nounou', 'Gérant de boutique',
  ];

  /// Keyword → canonical trade mapping (accent-insensitive keys)
  static const Map<String, String> _tradeKeywords = {
    'elec'      : 'Électricien',
    'electrici' : 'Électricien',
    'plomb'     : 'Plombier',
    'macon'     : 'Maçon',  // covers maçon, macon, MAÇON, etc.
    'menui'     : 'Menuisier',
    'peint'     : 'Peintre',
    'vitr'      : 'Vitrier',
    'mecani'    : 'Mécanicien',
    'mechan'    : 'Mécanicien',
    'soud'      : 'Soudeur',
    'jardin'    : 'Jardinier',
    'coiff'     : 'Coiffeur',
    'coutu'     : 'Couturier',
    'cuisin'    : 'Cuisinier',
    'patiss'    : 'Pâtissier',
    'pastis'    : 'Pâtissier',
    'photo'     : 'Photographe',
    'informati' : 'Informaticien',
    'informat'  : 'Informaticien',
    'froid'     : 'Technicien Froid/Clim',
    'clim'      : 'Technicien Froid/Clim',
    'menage'    : 'Femme de ménage',
    'femme de'  : 'Femme de ménage',
    'chauffeur' : 'Chauffeur',
    'livrai'    : 'Livreur',
    'livreur'   : 'Livreur',
    'securit'   : 'Agent de sécurité',
    'nounou'    : 'Nounou',
    'garde'     : 'Nounou',
    'boutique'  : 'Gérant de boutique',
    'gerant'    : 'Gérant de boutique',
    'nettoy'    : 'Femme de ménage',
    'transport' : 'Chauffeur',
  };

  static String normalizeTrade(String? rawTrade) {
    if (rawTrade == null || rawTrade.trim().isEmpty) return 'Général';

    final trimmed = rawTrade.trim();

    // 1. Exact match against canonical names (case-insensitive)
    for (final canonical in _canonicalTrades) {
      if (canonical.toLowerCase() == trimmed.toLowerCase()) return canonical;
    }

    // 2. Accent-insensitive keyword matching
    final lower = _removeDiacritics(trimmed.toLowerCase());
    for (final entry in _tradeKeywords.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }

    // 3. Fallback: title-case the raw input
    return trimmed.split(' ').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  // Fetch categories from Firestore
  static Stream<List<String>> getCategoriesStream() {
    return _firestore.collection(_categoriesCollection).orderBy('name').snapshots().map((snap) {
      final firestoreCats = snap.docs.map((doc) => doc.get('name') as String).toSet();
      final allCats = {...commonTrades, ...firestoreCats}.toList();
      
      // Ensure "Autre" is always last
      allCats.remove('Autre');
      allCats.sort();
      allCats.add('Autre');
      
      return allCats;
    });
  }


  static Future<void> addCategory(String trade) async {
    final normalized = normalizeTrade(trade);
    final existing = await _firestore.collection(_categoriesCollection)
        .where('name', isEqualTo: normalized)
        .get();
    
    if (existing.docs.isEmpty) {
      await _firestore.collection(_categoriesCollection).add({
        'name': normalized,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  static Future<void> deleteCategory(String trade) async {
    final snap = await _firestore.collection(_categoriesCollection)
        .where('name', isEqualTo: trade)
        .get();
    for (var doc in snap.docs) {
      await doc.reference.delete();
    }
  }
}

