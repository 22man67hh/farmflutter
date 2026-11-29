import 'package:flutter/material.dart';
import 'package:flutter_project/auth/auth_service.dart';
import 'package:flutter_project/crop-page.dart';
import 'package:flutter_project/helper/token_storage.dart';
import 'package:flutter_project/home-page.dart';
import 'package:flutter_project/login_page.dart';

class MainLayout extends StatefulWidget {
  // final String title;
  
  // final Widget floatingActionButton;
  final List<Widget>? actions;
  const MainLayout({
    super.key,
    // required this.title,
    // required this.floatingActionButton,
    this.actions,
  });


  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;
    final AuthService _authService = AuthService();
  final List<Widget> _screens = [
    HomePage(),
    CropPage(),
  ];
  

  void _onItemTapped(int index) {
    if(index==2){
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
    return Scaffold(
      backgroundColor: Colors.white,

      body: IndexedStack(index: _selectedIndex, children: _screens),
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
        selectedItemColor: const Color.fromARGB(255, 110, 196, 11),
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
