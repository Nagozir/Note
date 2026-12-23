import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const AppleNotesApp());
}

class NoteItem {
  String id;
  String folderId;
  String title;
  String content;
  bool pinned;
  bool locked;
  bool deleted;
  DateTime updatedAt;

  NoteItem({
    required this.id,
    required this.folderId,
    required this.title,
    required this.content,
    this.pinned = false,
    this.locked = false,
    this.deleted = false,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();
}

class FolderItem {
  final String id;
  final String name;
  final bool isSystem;
  final IconData icon;

  FolderItem({
    required this.id,
    required this.name,
    this.isSystem = false,
    this.icon = Icons.folder_outlined,
  });
}

class AppleNotesApp extends StatefulWidget {
  const AppleNotesApp({super.key});

  @override
  State<AppleNotesApp> createState() => _AppleNotesAppState();
}

class _AppleNotesAppState extends State<AppleNotesApp> {
  bool isDarkMode = true;
  final GlobalKey<ScaffoldMessengerState> _messengerKey = GlobalKey<ScaffoldMessengerState>();
  Timer? _greetingTimer;

  @override
  void initState() {
    super.initState();
    _greetingTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: const Text(
            'خوبی داداش؟ :D',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          margin: const EdgeInsets.only(bottom: 24, left: 48, right: 48),
          duration: const Duration(seconds: 4),
        ),
      );
    });
  }

  @override
  void dispose() {
    _greetingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: _messengerKey,
      title: 'Notes',
      debugShowCheckedModeBanner: false,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        fontFamily: 'SF Pro Text',
        fontFamilyFallback: const ['SF Pro Display', '.SF UI Text', 'Roboto'],
        scaffoldBackgroundColor: const Color(0xFFF2F2F7),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD9A008),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'SF Pro Text',
        fontFamilyFallback: const ['SF Pro Display', '.SF UI Text', 'Roboto'],
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE4AF0A),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: NotesHome(
        isDarkMode: isDarkMode,
        onToggleTheme: () => setState(() => isDarkMode = !isDarkMode),
      ),
    );
  }
}

class NotesHome extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const NotesHome({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<NotesHome> createState() => _NotesHomeState();
}

class _NotesHomeState extends State<NotesHome> {
  final Color accent = const Color(0xFFE4AF0A);
  final List<FolderItem> folders = [
    FolderItem(id: 'all', name: 'All Notes', isSystem: true),
    FolderItem(id: 'notes', name: 'Notes', isSystem: true),
    FolderItem(id: 'quick', name: 'Quick Notes', isSystem: true, icon: Icons.note_outlined),
    FolderItem(id: 'personal', name: 'Personal'),
    FolderItem(id: 'work', name: 'Work'),
    FolderItem(id: 'deleted', name: 'Recently Deleted', isSystem: true, icon: Icons.delete_outline),
  ];

  late List<NoteItem> notes;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    notes = [];
  }

  int getFolderCount(String folderId) {
    if (folderId == 'all') return notes.where((n) => !n.deleted).length;
    if (folderId == 'deleted') return notes.where((n) => n.deleted).length;
    return notes.where((n) => !n.deleted && n.folderId == folderId).length;
  }

  void createNewNote(String folderId) {
    final target = (folderId == 'all' || folderId == 'deleted') ? 'notes' : folderId;
    final newNote = NoteItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      folderId: target,
      title: '',
      content: '',
    );
    setState(() => notes.insert(0, newNote));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorPage(
          note: newNote,
          onSave: () => setState(() {}),
          onDelete: () {
            setState(() {
              newNote.deleted = true;
              newNote.pinned = false;
            });
          },
        ),
      ),
    );
  }

  void addNewFolderDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: widget.isDarkMode ? const Color(0xFF1C1C1E) : Colors.white,
        title: const Text('New Folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Folder Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: accent))),
          TextButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                setState(() => folders.insert(folders.length - 1, FolderItem(id: DateTime.now().toString(), name: name)));
              }
              Navigator.pop(context);
            },
            child: Text('Save', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = widget.isDarkMode ? const Color(0xFF111113) : Colors.white;
    final textColor = widget.isDarkMode ? Colors.white : Colors.black;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(widget.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: accent),
          onPressed: widget.onToggleTheme,
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.create_new_folder_outlined, color: accent),
            onPressed: addNewFolderDialog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Text('Folders', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => searchQuery = v.toLowerCase()),
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              hintText: 'Search',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: widget.isDarkMode ? const Color(0xFF1C1C1E) : const Color(0xFFE5E5EA),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
          const SizedBox(height: 20),
          Text('iCloud', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: List.generate(folders.length, (i) {
                final f = folders[i];
                final isLast = i == folders.length - 1;
                return Column(
                  children: [
                    ListTile(
                      leading: Icon(f.icon, color: accent),
                      title: Text(f.name, style: TextStyle(fontSize: 17, color: textColor)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${getFolderCount(f.id)}', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right, color: Colors.grey.shade600, size: 20),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NotesListPage(
                              folder: f,
                              notes: notes,
                              isDarkMode: widget.isDarkMode,
                              onUpdate: () => setState(() {}),
                              onCreateNote: () => createNewNote(f.id),
                            ),
                          ),
                        );
                      },
                    ),
                    if (!isLast) Divider(height: 0.5, indent: 56, color: Colors.grey.withOpacity(0.25)),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.transparent,
        elevation: 0,
        onPressed: () => createNewNote('notes'),
        child: Icon(Icons.edit_note_rounded, color: accent, size: 32),
      ),
    );
  }
}

class NotesListPage extends StatefulWidget {
  final FolderItem folder;
  final List<NoteItem> notes;
  final bool isDarkMode;
  final VoidCallback onUpdate;
  final VoidCallback onCreateNote;

  const NotesListPage({
    super.key,
    required this.folder,
    required this.notes,
    required this.isDarkMode,
    required this.onUpdate,
    required this.onCreateNote,
  });

  @override
  State<NotesListPage> createState() => _NotesListPageState();
}

class _NotesListPageState extends State<NotesListPage> {
  final Color accent = const Color(0xFFE4AF0A);
  String query = '';

  List<NoteItem> get filteredNotes {
    return widget.notes.where((n) {
      if (widget.folder.id == 'deleted') return n.deleted;
      if (n.deleted) return false;
      if (widget.folder.id != 'all' && n.folderId != widget.folder.id) return false;
      if (query.isNotEmpty) {
        return n.title.toLowerCase().contains(query) || n.content.toLowerCase().contains(query);
      }
      return true;
    }).toList();
  }

  void openNoteWithLockCheck(NoteItem note) {
    if (!note.locked) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NoteEditorPage(
            note: note,
            onSave: () {
              widget.onUpdate();
              setState(() {});
            },
            onDelete: () {
              setState(() {
                note.deleted = true;
                note.pinned = false;
              });
              widget.onUpdate();
            },
          ),
        ),
      );
      return;
    }

    final pinController = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Locked Note'),
        content: TextField(
          controller: pinController,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Enter PIN (1234)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (pinController.text == '1234') {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NoteEditorPage(
                      note: note,
                      onSave: () {
                        widget.onUpdate();
                        setState(() {});
                      },
                      onDelete: () {
                        setState(() => note.deleted = true);
                        widget.onUpdate();
                      },
                    ),
                  ),
                );
              }
            },
            child: Text('Unlock', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = filteredNotes;
    final textColor = widget.isDarkMode ? Colors.white : Colors.black;
    final cardColor = widget.isDarkMode ? const Color(0xFF111113) : Colors.white;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: accent),
        title: Text(widget.folder.name, style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          TextField(
            onChanged: (v) => setState(() => query = v.toLowerCase()),
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              hintText: 'Search',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: widget.isDarkMode ? const Color(0xFF1C1C1E) : const Color(0xFFE5E5EA),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          if (list.isEmpty)
            const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: Text('No Notes', style: TextStyle(color: Colors.grey))))
          else
            Container(
              decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: List.generate(list.length, (i) {
                  final n = list[i];
                  return Column(
                    children: [
                      ListTile(
                        title: Row(
                          children: [
                            if (n.pinned) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(Icons.push_pin, size: 15, color: accent)),
                            if (n.locked) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.lock, size: 15, color: Colors.grey)),
                            Expanded(
                              child: Text(
                                n.title.isEmpty ? 'New Note' : n.title,
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: textColor),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          n.locked ? 'Locked' : (n.content.isEmpty ? 'No additional text' : n.content.replaceAll('\n', ' ')),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                        ),
                        onTap: () => openNoteWithLockCheck(n),
                      ),
                      if (i < list.length - 1) Divider(height: 0.5, indent: 16, color: Colors.grey.withOpacity(0.25)),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 40),
              Text('${list.length} Notes', style: TextStyle(color: textColor, fontSize: 13)),
              IconButton(
                icon: Icon(Icons.edit_note_rounded, color: accent, size: 28),
                onPressed: widget.onCreateNote,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NoteEditorPage extends StatefulWidget {
  final NoteItem note;
  final VoidCallback onSave;
  final VoidCallback onDelete;

  const NoteEditorPage({
    super.key,
    required this.note,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final Color accent = const Color(0xFFE4AF0A);
  late TextEditingController titleCtrl;
  late TextEditingController bodyCtrl;

  // Auto-detect text direction: Persian/Arabic starts from Right, English from Left
  TextDirection getDirection(String text) {
    final trimmed = text.trimLeft();
    if (trimmed.isEmpty) return TextDirection.ltr;
    final firstChar = trimmed.runes.first;
    final isRtl = (firstChar >= 0x0600 && firstChar <= 0x06FF) ||
        (firstChar >= 0x0750 && firstChar <= 0x077F) ||
        (firstChar >= 0x08A0 && firstChar <= 0x08FF) ||
        (firstChar >= 0xFB50 && firstChar <= 0xFDFF) ||
        (firstChar >= 0xFE70 && firstChar <= 0xFEFF);
    return isRtl ? TextDirection.rtl : TextDirection.ltr;
  }

  @override
  void initState() {
    super.initState();
    titleCtrl = TextEditingController(text: widget.note.title);
    bodyCtrl = TextEditingController(text: widget.note.content);
  }

  void persist() {
    widget.note.title = titleCtrl.text.trim();
    widget.note.content = bodyCtrl.text;
    widget.note.updatedAt = DateTime.now();
    widget.onSave();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: accent),
        actions: [
          IconButton(
            icon: Icon(widget.note.pinned ? Icons.push_pin : Icons.push_pin_outlined, color: accent),
            onPressed: () {
              setState(() => widget.note.pinned = !widget.note.pinned);
              persist();
            },
          ),
          IconButton(
            icon: Icon(widget.note.locked ? Icons.lock : Icons.lock_open, color: accent),
            onPressed: () {
              setState(() => widget.note.locked = !widget.note.locked);
              persist();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () {
              widget.onDelete();
              Navigator.pop(context);
            },
          ),
          TextButton(
            onPressed: () {
              persist();
              Navigator.pop(context);
            },
            child: Text('Done', style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: titleCtrl,
              textDirection: getDirection(titleCtrl.text),
              textAlign: TextAlign.start,
              onChanged: (_) {
                setState(() {});
                persist();
              },
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textColor),
              decoration: const InputDecoration(hintText: 'Title', border: InputBorder.none),
            ),
            Expanded(
              child: TextField(
                controller: bodyCtrl,
                textDirection: getDirection(bodyCtrl.text),
                textAlign: TextAlign.start,
                textAlignVertical: TextAlignVertical.top,
                onChanged: (_) {
                  setState(() {});
                  persist();
                },
                maxLines: null,
                expands: true,
                style: TextStyle(fontSize: 17, height: 1.5, color: textColor),
                decoration: const InputDecoration(hintText: 'Start typing...', border: InputBorder.none),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
