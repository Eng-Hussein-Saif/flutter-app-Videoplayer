import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:husseintube/data.dart';
import 'package:husseintube/screens/nav_screen.dart';
import 'package:husseintube/widgets/widgets.dart';
import 'package:miniplayer/miniplayer.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';

class VideoScreen extends ConsumerStatefulWidget {
  final Video video;
  final YoutubePlayerController youtubeController;
  final List<Video> relatedVideos;

  const VideoScreen({
    super.key,
    required this.video,
    required this.youtubeController,
    required this.relatedVideos,
  });

  @override
  _VideoScreenState createState() => _VideoScreenState();
}

class _VideoScreenState extends ConsumerState<VideoScreen> {
  ScrollController? _scrollController;
  double _videoProgress = 0.0;
  double _currentVolume = 1.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    widget.youtubeController.addListener(_updateVideoProgress);

    // الحصول على مستوى الصوت الحالي عند بدء التشغيل
    FlutterVolumeController.getVolume().then((volume) {
      if (mounted && volume != null) {
        setState(() {
          _currentVolume = volume.clamp(0.0, 1.0);
        });
      }
    });
  }

  @override
  void dispose() {
    _scrollController?.dispose();
    // إزالة المستمع لتجنب استدعاء setState بعد التخلص من العنصر
    widget.youtubeController.removeListener(_updateVideoProgress);
    super.dispose();
  }

  void _updateVideoProgress() {
    if (!mounted) return;
    final position = widget.youtubeController.value.position.inSeconds;
    final duration =
        widget.youtubeController.value.metaData.duration.inSeconds;

    if (duration > 0) {
      setState(() {
        _videoProgress = (position / duration).clamp(0.0, 1.0);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // إصلاح: استخدام ref.read بدون .state (deprecated في Riverpod 2.x)
      onTap: () => ref
          .read(miniPlayerControllerProvider)
          .animateToHeight(state: PanelState.MAX),
      child: Scaffold(
        body: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: CustomScrollView(
            controller: _scrollController,
            shrinkWrap: true,
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          YoutubePlayer(
                            controller: widget.youtubeController,
                            showVideoProgressIndicator: true,
                            onReady: () {
                              debugPrint('Player is ready');
                            },
                            onEnded: (metaData) {
                              debugPrint('Video has ended');
                            },
                          ),
                          // زر التصغير إلى Mini Player
                          Positioned(
                            top: 0,
                            left: 0,
                            child: IconButton(
                              iconSize: 40.0,
                              icon: const Icon(Icons.keyboard_arrow_down,
                                  color: Colors.yellow),
                              onPressed: () {
                                // إصلاح: استخدام ref.read بدون .state
                                ref
                                    .read(miniPlayerControllerProvider)
                                    .animateToHeight(state: PanelState.MIN);
                              },
                            ),
                          ),
                        ],
                      ),
                      // شريط تقدم الفيديو
                      LinearProgressIndicator(
                        value: _videoProgress,
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(Colors.red),
                        backgroundColor: Colors.grey.shade800,
                      ),
                      // شريط التحكم في الصوت (ميزة Volume Master)
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                        child: Row(
                          children: [
                            const Icon(Icons.volume_up, color: Colors.white),
                            Expanded(
                              child: Slider(
                                value: _currentVolume,
                                min: 0.0,
                                // إصلاح: max يجب أن يكون 1.0 وليس 6.0
                                max: 1.0,
                                divisions: 20,
                                activeColor: Colors.red,
                                onChanged: (value) {
                                  setState(() {
                                    _currentVolume = value;
                                  });
                                  // إصلاح: تمرير القيمة مباشرة (0.0 - 1.0)
                                  FlutterVolumeController.setVolume(value);
                                },
                              ),
                            ),
                            Text(
                              '${(_currentVolume * 100).round()}%',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      VideoInfo(video: widget.video),
                    ],
                  ),
                ),
              ),
              // قائمة الفيديوهات ذات الصلة
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final video = widget.relatedVideos[index];
                    return VideoCard(
                      video: video,
                      hasPadding: true,
                      relatedVideos: widget.relatedVideos,
                      onTap: () => _scrollController?.animateTo(
                        0,
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeIn,
                      ),
                    );
                  },
                  childCount: widget.relatedVideos.length,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
