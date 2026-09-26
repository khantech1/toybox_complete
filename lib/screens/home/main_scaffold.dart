import 'dart:async';
import 'package:flutter/material.dart';
import '../../api/notifications_api.dart';
import '../../widgets/app_bottom_nav.dart';
import '../home/toy_catalog_screen.dart';
import '../toys/add_toy_screen.dart';
import '../requests/requests_screen.dart';
import '../profile/profile_screen.dart';

class MainScaffold extends StatefulWidget {
  final int initialIndex;
  const MainScaffold({super.key, this.initialIndex = 0});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> with WidgetsBindingObserver {
  late int _index;
  Timer? _poll;

  static const _screens = [
    ToyCatalogScreen(),
    AddToyScreen(),
    RequestsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    _startPolling();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPolling();
    } else if (state == AppLifecycleState.paused) {
      _poll?.cancel();
    }
  }

  void _startPolling() {
    NotificationsApi.refreshUnread();
    _poll?.cancel();
    _poll = Timer.periodic(
      const Duration(seconds: 60),
      (_) => NotificationsApi.refreshUnread(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (i) {
          setState(() => _index = i);
          NotificationsApi.refreshUnread();
        },
      ),
    );
  }
}
