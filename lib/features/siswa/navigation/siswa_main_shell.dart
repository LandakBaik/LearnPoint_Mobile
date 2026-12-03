import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/core/widgets/bottom_nav_bar.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/screens/siswa_dashboard_screen.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/providers/notification_provider.dart';
import 'package:learnpoint_mobile/features/siswa/mapel/screens/mapel_screen.dart';
import 'package:learnpoint_mobile/features/siswa/profile/providers/profile_provider.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_screen.dart';
import 'package:learnpoint_mobile/features/siswa/statistik/screens/statistics_screen.dart';

class BottomNavSiswa extends StatefulWidget {
  final int initialIndex;
  const BottomNavSiswa({super.key, this.initialIndex = 0});

  @override
  State<BottomNavSiswa> createState() => _BottomNavSiswaState();
}

class _BottomNavSiswaState extends State<BottomNavSiswa>
    with WidgetsBindingObserver {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 3);
    Future.microtask(() {
      if (!mounted) return;
      context.read<ProfileProvider>().ensureLoaded(forceRefresh: true);
      context.read<NotificationProvider>().refreshUnreadCount();
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<NotificationProvider>().refreshUnreadCount();
    }
  }

  late final List<Widget> _pages = [
    SiswaDashboardScreen(
      onNavigateToMapel: () {
        if (mounted) {
          setState(() => _currentIndex = 1);
        }
      },
    ),
    const MapelScreen(),
    // const UjianScreen(),
    const Quiz(),
    const StatisticsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          for (int i = 0; i < _pages.length; i++)
            TickerMode(
              enabled: _currentIndex == i,
              child: _pages[i],
            ),
        ],
      ),
      bottomNavigationBar: BottomNav(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_rounded),
            label: 'Mapel',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.quiz), label: 'Quiz'),
          BottomNavigationBarItem(
            icon: Icon(Icons.insights_rounded),
            label: 'Statistik',
          ),
        ],
      ),
    );
  }
}
