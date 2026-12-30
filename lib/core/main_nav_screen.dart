import 'package:flutter/material.dart';

import '../features/outfits/outfits_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/wardrobe/wardrobe_screen.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;

  // Liste des écrans temporaires
  final List<Widget> _screens = [
    const WardrobeScreen(),
    const OutfitsScreen(),
    const Center(child: Text('Onglet : Shopping')),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MyDressing'), centerTitle: true),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.checkroom), label: 'Habits'),
          BottomNavigationBarItem(icon: Icon(Icons.style), label: 'Tenues'),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: 'Shopping',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
