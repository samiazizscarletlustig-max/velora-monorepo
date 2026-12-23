import 'package:flutter/material.dart';
import 'sidebar.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;

  const MainScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // ✅ 4-Tier Responsive Breakpoints
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1200;
    final isLaptop = width >= 900 && width < 1200;

    // Show sidebar for Desktop and Laptop
    final showSidebar = isDesktop || isLaptop;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      // Drawer for Tablet and Mobile
      drawer: !showSidebar ? const Drawer(
        elevation: 0,
        child: Sidebar(),
      ) : null,
      
      // Clean Top Bar for Tablet and Mobile
      appBar: !showSidebar ? AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: theme.colorScheme.onSurface.withOpacity(0.7)),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
            ),
            const SizedBox(width: 10),
            Text(
              'Velora',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          // Live indicator for mobile
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.green.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ) : null,

      body: Row(
        children: [
          // Fixed Sidebar for Desktop/Laptop
          if (showSidebar) const Sidebar(),
          
          // Main Content Area
          Expanded(
            child: Container(
              // Subtle background for content area to differentiate from sidebar
              color: isDark 
                  ? const Color(0xFF0A0E1A) // Very dark blue/black
                  : const Color(0xFFFAFAFA), // Very light gray
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
