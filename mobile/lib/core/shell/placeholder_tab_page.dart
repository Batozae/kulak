import 'package:flutter/material.dart';

import '../widgets/app_scaffold.dart';
import '../widgets/state_view.dart';

/// Halaman placeholder sementara untuk tab navigasi shell (Fase 5 Fondasi).
class PlaceholderTabPage extends StatelessWidget {
  const PlaceholderTabPage({
    super.key,
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: StateView.empty(
        message: 'Modul $title dalam tahap pengembangan.',
        icon: icon,
      ),
    );
  }
}
