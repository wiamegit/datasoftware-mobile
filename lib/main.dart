import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/splash_screen.dart';
import 'screens/search_screen.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/historique_screen.dart';
import 'screens/chatbot_screen.dart';
import 'screens/produits_screen.dart';
import 'screens/profil_screen.dart';
import 'screens/statistiques_screen.dart';
import 'screens/vente_screen.dart';
import 'screens/alertes_screen.dart';
import 'screens/predictions_screen.dart';
import 'screens/analytique_screen.dart';
import 'screens/clients_screen.dart';
import 'screens/fournisseurs_screen.dart';
import 'services/alert_service.dart';
import 'services/connectivity_service.dart';
import 'services/sync_service.dart';
import 'theme/app_theme.dart';
import 'providers/app_provider.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  final connectivityService = ConnectivityService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider.value(value: connectivityService),
      ],
      child: const DataSoftwareApp(),
    ),
  );
}

class DataSoftwareApp extends StatelessWidget {
  const DataSoftwareApp({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return MaterialApp(
      title: 'DataSoftware POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: provider.themeMode,
      locale: provider.locale,
      supportedLocales: const [
        Locale('fr'),
        Locale('en'),
      ],
      localizationsDelegates: [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: '/splash',
      routes: {
        '/splash': (_) => const SplashScreen(),
        '/login': (ctx) => LoginScreen(
            onLogin: () =>
                Navigator.pushReplacementNamed(ctx, '/home')),
        '/home': (ctx) => MainScreen(
            onLogout: () =>
                Navigator.pushReplacementNamed(ctx, '/login')),
        '/clients': (_) => const ClientsScreen(),
        '/fournisseurs': (_) => const FournisseursScreen(),
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  final VoidCallback onLogout;
  const MainScreen({super.key, required this.onLogout});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  int _alertCount = 0;
  String _userName = '';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const DashboardScreen(),
      const VenteScreen(),
      const ChatbotScreen(),
      const ProduitsScreen(),
      ProfilScreen(onLogout: widget.onLogout),
    ];
    _initAlertes();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _userName = prefs.getString('user') ?? 'Utilisateur');
  }

  Future<void> _initAlertes() async {
    await AlertService().init();
    await AlertService().verifierAlertes(context, showSnackbar: true);
    setState(() => _alertCount = AlertService().alertCount);
  }

  void _navigateTo(Widget screen) {
    Navigator.pop(context);
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => screen,
        transitionsBuilder: (_, animation, __, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final connectivity = context.watch<ConnectivityService>();
    final isDark = provider.isDark;
    final isEn = provider.localeCode == 'en';

    if (connectivity.isOnline) {
      SyncService().syncAll();
    }

    return Scaffold(
      key: _scaffoldKey,
      body: Column(
        children: [
          if (!connectivity.isOnline)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              color: const Color(0xFFDC2626),
              child: SafeArea(
                bottom: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.wifi_off, color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        isEn
                            ? 'Offline mode — data may not be up to date'
                            : 'Mode hors ligne — données peuvent ne pas être à jour',
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: _screens[_currentIndex]),
        ],
      ),

      drawer: Drawer(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        child: Column(
          children: [
            // En-tête
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text('DS',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(_userName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text('DataSoftware POS',
                          style: TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: connectivity.isOnline
                              ? Colors.green.withOpacity(0.3)
                              : Colors.red.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              connectivity.isOnline ? Icons.wifi : Icons.wifi_off,
                              color: Colors.white,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              connectivity.isOnline
                                  ? (isEn ? 'Online' : 'En ligne')
                                  : (isEn ? 'Offline' : 'Hors ligne'),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Barre de recherche
            Container(
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: const Icon(Icons.search,
                    color: Color(0xFF94A3B8), size: 20),
                title: Text(
                  isEn ? 'Search...' : 'Rechercher...',
                  style: TextStyle(
                      color: isDark ? Colors.white54 : const Color(0xFF94A3B8),
                      fontSize: 14),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (_, animation, __) => const SearchScreen(),
                      transitionsBuilder: (_, animation, __, child) =>
                          FadeTransition(opacity: animation, child: child),
                      transitionDuration: const Duration(milliseconds: 200),
                    ),
                  );
                },
                dense: true,
              ),
            ),

            // Menu items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: [
                  _DrawerSection(
                      title: isEn ? 'NAVIGATION' : 'NAVIGATION',
                      isDark: isDark),
                  _DrawerItem(
                    icon: Icons.dashboard_outlined,
                    label: isEn ? 'Dashboard' : 'Tableau de bord',
                    isActive: _currentIndex == 0,
                    isDark: isDark,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 0);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.point_of_sale_outlined,
                    label: isEn ? 'Sales' : 'Vente',
                    isActive: _currentIndex == 1,
                    isDark: isDark,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 1);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.inventory_2_outlined,
                    label: isEn ? 'Products' : 'Produits',
                    isActive: _currentIndex == 3,
                    isDark: isDark,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 3);
                    },
                  ),
                  const SizedBox(height: 8),
                  _DrawerSection(
                      title: isEn ? 'CLIENTS & SUPPLIERS' : 'CLIENTS & FOURNISSEURS',
                      isDark: isDark),
                  _DrawerItem(
                    icon: Icons.people_outline,
                    label: isEn ? 'Clients' : 'Clients',
                    color: const Color(0xFF1E3A8A),
                    isDark: isDark,
                    onTap: () => _navigateTo(const ClientsScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.local_shipping_outlined,
                    label: isEn ? 'Suppliers' : 'Fournisseurs',
                    color: const Color(0xFF0f766e),
                    isDark: isDark,
                    onTap: () => _navigateTo(const FournisseursScreen()),
                  ),
                  const SizedBox(height: 8),
                  _DrawerSection(
                      title: isEn ? 'TOOLS' : 'OUTILS', isDark: isDark),
                  _DrawerItem(
                    icon: Icons.bar_chart,
                    label: isEn ? 'Statistics' : 'Statistiques',
                    isDark: isDark,
                    onTap: () => _navigateTo(const StatistiquesScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.analytics_outlined,
                    label: isEn ? 'Advanced Analytics' : 'Analytique avancée',
                    color: const Color(0xFF0891B2),
                    isDark: isDark,
                    onTap: () => _navigateTo(const AnalytiqueScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.receipt_long,
                    label: isEn ? 'Sales History' : 'Historique des ventes',
                    isDark: isDark,
                    onTap: () => _navigateTo(const HistoriqueScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.qr_code_scanner,
                    label: isEn ? 'Barcode Scanner' : 'Scanner code-barre',
                    isDark: isDark,
                    onTap: () => _navigateTo(const ScannerScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.auto_awesome,
                    label: isEn ? 'AI Predictions' : 'Prédictions IA',
                    color: const Color(0xFF6C3DE0),
                    isDark: isDark,
                    onTap: () => _navigateTo(const PredictionsScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.notifications_active_outlined,
                    label: isEn ? 'Stock Alerts' : 'Alertes Stock',
                    color: const Color(0xFFDC2626),
                    badgeCount: _alertCount,
                    isDark: isDark,
                    onTap: () => _navigateTo(const AlertesScreen()),
                  ),
                  const SizedBox(height: 8),
                  _DrawerSection(
                      title: isEn ? 'ASSISTANT' : 'ASSISTANT',
                      isDark: isDark),
                  _DrawerItem(
                    icon: Icons.smart_toy_outlined,
                    label: 'DataBot',
                    isActive: _currentIndex == 2,
                    color: const Color(0xFF6C3DE0),
                    isDark: isDark,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 2);
                    },
                  ),
                  const SizedBox(height: 8),
                  _DrawerSection(
                      title: isEn ? 'ACCOUNT' : 'COMPTE', isDark: isDark),
                  _DrawerItem(
                    icon: Icons.person_outline,
                    label: isEn ? 'My Profile' : 'Mon profil',
                    isActive: _currentIndex == 4,
                    isDark: isDark,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 4);
                    },
                  ),

                  // Toggle Dark Mode
                  Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 2),
                    child: SwitchListTile(
                      secondary: Icon(
                        isDark ? Icons.dark_mode : Icons.light_mode_outlined,
                        color: isDark ? Colors.amber : const Color(0xFF94A3B8),
                        size: 22,
                      ),
                      title: Text(
                        isEn ? 'Dark Mode' : 'Mode sombre',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1E293B),
                        ),
                      ),
                      value: isDark,
                      onChanged: (_) => provider.toggleTheme(),
                      activeColor: const Color(0xFF3B82F6),
                      dense: true,
                    ),
                  ),

                  // Toggle Langue
                  Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 2),
                    child: ListTile(
                      leading: Icon(
                        Icons.language,
                        color: isDark
                            ? Colors.white54
                            : const Color(0xFF94A3B8),
                        size: 22,
                      ),
                      title: Text(
                        isEn ? 'Language' : 'Langue',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1E293B),
                        ),
                      ),
                      trailing: DropdownButton<String>(
                        value: provider.localeCode,
                        underline: const SizedBox(),
                        dropdownColor: isDark
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        items: [
                          DropdownMenuItem(
                            value: 'fr',
                            child: Row(
                              children: [
                                const Text('🇫🇷 ',
                                    style: TextStyle(fontSize: 16)),
                                Text('Français',
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black)),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'en',
                            child: Row(
                              children: [
                                const Text('🇬🇧 ',
                                    style: TextStyle(fontSize: 16)),
                                Text('English',
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black)),
                              ],
                            ),
                          ),
                        ],
                        onChanged: (val) => provider.setLocale(val!),
                      ),
                      dense: true,
                    ),
                  ),

                  _DrawerItem(
                    icon: Icons.logout,
                    label: isEn ? 'Logout' : 'Déconnexion',
                    color: const Color(0xFFDC2626),
                    isDark: isDark,
                    onTap: () async {
                      Navigator.pop(context);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.clear();
                      widget.onLogout();
                    },
                  ),
                ],
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: isDark
                            ? Colors.white12
                            : Colors.grey.shade100)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 14,
                      color: isDark
                          ? Colors.white38
                          : const Color(0xFF94A3B8)),
                  const SizedBox(width: 8),
                  Text('DataSoftware POS v1.0',
                      style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? Colors.white38
                              : const Color(0xFF94A3B8))),
                ],
              ),
            ),
          ],
        ),
      ),

      // BOTTOM NAV
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard,
                  label: isEn ? 'Home' : 'Accueil',
                  isActive: _currentIndex == 0,
                  isDark: isDark,
                  onTap: () => setState(() => _currentIndex = 0),
                ),
                _NavItem(
                  icon: Icons.point_of_sale_outlined,
                  activeIcon: Icons.point_of_sale,
                  label: isEn ? 'Sales' : 'Vente',
                  isActive: _currentIndex == 1,
                  isDark: isDark,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
                _NavItem(
                  icon: Icons.smart_toy_outlined,
                  activeIcon: Icons.smart_toy,
                  label: 'DataBot',
                  isActive: _currentIndex == 2,
                  isDark: isDark,
                  onTap: () => setState(() => _currentIndex = 2),
                  isCenter: true,
                ),
                _NavItem(
                  icon: Icons.inventory_2_outlined,
                  activeIcon: Icons.inventory_2,
                  label: isEn ? 'Products' : 'Produits',
                  isActive: _currentIndex == 3,
                  isDark: isDark,
                  onTap: () => setState(() => _currentIndex = 3),
                  badgeCount: _alertCount,
                ),
                _NavItem(
                  icon: Icons.menu,
                  activeIcon: Icons.menu,
                  label: isEn ? 'Menu' : 'Menu',
                  isActive: false,
                  isDark: isDark,
                  onTap: () => _scaffoldKey.currentState?.openDrawer(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Drawer Section
class _DrawerSection extends StatelessWidget {
  final String title;
  final bool isDark;
  const _DrawerSection({required this.title, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(title,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
              letterSpacing: 1)),
    );
  }
}

// Drawer Item
class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;
  final bool isDark;
  final Color? color;
  final int badgeCount;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.isDark,
    this.isActive = false,
    this.color,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final itemColor = color ?? const Color(0xFF1E3A8A);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFF1E3A8A).withOpacity(0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon,
            color: isActive ? const Color(0xFF1E3A8A) : itemColor, size: 22),
        title: Text(label,
            style: TextStyle(
                fontSize: 14,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                color: isActive
                    ? const Color(0xFF1E3A8A)
                    : isDark
                        ? Colors.white
                        : const Color(0xFF1E293B))),
        trailing: badgeCount > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('$badgeCount',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              )
            : null,
        onTap: onTap,
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// Nav Item
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final bool isCenter;
  final bool isDark;
  final VoidCallback onTap;
  final int badgeCount;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
    required this.isDark,
    this.isCenter = false,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    if (isCenter) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF6C3DE0), Color(0xFF06B6D4)]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6C3DE0).withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            isActive ? activeIcon : icon,
            color: Colors.white,
            size: 26,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFF1E3A8A).withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            badgeCount > 0
                ? Badge(
                    label: Text('$badgeCount',
                        style: const TextStyle(fontSize: 10)),
                    backgroundColor: const Color(0xFFDC2626),
                    child: Icon(
                      isActive ? activeIcon : icon,
                      color: isActive
                          ? const Color(0xFF1E3A8A)
                          : isDark
                              ? Colors.white54
                              : const Color(0xFF94A3B8),
                      size: 24,
                    ),
                  )
                : Icon(
                    isActive ? activeIcon : icon,
                    color: isActive
                        ? const Color(0xFF1E3A8A)
                        : isDark
                            ? Colors.white54
                            : const Color(0xFF94A3B8),
                    size: 24,
                  ),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        isActive ? FontWeight.w600 : FontWeight.normal,
                    color: isActive
                        ? const Color(0xFF1E3A8A)
                        : isDark
                            ? Colors.white54
                            : const Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }
}