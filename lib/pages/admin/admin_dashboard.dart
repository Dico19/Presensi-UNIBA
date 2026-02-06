import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';

class AdminDashboard extends StatelessWidget {
  final AppUser user;
  const AdminDashboard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Admin Dashboard - ${user.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService().signOut(),
          )
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _Tile(
              title: 'Kelola Data Dosen',
              subtitle: 'CRUD users role=dosen (lanjutan)'),
          _Tile(
              title: 'Kelola Data Mahasiswa',
              subtitle: 'CRUD users role=mahasiswa (lanjutan)'),
          _Tile(
              title: 'Kelola Kelas & Mata Kuliah',
              subtitle: 'CRUD classes & courses (lanjutan)'),
          _Tile(
              title: 'Kelola Jadwal',
              subtitle: 'CRUD schedules + cek bentrok (lanjutan)'),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String title;
  final String subtitle;
  const _Tile({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
