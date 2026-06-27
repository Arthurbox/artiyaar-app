import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import 'category_service.dart';

class AiService {
  // CLÉ API GEMINI
  static const String _apiKey = 'AIzaSyALQngvwg3WJbI7ZOcbkefV_OrkzP9bsxA';
  
  late final GenerativeModel _model;

  AiService() {
    _model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: _apiKey,
    );
  }

  Future<String> classifyAd(String description) async {
    try {
      if (description.trim().isEmpty) return 'Autre';

      final prompt = '''
Tu es un assistant IA chargé de classer des annonces de services dans des catégories métier.
Voici la description de l'annonce :
"$description"

Choisis la catégorie métier la plus appropriée parmi la liste exacte suivante :
${CategoryService.commonTrades.join(', ')}

Réponds UNIQUEMENT avec le nom de la catégorie choisie parmi la liste, sans aucun autre texte, ponctuation ou guillemets. Si aucune catégorie ne correspond vraiment, réponds "Autre".
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      
      String result = response.text?.trim() ?? 'Autre';
      
      // Nettoyage au cas où l'IA ajouterait des guillemets ou de la ponctuation
      result = result.replaceAll('"', '').replaceAll("'", "").trim();
      
      // Vérification stricte contre la liste
      for (final trade in CategoryService.commonTrades) {
        if (result.toLowerCase() == trade.toLowerCase()) {
          return trade;
        }
      }
      
      // Vérification souple (si le texte généré contient le métier)
      for (final trade in CategoryService.commonTrades) {
        if (result.toLowerCase().contains(trade.toLowerCase())) {
          return trade;
        }
      }

      return 'Autre';
    } catch (e) {
      debugPrint('AiService: Error classifying ad: $e');
      return 'Autre';
    }
  }
}
