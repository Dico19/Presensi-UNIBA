import 'package:flutter/material.dart';
import '../models/app_user.dart';
import 'app_drawer.dart';

class AppShell extends StatelessWidget {
  final AppUser user;
  final String title;
  final Widget body;
  final List<DrawerItem> drawerItems;
  final List<Widget>? actions;

  const AppShell({
    super.key,
    required this.user,
    required this.title,
    required this.body,
    required this.drawerItems,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(user: user, items: drawerItems),
      appBar: AppBar(
        title: Text(title),
        actions: actions,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: body,
        ),
      ),
    );
  }
}
