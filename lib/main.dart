// One Gallery - a liquid-glass photo & video manager.
// Single-file Flutter app.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

// ──────────────────────────────────────────────────────────────
//  ENTRY
// ──────────────────────────────────────────────────────────────

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const OneGalleryApp());
}

// ──────────────────────────────────────────────────────────────
//  THEME CONTROLLER
// ──────────────────────────────────────────────────────────────

class ThemeController extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.dark;
  Color _accent = const Color(0xFF7A5CFF);
  bool _reducedMotion = false;
  double _glassOpacity = 0.55;
  bool _highGloss = true;

  ThemeMode get mode => _mode;
  Color get accent => _accent;
  bool get reducedMotion => _reducedMotion;
  double get glassOpacity => _glassOpacity;
  bool get highGloss => _highGloss;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _mode = ThemeMode.values[p.getInt('themeMode') ?? 2];
    _accent = Color(p.getInt('accent') ?? 0xFF7A5CFF);
    _reducedMotion = p.getBool('reducedMotion') ?? false;
    _glassOpacity = p.getDouble('glassOpacity') ?? 0.55;
    _highGloss = p.getBool('highGloss') ?? true;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode m) async {
    _mode = m;
    notifyListeners();
    (await SharedPreferences.getInstance()).setInt('themeMode', m.index);
  }

  Future<void> setAccent(Color c) async {
    _accent = c;
    notifyListeners();
    (await SharedPreferences.getInstance()).setInt('accent', c.value);
  }

  Future<void> setReducedMotion(bool v) async {
    _reducedMotion = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('reducedMotion', v);
  }

  Future<void> setGlassOpacity(double v) async {
    _glassOpacity = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setDouble('glassOpacity', v);
  }

  Future<void> setHighGloss(bool v) async {
    _highGloss = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('highGloss', v);
  }
}

final themeController = ThemeController();

// ──────────────────────────────────────────────────────────────
//  APP ROOT
// ──────────────────────────────────────────────────────────────

class OneGalleryApp extends StatefulWidget {
  const OneGalleryApp({super.key});
  @override
  State<OneGalleryApp> createState() => _OneGalleryAppState();
}

class _OneGalleryAppState extends State<OneGalleryApp> {
  @override
  void initState() {
    super.initState();
    themeController.load();
    themeController.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    themeController.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = themeController.accent;
    const bgLight = Color(0xFFF2F1F6);
    const bgDark = Color(0xFF07070B);

    ThemeData base(Brightness b) {
      final isDark = b == Brightness.dark;
      return ThemeData(
        useMaterial3: true,
        brightness: b,
        scaffoldBackgroundColor: isDark ? bgDark : bgLight,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: b,
          surface: isDark ? const Color(0xFF111118) : Colors.white,
        ),
        textTheme: _buildTextTheme(b),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
      );
    }

    return MaterialApp(
      title: 'One Gallery',
      debugShowCheckedModeBanner: false,
      themeMode: themeController.mode,
      theme: base(Brightness.light),
      darkTheme: base(Brightness.dark),
      home: const _Boot(),
    );
  }
}

TextTheme _buildTextTheme(Brightness b) {
  final c = b == Brightness.dark ? Colors.white : const Color(0xFF0B0B10);
  TextStyle s(double size, FontWeight w, {double? ls, double? h}) => TextStyle(
        color: c,
        fontSize: size,
        fontWeight: w,
        letterSpacing: ls ?? -0.2,
        height: h ?? 1.15,
      );
  return TextTheme(
    displayLarge: s(44, FontWeight.w700, ls: -1.2),
    headlineLarge: s(32, FontWeight.w700, ls: -0.8),
    headlineMedium: s(24, FontWeight.w700, ls: -0.4),
    titleLarge: s(18, FontWeight.w600),
    titleMedium: s(15, FontWeight.w600),
    bodyLarge: s(15, FontWeight.w500, h: 1.3),
    bodyMedium: s(13, FontWeight.w500, h: 1.3),
    labelLarge: s(13, FontWeight.w600),
    labelSmall: s(11, FontWeight.w500),
  );
}

// ──────────────────────────────────────────────────────────────
//  BOOT - permissions & initial load
// ──────────────────────────────────────────────────────────────

class _Boot extends StatefulWidget {
  const _Boot();
  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  String _status = 'Starting One Gallery…';
  bool _ready = false;
  bool _denied = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() => _status = 'Requesting access…');
    final ps = await PhotoManager.requestPermissionExtend();
    if (!ps.hasAccess) {
      if (!mounted) return;
      setState(() {
        _denied = true;
        _status = 'Access required to show your gallery.';
      });
      return;
    }
    if (!mounted) return;
    setState(() => _status = 'Indexing library…');
    await MediaStore.instance.refresh();
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const HomeShell();
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AnimatedAurora(),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _AppMark(size: 84),
                const SizedBox(height: 24),
                Text(_status, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                if (_denied)
                  LiquidButton(
                    label: 'Open settings',
                    onTap: () => PhotoManager.openSetting(),
                  )
                else
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppMark extends StatelessWidget {
  const _AppMark({this.size = 64});
  final double size;
  @override
  Widget build(BuildContext context) {
    final hsl = HSLColor.fromColor(themeController.accent);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            themeController.accent,
            hsl.withHue((hsl.hue + 60) % 360).toColor(),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: themeController.accent.withOpacity(.45),
            blurRadius: 30,
            spreadRadius: -4,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(Icons.auto_awesome, color: Colors.white, size: 36),
    );
  }
}

// ──────────────────────────────────────────────────────────────
//  MEDIA STORE
// ──────────────────────────────────────────────────────────────

class MediaStore extends ChangeNotifier {
  MediaStore._();
  static final instance = MediaStore._();

  List<AssetEntity> photos = [];
  List<AssetEntity> videos = [];
  List<AssetPathEntity> albums = [];
  final List<String> _recentlyDeletedIds = [];
  final Set<String> _privateIds = {};
  final Set<String> _favoriteIds = {};

  List<AssetEntity> get recentlyDeleted =>
      (photos + videos).where((a) => _recentlyDeletedIds.contains(a.id)).toList();

  List<AssetEntity> get privateItems =>
      (photos + videos).where((a) => _privateIds.contains(a.id)).toList();

  List<AssetEntity> get favorites =>
      (photos + videos).where((a) => _favoriteIds.contains(a.id)).toList();

  Future<void> refresh() async {
    final p = await PhotoManager.getAssetPathList(type: RequestType.image);
    final v = await PhotoManager.getAssetPathList(type: RequestType.video);
    final all = await PhotoManager.getAssetPathList(type: RequestType.common);
    albums = all;

    if (p.isNotEmpty) photos = await p.first.getAssetListPaged(page: 0, size: 300);
    if (v.isNotEmpty) videos = await v.first.getAssetListPaged(page: 0, size: 300);

    final prefs = await SharedPreferences.getInstance();
    _recentlyDeletedIds
      ..clear()
      ..addAll(prefs.getStringList('recentlyDeleted') ?? const []);
    _privateIds
      ..clear()
      ..addAll(prefs.getStringList('private') ?? const []);
    _favoriteIds
      ..clear()
      ..addAll(prefs.getStringList('favorites') ?? const []);

    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recentlyDeleted', _recentlyDeletedIds);
    await prefs.setStringList('private', _privateIds.toList());
    await prefs.setStringList('favorites', _favoriteIds.toList());
  }

  Future<void> moveToTrash(AssetEntity a) async {
    if (!_recentlyDeletedIds.contains(a.id)) _recentlyDeletedIds.add(a.id);
    notifyListeners();
    await _save();
  }

  Future<void> restore(AssetEntity a) async {
    _recentlyDeletedIds.remove(a.id);
    notifyListeners();
    await _save();
  }

  Future<void> deleteForever(AssetEntity a) async {
    await PhotoManager.editor.deleteWithIds([a.id]);
    _recentlyDeletedIds.remove(a.id);
    await _save();
    await refresh();
  }

  Future<void> togglePrivate(AssetEntity a) async {
    if (!_privateIds.remove(a.id)) _privateIds.add(a.id);
    notifyListeners();
    await _save();
  }

  Future<void> toggleFavorite(AssetEntity a) async {
    if (!_favoriteIds.remove(a.id)) _favoriteIds.add(a.id);
    notifyListeners();
    await _save();
  }

  bool isPrivate(AssetEntity a) => _privateIds.contains(a.id);
  bool isTrashed(AssetEntity a) => _recentlyDeletedIds.contains(a.id);
  bool isFavorite(AssetEntity a) => _favoriteIds.contains(a.id);

  List<AssetEntity> visiblePhotos() =>
      photos.where((a) => !isPrivate(a) && !isTrashed(a)).toList();
  List<AssetEntity> visibleVideos() =>
      videos.where((a) => !isPrivate(a) && !isTrashed(a)).toList();
}

// ──────────────────────────────────────────────────────────────
//  HOME SHELL  (tabs + pill dock)
// ──────────────────────────────────────────────────────────────

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final PageController _pc = PageController();

  @override
  void initState() {
    super.initState();
    MediaStore.instance.addListener(_onStore);
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    MediaStore.instance.removeListener(_onStore);
    _pc.dispose();
    super.dispose();
  }

  void _jump(int i) {
    setState(() => _index = i);
    _pc.animateToPage(i,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          const AnimatedAurora(),
          SafeArea(
            bottom: false,
            child: PageView(
              controller: _pc,
              onPageChanged: (i) => setState(() => _index = i),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              children: const [PhotosTab(), VideosTab(), FilesTab()],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 18 + MediaQuery.of(context).padding.bottom * .4,
            child: PillDock(
              index: _index,
              onTap: _jump,
              onAddAlbum: _openAddAlbum,
              onTrash: () =>
                  Navigator.of(context).push(_fadeRoute(const TrashScreen())),
            ),
          ),
        ],
      ),
    );
  }

  void _openAddAlbum() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _AddAlbumSheet(),
    );
  }
}

// ──────────────────────────────────────────────────────────────
//  PILL DOCK  (center 3-tab + 2 orbit circles)
// ──────────────────────────────────────────────────────────────

class PillDock extends StatelessWidget {
  const PillDock({
    super.key,
    required this.index,
    required this.onTap,
    required this.onAddAlbum,
    required this.onTrash,
  });

  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onAddAlbum;
  final VoidCallback onTrash;

  static const items = [
    (Icons.photo_outlined, Icons.photo_rounded, 'Photos'),
    (Icons.movie_outlined, Icons.movie_rounded, 'Videos'),
    (Icons.folder_outlined, Icons.folder_rounded, 'Files'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: [
          OrbitCircle(
            icon: Icons.add_rounded,
            tooltip: 'New album',
            onTap: onAddAlbum,
          ),
          const SizedBox(width: 12),
          Expanded(child: _PillBar(index: index, onTap: onTap)),
          const SizedBox(width: 12),
          OrbitCircle(
            icon: Icons.delete_outline_rounded,
            tooltip: 'Recently deleted',
            onTap: onTrash,
          ),
        ],
      ),
    );
  }
}

class _PillBar extends StatefulWidget {
  const _PillBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;
  @override
  State<_PillBar> createState() => _PillBarState();
}

class _PillBarState extends State<_PillBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );
  int _prev = 0;

  @override
  void didUpdateWidget(covariant _PillBar old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _prev = old.index;
      _ac.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = themeController.reducedMotion;
    return LiquidGlass(
      radius: 34,
      height: 68,
      child: AnimatedBuilder(
        animation: _ac,
        builder: (context, _) {
          return LayoutBuilder(
            builder: (context, c) {
              final itemW = c.maxWidth / PillDock.items.length;
              final t = Curves.easeOutCubic.transform(_ac.value);
              final from = _prev * itemW;
              final to = widget.index * itemW;
              final pos = lerpDouble(from, to, t)!;
              final stretch = reduced ? 0.0 : math.sin(t * math.pi) * 36;
              final left = (pos - stretch / 2).clamp(6.0, c.maxWidth - itemW - 6);
              final width = (itemW + stretch).clamp(itemW, c.maxWidth - 12);

              return Stack(
                children: [
                  Positioned(
                    left: left,
                    top: 8,
                    bottom: 8,
                    width: width,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: LinearGradient(
                          colors: [
                            themeController.accent.withOpacity(.95),
                            HSLColor.fromColor(themeController.accent)
                                .withLightness(.65)
                                .toColor(),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: themeController.accent.withOpacity(.45),
                            blurRadius: 18,
                            spreadRadius: -2,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(PillDock.items.length, (i) {
                      final (outlined, filled, label) = PillDock.items[i];
                      final selected = widget.index == i;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.onTap(i),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  selected ? filled : outlined,
                                  color: selected
                                      ? Colors.white
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withOpacity(.72),
                                  size: 22,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: selected
                                            ? Colors.white
                                            : Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withOpacity(.72),
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          );
