import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../client/screens/client_profile_screen.dart';
import '../provider/screens/provider_profile_screen.dart';
import '../provider/screens/add_ad_screen.dart';
import '../../services/category_service.dart';
import '../../services/user_service.dart';
import '../../services/ad_service.dart';
import '../../models/user_data.dart';
import '../../models/ad.dart';
import 'ad_detail_screen.dart';
import 'category_ads_screen.dart';

import 'package:provider/provider.dart'; // Added missing provider import
import '../common/verification_badge.dart';
import '../chat/chat_list_screen.dart';
import '../provider/screens/provider_dashboard_screen.dart';
import 'faq_screen.dart';
import '../../models/app_banner.dart';
import '../admin/admin_controller.dart';
import 'package:url_launcher/url_launcher.dart'; // To open target URLs
import '../premium/screens/premium_plans_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final UserService _userService = UserService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _selectedCity = 'Toutes les villes';
  String _searchQuery = '';
  String _categorySearchQuery = '';

  void _navigateToProfile(UserData userData) {
    if (userData.isProvider) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ProviderProfileScreen()));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientProfileScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? "Utilisateur";

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.grey.shade50,
      drawer: _buildDrawer(context, user, primaryColor),
      appBar: _selectedIndex == 4 ? null : AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: primaryColor),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text(
          "Artiyaar",
          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 22),
        ),
        centerTitle: true,
        actions: [
          StreamBuilder<UserData?>(
            stream: user != null ? _userService.getUserDataStream(user.uid) : const Stream.empty(),
            builder: (context, snapshot) {
              final userData = snapshot.data;
              final nameToShow = userData?.name ?? displayName;
              final photoToShow = userData?.photoURL;

              return PopupMenuButton<String>(
                offset: const Offset(0, 50),
                onSelected: (value) {
                  if (value == 'profile' && userData != null) {
                    _navigateToProfile(userData);
                  } else if (value == 'dashboard') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const ProviderDashboardScreen()));
                  } else if (value == 'messages') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatListScreen()));
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'profile',
                    child: ListTile(
                      leading: Icon(Icons.person_outline),
                      title: Text('Mon Profil'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  if (userData?.isProvider == true)
                    const PopupMenuItem(
                      value: 'dashboard',
                      child: ListTile(
                        leading: Icon(Icons.dashboard_outlined),
                        title: Text('Tableau de Bord'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'messages',
                    child: ListTile(
                      leading: Icon(Icons.chat_bubble_outline),
                      title: Text('Messages'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (nameToShow.isNotEmpty) ...[
                        Container(
                          constraints: const BoxConstraints(maxWidth: 80),
                          child: Text(
                            nameToShow,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end, 
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: primaryColor.withOpacity(0.1),
                        backgroundImage: (photoToShow != null && photoToShow.isNotEmpty)
                            ? (photoToShow.startsWith('http') 
                                ? NetworkImage(photoToShow) 
                                : MemoryImage(base64Decode(photoToShow.split(',').last)) as ImageProvider)
                            : null,
                        child: (photoToShow == null || photoToShow.isEmpty)
                            ? const Icon(Icons.person, color: primaryColor, size: 20)
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            }
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeView(primaryColor),
          _buildCategoriesView(primaryColor),
          _buildAdsView(primaryColor),
          _buildPremiumView(primaryColor),
          _buildProfileView(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -2)),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: primaryColor,
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: "Accueil"),
            BottomNavigationBarItem(icon: Icon(Icons.category_outlined), label: "Catégorie"),
            BottomNavigationBarItem(icon: Icon(Icons.campaign_outlined), label: "Annonce"),
            BottomNavigationBarItem(icon: Icon(Icons.star_outline), label: "Premium"),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: "Profil"),
          ],
        ),
      ),
      floatingActionButton: StreamBuilder<UserData?>(
        stream: user != null ? UserService().getUserDataStream(user.uid) : const Stream.empty(),
        builder: (context, snapshot) {
          final userData = snapshot.data;
          if (userData != null && userData.isProvider) {
            return FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AddAdScreen()),
                );
              },
              backgroundColor: primaryColor,
              child: const Icon(Icons.add, color: Colors.white),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildCategoryItem(String title, Widget iconWidget, Color color) {
    return Container(
      width: 100,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2)),
              ],
            ),
            child: iconWidget,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }


  Widget _buildProviderAdCard(Ad ad, Color color) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdDetailScreen(ad: ad),
          ),
        );
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: 100,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: ad.imageUrls.isNotEmpty 
                      ? _buildAdImage(ad.imageUrls[0])
                      : const Center(child: Icon(Icons.image, color: Colors.grey)),
                  ),
                ),
                if (ad.city != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        ad.city!,
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      ad.title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: color),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      "Détail",
                      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      ad.providerName,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (ad.isProviderVerified)
                    const Padding(
                      padding: EdgeInsets.only(left: 4.0),
                      child: VerificationBadge(size: 12),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildAdImage(String imageSource) {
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

  Widget _buildHomeView(Color primaryColor) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Dynamic Banners
          Consumer<AdminController>(
            builder: (context, adminCtrl, child) {
              return StreamBuilder<List<AppBanner>>(
                stream: adminCtrl.getBanners(),
                builder: (context, snapshot) {
                  final banners = snapshot.data?.where((b) => b.isActive).toList() ?? [];
                  
                  if (banners.isEmpty) {
                    return Container(
                      height: 180,
                      width: double.infinity,
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: primaryColor.withOpacity(0.1)),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.campaign_outlined, size: 48, color: primaryColor.withOpacity(0.5)),
                            const SizedBox(height: 8),
                            Text(
                              "Espace Publicitaire",
                              style: TextStyle(color: primaryColor.withOpacity(0.5), fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Container(
                    height: 180,
                    margin: const EdgeInsets.all(16),
                    child: PageView.builder(
                      itemCount: banners.length,
                      itemBuilder: (context, index) {
                        final banner = banners[index];
                        return GestureDetector(
                          onTap: () async {
                            if (banner.targetUrl != null && await canLaunchUrl(Uri.parse(banner.targetUrl!))) {
                              await launchUrl(Uri.parse(banner.targetUrl!));
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              image: DecorationImage(
                                image: MemoryImage(base64Decode(banner.imageUrl.split(',').last)),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: "Rechercher un métier (ex: Plombier)...",
                  prefixIcon: Icon(Icons.search, color: primaryColor),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Categories and Ville selection
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Catégories",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2)),
                    ],
                  ),
                  child: DropdownButton<String>(
                    value: _selectedCity,
                    underline: const SizedBox(),
                    icon: Icon(Icons.location_on, color: primaryColor),
                    style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600),
                    items: ['Toutes les villes', ...CategoryService.commonCities]
                        .map((city) => DropdownMenuItem(value: city, child: Text(city)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedCity = value;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: StreamBuilder<List<String>>(
              stream: CategoryService.getCategoriesStream(),
              builder: (context, snapshot) {
                final categories = snapshot.data ?? [];
                if (categories.isEmpty && snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: categories.map((category) {
                    return _buildCategoryItem(
                      category,
                      CategoryService.buildTradeIcon(category, color: primaryColor, size: 30),
                      primaryColor
                    );
                  }).toList(),
                );
              },
            ),
          ),

          // Dynamic Ad Sections grouped by Trade
          StreamBuilder<List<Ad>>(
            stream: AdService().getAds(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text(
                        snapshot.error.toString().replaceFirst('Exception: ', ''),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => setState(() {}),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Réessayer'),
                      ),
                    ],
                  ),
                );
              }
              if (!snapshot.hasData || snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(48.0),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final allAds = snapshot.data!;
              
              var filteredAds = _selectedCity == 'Toutes les villes'
                  ? allAds
                  : allAds.where((ad) => ad.city?.trim() == _selectedCity.trim()).toList();

              if (_searchQuery.trim().isNotEmpty) {
                final queryLower = _searchQuery.trim().toLowerCase();
                filteredAds = filteredAds.where((ad) {
                  final tradeMatch = ad.trade?.toLowerCase().contains(queryLower) ?? false;
                  final titleMatch = ad.title.toLowerCase().contains(queryLower);
                  return tradeMatch || titleMatch;
                }).toList();
              }

              if (filteredAds.isEmpty) return Padding(padding: const EdgeInsets.all(32.0), child: Center(child: Text("Aucune annonce trouvée")));

              final Map<String, List<Ad>> groupedAds = {};
              for (var ad in filteredAds) {
                final trade = ad.trade ?? "Autres";
                groupedAds.putIfAbsent(trade, () => []).add(ad);
              }

              final trades = groupedAds.keys.toList();
              trades.sort(); // Simplified sorting since categories list is gone
              
              return Column(
                children: trades.map((trade) {
                  final ads = groupedAds[trade]!;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(trade, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CategoryAdsScreen(
                                      trade: trade,
                                      city: _selectedCity,
                                    ),
                                  ),
                                );
                              },
                              child: Text("voir plus", style: TextStyle(color: primaryColor)),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 180,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: ads.length,
                          itemBuilder: (context, index) => _buildProviderAdCard(ads[index], primaryColor),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildCategoriesView(Color primaryColor) {
    return StreamBuilder<List<String>>(
      stream: CategoryService.getCategoriesStream(),
      builder: (context, snapshot) {
        final categories = snapshot.data ?? [];
        if (categories.isEmpty && snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final filteredCategories = categories.where((category) {
          return category.toLowerCase().contains(_categorySearchQuery.toLowerCase());
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Rechercher une catégorie...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                ),
                onChanged: (value) {
                  setState(() {
                    _categorySearchQuery = value;
                  });
                },
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                itemCount: filteredCategories.length,
                itemBuilder: (context, index) {
                  final category = filteredCategories[index];
                  return ListTile(
                    leading: CategoryService.buildTradeIcon(category, color: primaryColor),
                    title: Text(category),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CategoryAdsScreen(
                            trade: category,
                            city: 'Toutes les villes',
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAdsView(Color primaryColor) {
    return const Center(child: Text("Toutes les Annonces"));
  }

  Widget _buildPremiumView(Color primaryColor) {
    return const PremiumPlansScreen();
  }

  Widget _buildProfileView() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text("Veuillez vous connecter"));

    return FutureBuilder<UserData?>(
      future: _userService.getUserData(user.uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final userData = snapshot.data;
        if (userData?.isProvider ?? false) {
          return const ProviderProfileScreen(isTab: true);
        } else {
          return const ClientProfileScreen(isTab: true);
        }
      },
    );
  }

  Widget _buildDrawer(BuildContext context, User? user, Color primaryColor) {
    return Drawer(
      child: StreamBuilder<UserData?>(
        stream: user != null ? _userService.getUserDataStream(user.uid) : const Stream.empty(),
        builder: (context, snapshot) {
          final userData = snapshot.data;
          final nameToShow = userData?.name ?? user?.displayName ?? "Utilisateur";
          final photoToShow = userData?.photoURL;

          return Column(
            children: [
              UserAccountsDrawerHeader(
                decoration: BoxDecoration(color: primaryColor),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  backgroundImage: (photoToShow != null && photoToShow.isNotEmpty)
                      ? (photoToShow.startsWith('http') 
                          ? NetworkImage(photoToShow) 
                          : MemoryImage(base64Decode(photoToShow.split(',').last)) as ImageProvider)
                      : null,
                  child: (photoToShow == null || photoToShow.isEmpty)
                      ? Icon(Icons.person, color: primaryColor, size: 40)
                      : null,
                ),
                accountName: Text(nameToShow, style: const TextStyle(fontWeight: FontWeight.bold)),
                accountEmail: Text(user?.email ?? ""),
              ),
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: const Text("Accueil"),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _selectedIndex = 0);
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text("Mon Profil"),
                onTap: () {
                  Navigator.pop(context);
                  if (userData != null) _navigateToProfile(userData);
                },
              ),
              if (userData?.isProvider == true)
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined),
                  title: const Text("Tableau de Bord"),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const ProviderDashboardScreen()));
                  },
                ),
              ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: const Text("Messages"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatListScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text("FAQ - Aide"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const FAQScreen()));
                },
              ),
              if (userData?.isAdmin == true)
                ListTile(
                  leading: const Icon(Icons.admin_panel_settings, color: Colors.indigo),
                  title: const Text("Administration", style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/admin_dashboard');
                  },
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text("Déconnexion", style: TextStyle(color: Colors.red)),
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
