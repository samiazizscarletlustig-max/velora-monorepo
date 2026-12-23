import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../../../core/config/app_colors.dart';
import '../../../../core/widgets/premium_widgets.dart';

import '../providers/notes_providers.dart';
import '../../data/notes_repository.dart';

// ═══════════════════════════════════════════════════════════
// 📝 NOTES SCREEN — LINEAR-INSPIRED REDESIGN
// ═══════════════════════════════════════════════════════════
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  Timer? _autoSaveTimer;
  bool _isPreviewMode = false;
  bool _isSaving = false;
  bool _sidebarVisible = true;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _titleController.dispose();
    _contentController.dispose();
    _autoSaveTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedNote = ref.watch(selectedNoteProvider);
    final filteredNotes = ref.watch(filteredNotesProvider);
    final statsAsync = ref.watch(notesStatsProvider);
    final isMobile = MediaQuery.of(context).size.width < 768;

    ref.listen<Note?>(selectedNoteProvider, (previous, next) {
      if (next != null && next.id != previous?.id) {
        _titleController.text = next.title;
        _contentController.text = next.content;
        setState(() => _isPreviewMode = false);
      } else if (next == null) {
        _titleController.clear();
        _contentController.clear();
      }
    });

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: AnimatedGradientBackground(
        child: isMobile
            ? _MobileLayout(
                searchController: _searchController,
                searchFocusNode: _searchFocusNode,
                titleController: _titleController,
                contentController: _contentController,
                filteredNotes: filteredNotes,
                statsAsync: statsAsync,
                selectedNote: selectedNote,
                isPreviewMode: _isPreviewMode,
                isSaving: _isSaving,
                onNewNote: _createNewNote,
                onNoteSelected: (note) {
                  ref.read(selectedNoteProvider.notifier).state = note;
                },
                onTogglePreview: () => setState(() => _isPreviewMode = !_isPreviewMode),
                onContentChanged: (value) => _scheduleAutoSave(content: value),
                onTitleChanged: (value) => _scheduleAutoSave(title: value),
                onDelete: () => selectedNote != null ? _deleteNote(selectedNote) : null,
                onTogglePin: () => selectedNote != null ? _togglePin(selectedNote) : null,
              )
            : Row(children: [
                if (_sidebarVisible)
                  SizedBox(
                    width: 320,
                    child: _Sidebar(
                      searchController: _searchController,
                      searchFocusNode: _searchFocusNode,
                      filteredNotes: filteredNotes,
                      statsAsync: statsAsync,
                      onNoteSelected: (note) {
                        ref.read(selectedNoteProvider.notifier).state = note;
                      },
                      onNewNote: _createNewNote,
                    ),
                  ),
                Container(
                  width: 1,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkBorder
                      : AppColors.lightBorder,
                ),
                Expanded(
                  child: Column(children: [
                    _Toolbar(
                      onToggleSidebar: () => setState(() => _sidebarVisible = !_sidebarVisible),
                      sidebarVisible: _sidebarVisible,
                    ),
                    Expanded(
                      child: selectedNote != null
                          ? _EditorPanel(
                              note: selectedNote,
                              titleController: _titleController,
                              contentController: _contentController,
                              isPreviewMode: _isPreviewMode,
                              isSaving: _isSaving,
                              onTogglePreview: () => setState(() => _isPreviewMode = !_isPreviewMode),
                              onContentChanged: (value) => _scheduleAutoSave(content: value),
                              onTitleChanged: (value) => _scheduleAutoSave(title: value),
                              onDelete: () => _deleteNote(selectedNote),
                              onTogglePin: () => _togglePin(selectedNote),
                            )
                          : const _EmptyEditor(),
                    ),
                  ]),
                ),
              ]),
      ),
    );
  }

  void _scheduleAutoSave({String? title, String? content}) {
    setState(() => _isSaving = true);
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 500), () async {
      final selectedNote = ref.read(selectedNoteProvider);
      if (selectedNote != null) {
        await ref.read(
          quickSaveNoteProvider(
            QuickSaveParams(
              id: selectedNote.id,
              title: title,
              content: content,
            ),
          ).future,
        );
        if (mounted) setState(() => _isSaving = false);
      }
    });
  }

  Future<void> _createNewNote() async {
    final result = await ref.read(createNoteProvider.future);
    if (result != null) {
      ref.read(selectedNoteProvider.notifier).state = result;
    }
  }

  Future<void> _deleteNote(Note note) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          animate: false,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                'notes.delete_title'.tr(),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ]),
            const SizedBox(height: 16),
            Text(
              'notes.delete_confirm'.tr(),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                Text(note.icon, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    note.title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text('common.cancel'.tr(), style: const TextStyle(fontSize: 13)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: AppColors.dangerGradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text('common.delete'.tr(), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );

    if (confirmed == true) {
      await ref.read(deleteNoteProvider(note.id).future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
              const SizedBox(width: 8),
              Text('notes.deleted_success'.tr(), style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
            ]),
            backgroundColor: Theme.of(context).colorScheme.surface,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    }
  }

  Future<void> _togglePin(Note note) async {
    await ref.read(
      togglePinProvider(
        TogglePinParams(id: note.id, isPinned: !note.isPinned),
      ).future,
    );
    if (mounted) {
      final updatedNote = Note(
        id: note.id,
        title: note.title,
        content: note.content,
        summary: note.summary,
        icon: note.icon,
        isPinned: !note.isPinned,
        tags: note.tags,
        linkedCompetitorId: note.linkedCompetitorId,
        linkedInsightId: note.linkedInsightId,
        createdAt: note.createdAt,
        updatedAt: DateTime.now(),
      );
      ref.read(selectedNoteProvider.notifier).state = updatedNote;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            Icon(
              updatedNote.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: updatedNote.isPinned ? AppColors.warning : AppColors.info,
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(
              updatedNote.isPinned ? 'Note pinned' : 'Note unpinned',
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            ),
          ]),
          backgroundColor: Theme.of(context).colorScheme.surface,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

// ═══════════════════════════════════════════════════════════
// 📱 MOBILE LAYOUT
// ═══════════════════════════════════════════════════════════
class _MobileLayout extends ConsumerStatefulWidget {
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final TextEditingController titleController;
  final TextEditingController contentController;
  final List<Note> filteredNotes;
  final AsyncValue<Map<String, int>> statsAsync;
  final Note? selectedNote;
  final bool isPreviewMode;
  final bool isSaving;
  final VoidCallback onNewNote;
  final Function(Note) onNoteSelected;
  final VoidCallback onTogglePreview;
  final Function(String) onContentChanged;
  final Function(String) onTitleChanged;
  final VoidCallback? onDelete;
  final VoidCallback? onTogglePin;

  const _MobileLayout({
    required this.searchController,
    required this.searchFocusNode,
    required this.titleController,
    required this.contentController,
    required this.filteredNotes,
    required this.statsAsync,
    required this.selectedNote,
    required this.isPreviewMode,
    required this.isSaving,
    required this.onNewNote,
    required this.onNoteSelected,
    required this.onTogglePreview,
    required this.onContentChanged,
    required this.onTitleChanged,
    this.onDelete,
    this.onTogglePin,
  });

  @override
  ConsumerState<_MobileLayout> createState() => _MobileLayoutState();
}

class _MobileLayoutState extends ConsumerState<_MobileLayout> {
  bool _showSidebar = true;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      if (_showSidebar || widget.selectedNote == null)
        Expanded(
          child: _Sidebar(
            searchController: widget.searchController,
            searchFocusNode: widget.searchFocusNode,
            filteredNotes: widget.filteredNotes,
            statsAsync: widget.statsAsync,
            onNoteSelected: (note) {
              widget.onNoteSelected(note);
              setState(() => _showSidebar = false);
            },
            onNewNote: widget.onNewNote,
          ),
        )
      else
        Expanded(
          child: Column(children: [
            _MobileToolbar(
              onBack: () => setState(() => _showSidebar = true),
              isPreviewMode: widget.isPreviewMode,
              isSaving: widget.isSaving,
              onTogglePreview: widget.onTogglePreview,
              onDelete: widget.onDelete,
              onTogglePin: widget.onTogglePin,
            ),
            Expanded(
              child: _EditorPanel(
                note: widget.selectedNote!,
                titleController: widget.titleController,
                contentController: widget.contentController,
                isPreviewMode: widget.isPreviewMode,
                isSaving: widget.isSaving,
                onTogglePreview: widget.onTogglePreview,
                onContentChanged: widget.onContentChanged,
                onTitleChanged: widget.onTitleChanged,
                onDelete: () => widget.onDelete?.call(),
                onTogglePin: () => widget.onTogglePin?.call(),
                isMobile: true,
              ),
            ),
          ]),
        ),
    ]);
  }
}

class _MobileToolbar extends StatelessWidget {
  final VoidCallback onBack;
  final bool isPreviewMode;
  final bool isSaving;
  final VoidCallback onTogglePreview;
  final VoidCallback? onDelete;
  final VoidCallback? onTogglePin;

  const _MobileToolbar({
    required this.onBack,
    required this.isPreviewMode,
    required this.isSaving,
    required this.onTogglePreview,
    this.onDelete,
    this.onTogglePin,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
      ),
      child: Row(children: [
        IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
        ),
        const Spacer(),
        if (isSaving) const _AutoSaveIndicator(),
        const SizedBox(width: 8),
        IconButton(
          onPressed: onTogglePin,
          icon: const Icon(Icons.push_pin_outlined, size: 18),
        ),
        IconButton(
          onPressed: onTogglePreview,
          icon: Icon(isPreviewMode ? Icons.edit_rounded : Icons.visibility_rounded, size: 18),
        ),
        IconButton(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 18),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 🔧 TOOLBAR (Desktop)
// ═══════════════════════════════════════════════════════════
class _Toolbar extends StatelessWidget {
  final VoidCallback onToggleSidebar;
  final bool sidebarVisible;

  const _Toolbar({
    required this.onToggleSidebar,
    required this.sidebarVisible,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
      ),
      child: Row(children: [
        IconButton(
          onPressed: onToggleSidebar,
          icon: Icon(
            sidebarVisible ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            size: 18,
          ),
          tooltip: sidebarVisible ? 'Hide sidebar' : 'Show sidebar',
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.purple.withOpacity(0.25)),
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.edit_note_rounded, size: 12, color: AppColors.purple),
            SizedBox(width: 4),
            Text(
              'Strategic Notes',
              style: TextStyle(
                color: AppColors.purple,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 📚 SIDEBAR (Notes List)
// ═══════════════════════════════════════════════════════════
class _Sidebar extends ConsumerWidget {
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final List<Note> filteredNotes;
  final AsyncValue<Map<String, int>> statsAsync;
  final Function(Note) onNoteSelected;
  final VoidCallback onNewNote;

  const _Sidebar({
    required this.searchController,
    required this.searchFocusNode,
    required this.filteredNotes,
    required this.statsAsync,
    required this.onNoteSelected,
    required this.onNewNote,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedNote = ref.watch(selectedNoteProvider);
    final viewMode = ref.watch(notesViewModeProvider);
    final allTags = ref.watch(allUniqueTagsProvider);
    final selectedTag = ref.watch(notesSelectedTagProvider);

    return Container(
      color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.purple.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.sticky_note_2_rounded, color: AppColors.purple, size: 14),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'notes.title'.tr(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              SizedBox(
                height: 32,
                child: ElevatedButton.icon(
                  onPressed: onNewNote,
                  icon: const Icon(Icons.add_rounded, size: 14),
                  label: const Text('New', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _SearchBar(
              controller: searchController,
              focusNode: searchFocusNode,
              onChanged: (value) {
                ref.read(notesSearchQueryProvider.notifier).state = value;
              },
              onClear: () {
                searchController.clear();
                ref.read(notesSearchQueryProvider.notifier).state = '';
              },
              totalCount: filteredNotes.length,
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: _Tab(
                  label: 'notes.all'.tr(),
                  icon: Icons.notes_rounded,
                  isSelected: viewMode == 'all',
                  onTap: () => ref.read(notesViewModeProvider.notifier).state = 'all',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _Tab(
                  label: 'notes.pinned'.tr(),
                  icon: Icons.push_pin_rounded,
                  isSelected: viewMode == 'pinned',
                  onTap: () => ref.read(notesViewModeProvider.notifier).state = 'pinned',
                ),
              ),
            ]),
            if (allTags.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 32,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  _TagChip(
                    label: 'All',
                    isSelected: selectedTag == null,
                    onTap: () => ref.read(notesSelectedTagProvider.notifier).state = null,
                  ),
                  const SizedBox(width: 6),
                  ...allTags.map((tag) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _TagChip(
                          label: '#$tag',
                          isSelected: selectedTag == tag,
                          onTap: () => ref.read(notesSelectedTagProvider.notifier).state = tag,
                        ),
                      )),
                ]),
              ),
            ],
          ]),
        ),
        Expanded(
          child: filteredNotes.isEmpty
              ? const _EmptyNotesList()
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  itemCount: filteredNotes.length,
                  itemBuilder: (context, index) {
                    final note = filteredNotes[index];
                    final isSelected = selectedNote?.id == note.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _NoteCard(
                        note: note,
                        isSelected: isSelected,
                        onTap: () => onNoteSelected(note),
                      ),
                    );
                  },
                ),
        ),
        statsAsync.whenOrNull(
          data: (stats) => Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _MiniStat(icon: Icons.note_rounded, value: stats['total'] ?? 0, color: AppColors.purple),
              _MiniStat(icon: Icons.push_pin_rounded, value: stats['pinned'] ?? 0, color: AppColors.warning),
              _MiniStat(icon: Icons.tag_rounded, value: stats['uniqueTags'] ?? 0, color: AppColors.info),
              _MiniStat(icon: Icons.text_fields_rounded, value: stats['totalWords'] ?? 0, color: AppColors.success),
            ]),
          ),
        ) ?? const SizedBox.shrink(),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 🔍 SEARCH BAR
// ═══════════════════════════════════════════════════════════
class _SearchBar extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final int totalCount;

  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
    required this.totalCount,
  });

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasQuery = widget.controller.text.isNotEmpty;

    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 36,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: _focused
                ? AppColors.purple
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: _focused ? 1.5 : 1,
          ),
        ),
        child: Row(children: [
          const SizedBox(width: 10),
          Icon(
            Icons.search_rounded,
            color: _focused
                ? AppColors.purple
                : (isDark ? AppColors.darkSecondary : AppColors.lightSecondary),
            size: 14,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              onChanged: widget.onChanged,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintStyle: TextStyle(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  fontSize: 12,
                ),
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (hasQuery) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: AppColors.purple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${widget.totalCount}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.purple,
                ),
              ),
            ),
            GestureDetector(
              onTap: widget.onClear,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(Icons.close_rounded,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    size: 14),
              ),
            ),
          ] else
            const SizedBox(width: 10),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 🏷️ TAB
// ═══════════════════════════════════════════════════════════
class _Tab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _Tab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.purple.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected ? AppColors.purple.withOpacity(0.3) : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: 1,
            ),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppColors.purple : (isDark ? AppColors.darkSecondary : AppColors.lightSecondary),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.purple : (isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 🏷️ TAG CHIP
// ═══════════════════════════════════════════════════════════
class _TagChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TagChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.purple.withOpacity(0.15) : (isDark ? AppColors.darkSurface2 : AppColors.lightSurface2),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected ? AppColors.purple.withOpacity(0.3) : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isSelected ? AppColors.purple : (isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 📝 NOTE CARD
// ═══════════════════════════════════════════════════════════
class _NoteCard extends StatefulWidget {
  final Note note;
  final bool isSelected;
  final VoidCallback onTap;

  const _NoteCard({
    required this.note,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<_NoteCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: widget.isSelected
                  ? AppColors.purple.withOpacity(0.1)
                  : (_hovering ? (isDark ? AppColors.darkSurface2 : AppColors.lightSurface2) : Colors.transparent),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: widget.isSelected
                    ? AppColors.purple.withOpacity(0.3)
                    : (_hovering ? (isDark ? AppColors.darkBorder : AppColors.lightBorder) : Colors.transparent),
                width: 1,
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: widget.isSelected
                        ? AppColors.purple.withOpacity(0.12)
                        : (isDark ? AppColors.darkSurface2 : AppColors.lightSurface2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Center(
                    child: Text(widget.note.icon, style: const TextStyle(fontSize: 14)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      widget.note.title,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.note.updatedAgoFormatted,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                      ),
                    ),
                  ]),
                ),
                if (widget.note.isPinned)
                  const Icon(Icons.push_pin_rounded, size: 12, color: AppColors.warning),
              ]),
              const SizedBox(height: 6),
              Text(
                widget.note.autoSummary,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (widget.note.tags.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: widget.note.tags.take(3).map((tag) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.purple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '#$tag',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: AppColors.purple,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 📊 MINI STAT
// ═══════════════════════════════════════════════════════════
class _MiniStat extends StatelessWidget {
  final IconData icon;
  final int value;
  final Color color;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: color),
      const SizedBox(width: 4),
      TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: value),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Text(
          v.toString(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          ),
        ),
      ),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════
// ✏️ EDITOR PANEL
// ═══════════════════════════════════════════════════════════
class _EditorPanel extends StatelessWidget {
  final Note note;
  final TextEditingController titleController;
  final TextEditingController contentController;
  final bool isPreviewMode;
  final bool isSaving;
  final VoidCallback onTogglePreview;
  final Function(String) onContentChanged;
  final Function(String) onTitleChanged;
  final VoidCallback onDelete;
  final VoidCallback onTogglePin;
  final bool isMobile;

  const _EditorPanel({
    required this.note,
    required this.titleController,
    required this.contentController,
    required this.isPreviewMode,
    required this.isSaving,
    required this.onTogglePreview,
    required this.onContentChanged,
    required this.onTitleChanged,
    required this.onDelete,
    required this.onTogglePin,
    this.isMobile = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      color: isDark ? AppColors.darkSurface0 : AppColors.lightSurface0,
      child: Column(children: [
        if (!isMobile)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
            ),
            child: Row(children: [
              _ActionButton(
                icon: note.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                label: note.isPinned ? 'Pinned' : 'Pin',
                color: note.isPinned ? AppColors.warning : null,
                onTap: onTogglePin,
              ),
              const SizedBox(width: 6),
              _ActionButton(
                icon: isPreviewMode ? Icons.edit_rounded : Icons.visibility_rounded,
                label: isPreviewMode ? 'Edit' : 'Preview',
                color: isPreviewMode ? AppColors.info : null,
                onTap: onTogglePreview,
              ),
              const Spacer(),
              if (isSaving) const _AutoSaveIndicator(),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.success.withOpacity(0.25)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.text_fields_rounded, size: 10, color: AppColors.success),
                  const SizedBox(width: 4),
                  Text(
                    '${note.wordCount} words',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                    ),
                  ),
                ]),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 16),
                tooltip: 'common.delete'.tr(),
              ),
            ]),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: titleController,
                onChanged: onTitleChanged,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                decoration: InputDecoration(
                  hintText: 'Untitled Note',
                  border: InputBorder.none,
                  hintStyle: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: (isDark ? AppColors.darkSecondary : AppColors.lightSecondary).withOpacity(0.4),
                      ),
                ),
                maxLines: null,
              ),
              const SizedBox(height: 10),
              Row(children: [
                Icon(Icons.access_time_rounded,
                    size: 12,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary),
                const SizedBox(width: 4),
                Text(
                  note.updatedAgoFormatted,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (note.tags.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Wrap(
                    spacing: 4,
                    children: note.tags.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.purple.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.purple.withOpacity(0.25)),
                        ),
                        child: Text(
                          '#$tag',
                          style: const TextStyle(
                            color: AppColors.purple,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ]),
              const SizedBox(height: 20),
              Container(
                height: 1,
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
              const SizedBox(height: 20),
              if (isPreviewMode)
                MarkdownBody(
                  data: contentController.text,
                  styleSheet: MarkdownStyleSheet(
                    p: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    ),
                    h1: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    h2: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    h3: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    code: TextStyle(
                      backgroundColor: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: AppColors.purple,
                    ),
                    codeblockDecoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                    blockquoteDecoration: BoxDecoration(
                      color: AppColors.purple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.purple.withOpacity(0.3)),
                    ),
                    blockquoteAlign: WrapAlignment.start,
                    listBullet: const TextStyle(color: AppColors.purple),
                  ),
                )
              else
                TextField(
                  controller: contentController,
                  onChanged: onContentChanged,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Start writing your strategic note...',
                    border: InputBorder.none,
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: (isDark ? AppColors.darkSecondary : AppColors.lightSecondary).withOpacity(0.5),
                    ),
                  ),
                  maxLines: null,
                  minLines: 20,
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 💾 AUTO-SAVE INDICATOR
// ═══════════════════════════════════════════════════════════
class _AutoSaveIndicator extends StatelessWidget {
  const _AutoSaveIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.warning.withOpacity(0.25)),
      ),
      child: const Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: 10,
          height: 10,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.warning),
          ),
        ),
        SizedBox(width: 4),
        Text(
          'Saving...',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.warning,
          ),
        ),
      ]),
    ).animate().fadeIn();
  }
}

// ═══════════════════════════════════════════════════════════
// 🔧 ACTION BUTTON
// ═══════════════════════════════════════════════════════════
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonColor = color ?? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color?.withOpacity(0.1) ?? Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 14, color: buttonColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: buttonColor,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 🕳️ EMPTY STATES
// ═══════════════════════════════════════════════════════════
class _EmptyEditor extends StatelessWidget {
  const _EmptyEditor();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.edit_note_rounded, color: AppColors.purple, size: 24),
        ),
        const SizedBox(height: 16),
        Text(
          'notes.no_note_selected'.tr(),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'notes.select_or_create'.tr(),
          style: TextStyle(
            fontSize: 12,
            color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
          ),
        ),
      ]),
    );
  }
}

class _EmptyNotesList extends StatelessWidget {
  const _EmptyNotesList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.note_add_rounded,
            size: 24,
            color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'notes.no_notes'.tr(),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'notes.create_first'.tr(),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                fontSize: 11,
              ),
        ),
      ]),
    );
  }
}