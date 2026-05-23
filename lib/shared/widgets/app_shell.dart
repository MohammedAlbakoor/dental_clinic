import 'package:fluent_ui/fluent_ui.dart';

import 'app_sidebar.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppSidebar(child: child);
  }
}
