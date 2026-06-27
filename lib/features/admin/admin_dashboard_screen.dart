import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'admin_controller.dart';
import '../../models/user_data.dart';
import '../../models/ad.dart';
import '../../models/app_banner.dart';
import '../../services/category_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _currentIndex = 0;

  final List<Widget> _views = [
    const AdminStatsView(),
    const AdminUsersView(),
    const AdminAdsView(),
    const AdminBannersView(),
    const AdminCategoriesView(),
  ];

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration Artiyaar', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _views[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Stats'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Users'),
          BottomNavigationBarItem(icon: Icon(Icons.campaign), label: 'Annonces'),
          BottomNavigationBarItem(icon: Icon(Icons.image), label: 'Pubs'),
          BottomNavigationBarItem(icon: Icon(Icons.category), label: 'Métiers'),
        ],
      ),
    );
  }
}

// 1. STATS VIEW
class AdminStatsView extends StatelessWidget {
  const AdminStatsView({super.key});

  @override
  Widget build(BuildContext context) {
    final adminCtrl = Provider.of<AdminController>(context);
    return StreamBuilder<Map<String, int>>(
      stream: adminCtrl.getStats(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final stats = snapshot.data!;
        
        return GridView.count(
          padding: const EdgeInsets.all(16),
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _buildStatCard('Utilisateurs', stats['totalUsers'].toString(), Icons.people, Colors.blue),
            _buildStatCard('Prestataires', stats['providers'].toString(), Icons.work, Colors.orange),
            _buildStatCard('Clients', stats['clients'].toString(), Icons.person, Colors.green),
            _buildStatCard('Annonces', stats['totalAds'].toString(), Icons.campaign, Colors.purple),
            _buildStatCard('Admins', stats['admins'].toString(), Icons.security, Colors.red),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 36),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

// 2. USERS VIEW
class AdminUsersView extends StatefulWidget {
  const AdminUsersView({super.key});

  @override
  State<AdminUsersView> createState() => _AdminUsersViewState();
}

class _AdminUsersViewState extends State<AdminUsersView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminController>(context, listen: false).fetchPagedUsers(refresh: true);
    });
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
        Provider.of<AdminController>(context, listen: false).fetchPagedUsers(query: _query);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final adminCtrl = Provider.of<AdminController>(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: "Rechercher un utilisateur...",
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onChanged: (val) {
              setState(() => _query = val);
              adminCtrl.fetchPagedUsers(refresh: true, query: val);
            },
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            itemCount: adminCtrl.pagedUsers.length + (adminCtrl.hasMoreUsers ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == adminCtrl.pagedUsers.length) {
                return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
              }
              final user = adminCtrl.pagedUsers[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: (user.photoURL != null && user.photoURL!.isNotEmpty)
                      ? (user.photoURL!.startsWith('http') 
                          ? NetworkImage(user.photoURL!) 
                          : MemoryImage(base64Decode(user.photoURL!.split(',').last)) as ImageProvider)
                      : null,
                  child: user.photoURL == null ? const Icon(Icons.person) : null,
                ),
                title: Text(user.name),
                subtitle: Text("${user.role} - ${user.email}"),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (user.role == 'Provider')
                      IconButton(
                        icon: Icon(Icons.verified, color: user.isVerified ? Colors.blue : Colors.grey.shade300),
                        onPressed: () => _toggleVerification(context, user, adminCtrl),
                        tooltip: "Certifier le prestataire",
                      ),
                    IconButton(
                      icon: Icon(user.isAdmin ? Icons.security : Icons.security_outlined, color: user.isAdmin ? Colors.red : Colors.grey),
                      onPressed: () => _toggleAdmin(context, user, adminCtrl),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.grey),
                      onPressed: () => _confirmDelete(context, user, adminCtrl),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _toggleAdmin(BuildContext context, UserData user, AdminController ctrl) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(user.isAdmin ? "Retirer les droits Admin ?" : "Nommer Admin ?"),
        content: Text("Voulez-vous modifier les droits de ${user.name} ?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          TextButton(onPressed: () {
            ctrl.toggleAdminStatus(user.uid, !user.isAdmin);
            Navigator.pop(context);
          }, child: const Text("Confirmer")),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, UserData user, AdminController ctrl) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer l'utilisateur ?"),
        content: Text("Cette action est irréversible pour ${user.name}."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          TextButton(onPressed: () {
            ctrl.deleteUser(user.uid);
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Utilisateur supprimé")));
            ctrl.fetchPagedUsers(refresh: true);
          }, child: const Text("Supprimer", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  void _toggleVerification(BuildContext context, UserData user, AdminController ctrl) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(user.isVerified ? "Révoquer la certification ?" : "Certifier ce prestataire ?"),
        content: Text("Voulez-vous changer le statut de certification de ${user.name} ?\nLe badge bleu ${user.isVerified ? 'disparaîtra' : 'apparaîtra'} sur son profil."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          TextButton(onPressed: () {
            ctrl.toggleVerification(user.uid, !user.isVerified);
            Navigator.pop(context);
          }, child: const Text("Confirmer")),
        ],
      ),
    );
  }
}

// 3. ADS VIEW
class AdminAdsView extends StatelessWidget {
  const AdminAdsView({super.key});

  @override
  Widget build(BuildContext context) {
    final adminCtrl = Provider.of<AdminController>(context);
    return StreamBuilder<List<Ad>>(
      stream: adminCtrl.getAllAds(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final ads = snapshot.data!;
        return ListView.builder(
          itemCount: ads.length,
          itemBuilder: (context, index) {
            final ad = ads[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: ad.imageUrls.isNotEmpty 
                  ? Image.memory(base64Decode(ad.imageUrls[0].split(',').last), width: 50, height: 50, fit: BoxFit.cover)
                  : const Icon(Icons.image_not_supported),
                title: Text(ad.title),
                subtitle: Text("${ad.providerName} - ${ad.trade}"),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.grey),
                  onPressed: () => _confirmDeleteAd(context, ad, adminCtrl),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteAd(BuildContext context, Ad ad, AdminController ctrl) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer l'annonce ?"),
        content: Text("Voulez-vous supprimer '${ad.title}' ?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          TextButton(onPressed: () {
            ctrl.deleteAd(ad.id!);
            Navigator.pop(context);
          }, child: const Text("Supprimer", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}

// 4. BANNERS VIEW
class AdminBannersView extends StatelessWidget {
  const AdminBannersView({super.key});

  @override
  Widget build(BuildContext context) {
    final adminCtrl = Provider.of<AdminController>(context);
    return Scaffold(
      body: StreamBuilder<List<AppBanner>>(
        stream: adminCtrl.getBanners(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final banners = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: banners.length,
            itemBuilder: (context, index) {
              final banner = banners[index];
              return Card(
                child: Column(
                  children: [
                    Image.memory(base64Decode(banner.imageUrl.split(',').last), height: 150, width: double.infinity, fit: BoxFit.cover),
                    ListTile(
                      title: Text(banner.targetUrl ?? "Pas de lien"),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: banner.isActive,
                            onChanged: (val) => adminCtrl.toggleBannerStatus(banner.id, val),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.grey),
                            onPressed: () => adminCtrl.deleteBanner(banner.id),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addBanner(context, adminCtrl),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _addBanner(BuildContext context, AdminController ctrl) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200);
    
    if (image != null) {
      final bytes = await image.readAsBytes();
      final base64 = base64Encode(bytes);
      final urlCtrl = TextEditingController();
      
      if (!context.mounted) return;
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Paramètres de la pub"),
          content: TextField(
            controller: urlCtrl,
            decoration: const InputDecoration(hintText: "URL cible (optionnel)"),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
            TextButton(onPressed: () {
              ctrl.addBanner(base64, urlCtrl.text.trim());
              Navigator.pop(context);
            }, child: const Text("Ajouter")),
          ],
        ),
      );
    }
  }
}

// 5. CATEGORIES VIEW
class AdminCategoriesView extends StatelessWidget {
  const AdminCategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<String>>(
        stream: CategoryService.getCategoriesStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final categories = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              return ListTile(
                leading: CategoryService.buildTradeIcon(cat, color: const Color(0xFF1A6B3C)),
                title: Text(cat),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.grey),
                  onPressed: () => _confirmDeleteCat(context, cat),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addCategory(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _addCategory(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Ajouter un Métier"),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: "Nom du métier (ex: Jardinier)"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          TextButton(onPressed: () {
            if (ctrl.text.trim().isNotEmpty) {
              CategoryService.addCategory(ctrl.text.trim());
              Navigator.pop(context);
            }
          }, child: const Text("Ajouter")),
        ],
      ),
    );
  }

  void _confirmDeleteCat(BuildContext context, String trade) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer cette catégorie ?"),
        content: Text("Cela n'affectera pas les annonces existantes mais le métier ne sera plus sélectionnable."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          TextButton(onPressed: () {
            CategoryService.deleteCategory(trade);
            Navigator.pop(context);
          }, child: const Text("Supprimer", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}
