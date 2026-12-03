import 'package:flutter/material.dart';
import 'package:waste_app/presentation/page/customers_page/customers_page.dart';
import 'package:waste_app/presentation/page/home_page/home_page.dart';
import 'package:waste_app/presentation/page/profile_page/profile_page.dart';
import 'package:waste_app/presentation/page/saving_page/saving_page_screen.dart';
import 'package:waste_app/presentation/page/waste_detection/waste_detection.dart';
import 'package:waste_app/presentation/widgets/bottom_navbar.dart';
import 'package:waste_app/presentation/widgets/bottom_navbar_item.dart';

class MainPage extends StatefulWidget {
  const MainPage({
    super.key,
    required this.username,
    required this.email,
  });
  final String username;
  final String email;

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final PageController pageController = PageController();
  int selectedPage = 0;

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (index == selectedPage) return;
    setState(() => selectedPage = index);
    // Jump, not animate: animating across pages would build every page in
    // between.
    pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    BottomNavbarItem item(
            int index, String title, IconData icon, IconData selectedIcon) =>
        BottomNavbarItem(
          isSelected: selectedPage == index,
          title: title,
          icon: icon,
          selectedIcon: selectedIcon,
          onTap: () => _select(index),
        );

    return Scaffold(
      body: Stack(
        children: [
          PageView(
            physics: const NeverScrollableScrollPhysics(),
            controller: pageController,
            children: [
              HomePage(username: widget.username),
              const SavingPageScreen(),
              const CustomersPage(),
              ProfilePage(username: widget.username, email: widget.email),
            ],
          ),
          BottomNavbar(
            items: [
              item(0, 'Beranda', Icons.home_outlined, Icons.home_rounded),
              item(1, 'Tabung', Icons.savings_outlined, Icons.savings_rounded),
              item(2, 'Nasabah', Icons.people_outline_rounded,
                  Icons.people_rounded),
              item(3, 'Profil', Icons.person_outline_rounded,
                  Icons.person_rounded),
            ],
            onScan: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WasteDetection()),
            ),
          ),
        ],
      ),
    );
  }
}
