import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sidebarx/sidebarx.dart';
import '../data/provider.dart';
import '../theme/app_theme.dart';
import 'pages/returns_list_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final SidebarXController _sidebarController =
      SidebarXController(selectedIndex: 0, extended: true);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideScreen = constraints.maxWidth >= 768;

        if (isWideScreen) {
          return Scaffold(
            body: Row(
              children: [
                SidebarX(
                  controller: _sidebarController,
                  theme: SidebarXTheme(
                    margin: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryNavy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    hoverColor: AppTheme.primaryBlue.withAlpha(50),
                    textStyle: const TextStyle(color: Colors.white70),
                    selectedTextStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    itemDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    selectedItemDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: AppTheme.primaryBlue,
                    ),
                    iconTheme: const IconThemeData(color: Colors.white70, size: 20),
                    selectedIconTheme:
                        const IconThemeData(color: Colors.white, size: 20),
                  ),
                  extendedTheme: const SidebarXTheme(
                    width: 240,
                  ),
                  headerBuilder: (context, extended) {
                    return SizedBox(
                      height: 100,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            const Icon(Icons.account_balance,
                                color: Colors.white, size: 28),
                            if (extended) ...[
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Etaxfiler PAYE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                  items: [
                    SidebarXItem(
                      icon: Icons.list_alt,
                      label: 'PAYE Returns',
                      onTap: () {
                        setState(() {});
                      },
                    ),
                    SidebarXItem(
                      icon: Icons.add_circle_outline,
                      label: 'File New Return',
                      onTap: () {
                        ref.read(returnFormNotifierProvider.notifier).reset();
                        context.push('/new');
                      },
                    ),
                    SidebarXItem(
                      icon: Icons.logout,
                      label: 'Logout',
                      onTap: () async {
                        await ref.read(authNotifierProvider.notifier).logout();
                        if (context.mounted) {
                          context.go('/login');
                        }
                      },
                    ),
                  ],
                ),
                const Expanded(
                  child: ReturnsListPage(),
                ),
              ],
            ),
          );
        }

        // Mobile / Small Screen Layout
        return const ReturnsListPage();
      },
    );
  }
}
