import 'package:flutter/material.dart';
import 'package:flutter_project/auth/auth_service.dart';
import 'package:flutter_project/crop-page.dart';
import 'package:flutter_project/helper/token_storage.dart';
import 'package:flutter_project/home-page.dart';
import 'package:flutter_project/login_page.dart';

class MainLayout extends StatefulWidget {
  final List<Widget>? actions;
  const MainLayout({super.key, this.actions});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;
  final AuthService _authService = AuthService();

  final List<Widget> _screens = const [
    HomePage(),
    CropPage(),
  ];

  static const Color _activeColor = Color.fromARGB(255, 110, 196, 11);

  void _onItemTapped(int index) {
    if (index == 2) {
      _confirmLogout();
      return;
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _logout();
    }
  }

  Future<void> _logout() async {
    await _authService.logout();
    await Tokenstorage.deleteUserName();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWideScreen = constraints.maxWidth >= 600;
        final bool isDesktop = constraints.maxWidth >= 1000;

        // Shared body with SafeArea + max width cap on large screens
        final Widget contentBody = SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: IndexedStack(
                index: _selectedIndex,
                children: _screens,
              ),
            ),
          ),
        );

        // Tablet / Desktop Layout: Side NavigationRail
        if (isWideScreen) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onItemTapped,
                  extended: isDesktop, // Shows text next to icons on wide screens
                  selectedIconTheme: const IconThemeData(color: _activeColor),
                  selectedLabelTextStyle: const TextStyle(
                    color: _activeColor,
                    fontWeight: FontWeight.bold,
                  ),
                  labelType: isDesktop
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: Text('Home'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.energy_savings_leaf_outlined),
                      selectedIcon: Icon(Icons.energy_savings_leaf),
                      label: Text('Crop'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.logout, color: Colors.redAccent),
                      label: Text('Logout'),
                    ),
                  ],
                ),
                const VerticalDivider(thickness: 1, width: 1),
                Expanded(child: contentBody),
              ],
            ),
          );
        }

        // Mobile Layout: BottomNavigationBar
        return Scaffold(
          backgroundColor: Colors.white,
          body: contentBody,
          bottomNavigationBar: BottomNavigationBar(
            items: const <BottomNavigationBarItem>[
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              BottomNavigationBarItem(
                icon: Icon(Icons.energy_savings_leaf),
                label: 'Crop',
                activeIcon: Icon(Icons.energy_savings_leaf_outlined),
              ),
              BottomNavigationBarItem(icon: Icon(Icons.logout), label: 'Logout'),
            ],
            currentIndex: _selectedIndex,
            selectedItemColor: _activeColor,
            onTap: _onItemTapped,
            type: BottomNavigationBarType.fixed,
          ),
        );
      },
    );
  }
}