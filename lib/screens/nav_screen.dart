// ignore_for_file: library_private_types_in_public_api

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:husseintube/data.dart';
import 'package:husseintube/screens/home_screen.dart';
import 'package:husseintube/screens/video_screen.dart';
import 'package:miniplayer/miniplayer.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

// ─── نموذج الفيديو المحدد مع قائمة الفيديوهات ذات الصلة ───────────────────
class SelectedVideo {
  final Video video;
  final YoutubePlayerController youtubeController;
  final List<Video> relatedVideos;

  SelectedVideo({
    required this.video,
    required this.youtubeController,
    this.relatedVideos = const [],
  });
}

// ─── Provider الفيديو المحدد ──────────────────────────────────────────────
final selectedVideoProvider = StateProvider<SelectedVideo?>((ref) => null);

// ─── إصلاح: إزالة autoDispose حتى لا يُحذف الـ controller عند كل rebuild ──
final miniPlayerControllerProvider = Provider<MiniplayerController>(
  (ref) => MiniplayerController(),
);

// ─── NavScreen ──────────────────────────────────────────────────────────────
class NavScreen extends ConsumerStatefulWidget {
  const NavScreen({super.key});

  @override
  _NavScreenState createState() => _NavScreenState();
}

class _NavScreenState extends ConsumerState<NavScreen>
    with WidgetsBindingObserver {
  static const double _playerMinHeight = 60.0;

  int _selectedIndex = 4; // الصفحة الرئيسية

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _screens = [
      const Scaffold(body: Center(child: Text('أنت'))),
      const Scaffold(body: Center(child: Text('استكشاف'))),
      const Scaffold(body: Center(child: Text('إضافة'))),
      const Scaffold(body: Center(child: Text('الاشتراكات'))),
      const HomeScreen(),
    ];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedVideo = ref.watch(selectedVideoProvider);
    final miniPlayerController = ref.read(miniPlayerControllerProvider);

    return Scaffold(
      body: Stack(
        children: [
          // ─── الشاشات الرئيسية ───────────────────────────────────────
          ..._screens.asMap().entries.map(
                (entry) => Offstage(
                  offstage: _selectedIndex != entry.key,
                  child: entry.value,
                ),
              ),

          // ─── MiniPlayer ────────────────────────────────────────────
          if (selectedVideo != null)
            Miniplayer(
              controller: miniPlayerController,
              minHeight: _playerMinHeight,
              maxHeight: MediaQuery.of(context).size.height,
              elevation: 4,
              curve: Curves.easeOut,
              builder: (height, percentage) {
                // ─── وضع التصغير (Mini) ──────────────────────────
                if (height <= _playerMinHeight + 50.0) {
                  return _MiniPlayerBar(
                    selectedVideo: selectedVideo,
                    onClose: () {
                      // إيقاف التشغيل ثم مسح الفيديو المحدد
                      selectedVideo.youtubeController.pause();
                      ref.read(selectedVideoProvider.notifier).state = null;
                    },
                  );
                }

                // ─── وضع العرض الكامل (Max) ──────────────────────
                return VideoScreen(
                  video: selectedVideo.video,
                  youtubeController: selectedVideo.youtubeController,
                  relatedVideos: selectedVideo.relatedVideos,
                );
              },
            ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        selectedFontSize: 10.0,
        unselectedFontSize: 10.0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.person_2_outlined, color: Colors.blue),
            activeIcon: Icon(Icons.person),
            label: 'أنت',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined, color: Colors.blue),
            activeIcon: Icon(Icons.explore),
            label: 'استكشاف',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline, color: Colors.blue),
            activeIcon: Icon(Icons.add_circle),
            label: 'إضافة',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.subscriptions_outlined, color: Colors.blue),
            activeIcon: Icon(Icons.subscriptions),
            label: 'الاشتراكات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined, color: Colors.blue),
            activeIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
        ],
      ),
    );
  }
}

// ─── شريط MiniPlayer المصغّر ────────────────────────────────────────────────
class _MiniPlayerBar extends StatelessWidget {
  final SelectedVideo selectedVideo;
  final VoidCallback onClose;

  const _MiniPlayerBar({
    required this.selectedVideo,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Row(
        children: [
          // صورة مصغّرة للفيديو
          Image.network(
            selectedVideo.video.thumbnailUrl,
            height: 56.0,
            width: 100.0,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 56.0,
              width: 100.0,
              color: Colors.grey.shade800,
              child:
                  const Icon(Icons.video_library, color: Colors.white54),
            ),
          ),
          // عنوان الفيديو
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                selectedVideo.video.title,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium!
                    .copyWith(color: Colors.white),
              ),
            ),
          ),
          // زر تشغيل / إيقاف — يستمع إلى حالة الـ controller
          ValueListenableBuilder<YoutubePlayerValue>(
            valueListenable: selectedVideo.youtubeController,
            builder: (context, value, _) {
              return IconButton(
                icon: Icon(
                  value.isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                ),
                onPressed: () {
                  if (value.isPlaying) {
                    selectedVideo.youtubeController.pause();
                  } else {
                    selectedVideo.youtubeController.play();
                  }
                },
              );
            },
          ),
          // زر الإغلاق
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
