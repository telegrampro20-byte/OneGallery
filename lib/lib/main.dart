// ──────────────────────────────────────────────────────────────
//  SHARED GLASS & AURORA WIDGETS
// ──────────────────────────────────────────────────────────────

Route<T> _fadeRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, anim, __, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
      child: child,
    ),
  );
}

class AnimatedAurora extends StatefulWidget {
  const AnimatedAurora({super.key});
  @override
  State<AnimatedAurora> createState() => _AnimatedAuroraState();
}

class _AnimatedAuroraState extends State<AnimatedAurora>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = themeController.accent;
    final hsl = HSLColor.fromColor(accent);
    final c2 = hsl.withHue((hsl.hue + 50) % 360).toColor();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _ac,
      builder: (context, _) {
        final t = themeController.reducedMotion ? 0.5 : _ac.value;
        return IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: -80 + (t * 40),
                left: -60 + (t * 30),
                child: _Blob(
                  size: 280,
                  color: accent.withOpacity(isDark ? 0.24 : 0.16),
                ),
              ),
              Positioned(
                bottom: 60 - (t * 35),
                right: -70 + (t * 25),
                child: _Blob(
                  size: 300,
                  color: c2.withOpacity(isDark ? 0.20 : 0.14),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withOpacity(0)],
        ),
      ),
    );
  }
}

class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.radius = 24,
    this.height,
    this.padding,
  });

  final Widget child;
  final double radius;
  final double? height;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final opacity = themeController.glassOpacity.clamp(0.15, 0.9);
    final baseColor = (isDark ? const Color(0xFF1A1A26) : Colors.white)
        .withOpacity(opacity);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: height,
          padding: padding,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(themeController.highGloss ? 0.16 : 0.08)
                  : Colors.black.withOpacity(0.08),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class OrbitCircle extends StatelessWidget {
  const OrbitCircle({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: GestureDetector(
        onTap: onTap,
        child: LiquidGlass(
          radius: 999,
          height: 56,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(icon, size: 22),
          ),
        ),
      ),
    );
  }
}

class LiquidButton extends StatelessWidget {
  const LiquidButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: themeController.accent,
        ),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
//  TABS & SCREENS
// ──────────────────────────────────────────────────────────────

class PhotosTab extends StatelessWidget {
  const PhotosTab({super.key});
  @override
  Widget build(BuildContext context) {
    final items = MediaStore.instance.visiblePhotos();
    return _MediaGridView(
      title: 'Photos',
      items: items,
      emptyText: 'No photos found yet.',
    );
  }
}

class VideosTab extends StatelessWidget {
  const VideosTab({super.key});
  @override
  Widget build(BuildContext context) {
    final items = MediaStore.instance.visibleVideos();
    return _MediaGridView(
      title: 'Videos',
      items: items,
      emptyText: 'No videos found yet.',
    );
  }
}

class FilesTab extends StatelessWidget {
  const FilesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final albums = MediaStore.instance.albums;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 110),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Albums', style: Theme.of(context).textTheme.headlineLarge),
            IconButton(
              onPressed: () => MediaStore.instance.refresh(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (albums.isEmpty)
          LiquidGlass(
            radius: 20,
            padding: const EdgeInsets.all(20),
            child: Text(
              'No albums indexed yet.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          )
        else
          ...albums.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LiquidGlass(
                radius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.folder_rounded, color: themeController.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        a.name,
                        style: Theme.of(context).textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MediaGridView extends StatelessWidget {
  const _MediaGridView({
    required this.title,
    required this.items,
    required this.emptyText,
  });

  final String title;
  final List<AssetEntity> items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          sliver: SliverToBoxAdapter(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineLarge),
                IconButton(
                  onPressed: () => MediaStore.instance.refresh(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(emptyText, style: Theme.of(context).textTheme.bodyLarge),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final asset = items[index];
                  return GestureDetector(
                    onLongPress: () => MediaStore.instance.moveToTrash(asset),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: FutureBuilder<Uint8List?>(
                        future: asset.thumbnailDataWithSize(
                          const ThumbnailSize(300, 300),
                        ),
                        builder: (_, snap) {
                          if (!snap.hasData || snap.data == null) {
                            return Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surface
                                  .withOpacity(0.5),
                            );
                          }
                          return Image.memory(snap.data!, fit: BoxFit.cover);
                        },
                      ),
                    ),
                  );
                },
                childCount: items.length,
              ),
            ),
          ),
      ],
    );
  }
}

class _AddAlbumSheet extends StatefulWidget {
  const _AddAlbumSheet();
  @override
  State<_AddAlbumSheet> createState() => _AddAlbumSheetState();
}

class _AddAlbumSheetState extends State<_AddAlbumSheet> {
  final TextEditingController _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _c.text.trim();
    if (name.isEmpty) return;
    await PhotoManager.editor.android.createAlbum(
      name,
      parentPath: null,
    );
    await MediaStore.instance.refresh();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: LiquidGlass(
        radius: 26,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New Album', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _c,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Album name'),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: LiquidButton(label: 'Create', onTap: _create),
            ),
          ],
        ),
      ),
    );
  }
}

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final trashed = MediaStore.instance.recentlyDeleted;
    return Scaffold(
      appBar: AppBar(title: const Text('Recently Deleted')),
      body: trashed.isEmpty
          ? const Center(child: Text('Trash is empty.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: trashed.length,
              itemBuilder: (_, i) {
                final item = trashed[i];
                return ListTile(
                  title: Text(item.title ?? item.id),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.restore_rounded),
                        onPressed: () => MediaStore.instance.restore(item),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_forever_rounded),
                        onPressed: () => MediaStore.instance.deleteForever(item),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
