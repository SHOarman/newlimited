import 'package:flutter/material.dart';
import 'package:limlit_new/shared/widgets/app_shell_view.dart';

class AppShell extends StatelessWidget {
  final int initialIndex;
  final String? adminSection;
  const AppShell({
    super.key,
    this.initialIndex = 0,
    this.adminSection,
  });

  @override
  Widget build(BuildContext context) {
    return AppShellView(
      initialIndex: initialIndex,
      adminSection: adminSection,
    );
  }
}