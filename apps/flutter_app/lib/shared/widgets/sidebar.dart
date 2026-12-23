import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final String currentPath = GoRouterState.of(context).uri.path;
    
    // ✅ Real User Data (No Mock)
    final user = Supabase.instance.client.auth.currentUser;
    final userName = user?.userMetadata?['full_name'] as String? ?? 
                     user?.email?.split('@')[0] ?? 
                     'Strategist';
    final userEmail = user?.email ?? '';
    final avatarUrl = user?.userMetadata?['avatar_url'] as String?;

    // Linear-like subtle colors
    final borderColor = isDark 
        ? Colors.white.withOpacity(0.06) 
        : Colors.black.withOpacity(0.06);
    final activeBgColor = isDark 
        ? Colors.white.withOpacity(0.08) 
        : Colors.black.withOpacity(0.04);
    final hoverBgColor = isDark 
        ? Colors.white.withOpacity(0.04) 
        : Colors.black.withOpacity(0.02);

    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          right: BorderSide(color: borderColor, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Logo & Workspace Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 12),
                Text(
                  'Velora',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const Spacer(),
                Icon(Icons.unfold_more, color: theme.colorScheme.onSurface.withOpacity(0.4), size: 16),
              ],
            ),
          ),
          
          Divider(color: borderColor, height: 1),

          // 2. Navigation Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              children: [
                _SidebarItem(
                  icon: Icons.dashboard_outlined,
                  label: 'nav.dashboard'.tr(),
                  path: '/dashboard',
                  isSelected: currentPath == '/dashboard',
                  activeBg: activeBgColor,
                  hoverBg: hoverBgColor,
                  borderColor: borderColor,
                ),
                _SidebarItem(
                  icon: Icons.bar_chart_outlined,
                  label: 'nav.analytics'.tr(),
                  path: '/analytics',
                  isSelected: currentPath == '/analytics',
                  activeBg: activeBgColor,
                  hoverBg: hoverBgColor,
                  borderColor: borderColor,
                ),
                _SidebarItem(
                  icon: Icons.storefront_outlined,
                  label: 'nav.competitors'.tr(),
                  path: '/competitors',
                  isSelected: currentPath == '/competitors',
                  activeBg: activeBgColor,
                  hoverBg: hoverBgColor,
                  borderColor: borderColor,
                ),
                _SidebarItem(
                  icon: Icons.lightbulb_outline,
                  label: 'nav.insights'.tr(),
                  path: '/insights',
                  isSelected: currentPath == '/insights',
                  activeBg: activeBgColor,
                  hoverBg: hoverBgColor,
                  borderColor: borderColor,
                ),
                _SidebarItem(
                  icon: Icons.note_alt_outlined,
                  label: 'nav.notes'.tr(),
                  path: '/notes',
                  isSelected: currentPath == '/notes',
                  activeBg: activeBgColor,
                  hoverBg: hoverBgColor,
                  borderColor: borderColor,
                ),
                
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 8),
                  child: Text(
                    'FAVORITES',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.4),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                // Example favorite (can be dynamic later)
                _SidebarItem(
                  icon: Icons.article_outlined,
                  label: 'Q3 Market Expansion',
                  path: '/notes', // Placeholder
                  isSelected: false,
                  activeBg: activeBgColor,
                  hoverBg: hoverBgColor,
                  borderColor: borderColor,
                  isNested: true,
                ),
              ],
            ),
          ),

          Divider(color: borderColor, height: 1),

          // 3. User Profile Section (Bottom)
          Padding(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              onTap: () => context.go('/settings'),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: hoverBgColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    // Avatar
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
                        ),
                      ),
                      child: ClipOval(
                        child: avatarUrl != null
                            ? Image.network(avatarUrl, fit: BoxFit.cover)
                            : Center(
                                child: Text(
                                  userName.isNotEmpty ? userName[0].toUpperCase() : 'V',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            userEmail,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.settings_outlined, size: 16, color: theme.colorScheme.onSurface.withOpacity(0.4)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final String path;
  final bool isSelected;
  final bool isNested;
  final Color activeBg;
  final Color hoverBg;
  final Color borderColor;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.path,
    required this.isSelected,
    required this.activeBg,
    required this.hoverBg,
    required this.borderColor,
    this.isNested = false,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = widget.isSelected 
        ? theme.colorScheme.onSurface 
        : theme.colorScheme.onSurface.withOpacity(0.6);
    
    final bgColor = widget.isSelected 
        ? widget.activeBg 
        : (_isHovering ? widget.hoverBg : Colors.transparent);

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: InkWell(
        onTap: () {
          if (!widget.isSelected) {
            context.go(widget.path);
          }
          // Close drawer if open (for mobile/tablet)
          if (Scaffold.of(context).hasDrawer && Scaffold.of(context).isDrawerOpen) {
            Navigator.of(context).pop();
          }
        },
        onHover: (hovering) => setState(() => _isHovering = hovering),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12, 
            vertical: 10,
          ),
          margin: EdgeInsets.only(left: widget.isNested ? 12 : 0),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(6),
            border: widget.isSelected 
                ? Border.all(color: widget.borderColor) 
                : null,
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 18, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 13.5,
                  ),
                ),
              ),
              // Keyboard shortcut hint (Linear style)
              if (widget.path == '/dashboard')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: widget.borderColor),
                  ),
                  child: Text(
                    '⌘D',
                    style: TextStyle(fontSize: 9, color: color.withOpacity(0.6), fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}