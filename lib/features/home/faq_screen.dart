import 'package:flutter/material.dart';

class FAQScreen extends StatelessWidget {
  const FAQScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);
    
    final List<Map<String, String>> faqs = [
      {
        "question": "Comment publier une annonce ?",
        "answer": "Cliquez sur le bouton '+' en bas à droite de l'écran d'accueil. Remplissez le formulaire avec les détails de votre prestation et ajoutez jusqu'à 3 photos."
      },
      {
        "question": "Comment contacter un prestataire ?",
        "answer": "Cliquez sur une annonce pour voir les détails. Vous pouvez ensuite appeler, envoyer un message WhatsApp ou utiliser le chat interne de l'application."
      },
      {
        "question": "L'application est-elle gratuite ?",
        "answer": "L'utilisation de base et la consultation des annonces sont gratuites. Certaines fonctionnalités 'Premium' peuvent être payantes."
      },
      {
        "question": "Comment modifier mon profil ?",
        "answer": "Allez dans l'onglet 'Profil' de la barre de navigation ou via le menu latéral, puis cliquez sur l'icône de modification."
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("FAQ - Aide", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: primaryColor),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: faqs.length,
        separatorBuilder: (context, index) => const Divider(),
        itemBuilder: (context, index) {
          return ExpansionTile(
            title: Text(
              faqs[index]["question"]!,
              style: const TextStyle(fontWeight: FontWeight.bold, color: primaryColor),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(faqs[index]["answer"]!),
              ),
            ],
          );
        },
      ),
    );
  }
}
