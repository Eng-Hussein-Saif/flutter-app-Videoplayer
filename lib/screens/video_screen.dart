// ignore_for_file: library_private_types_in_public_api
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
  final ScrollController _scrollController = ScrollController();
  double _videoProgress = 0.0;
  double _currentVolume = 1.0;

  @override
  void initState() {
    super.initState();
    widget.youtubeController.addListener(_updateVideoProgress);

    // جلب مستوى الصوت الحالي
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
    _scrollController.dispose();
    widget.youtubeController.removeListener(_updateVideoProgress);
    super.dispose();
  }

  // ─── تحديث شريط تقدم الفيديو ────────────────────────────────────────────
  void _updateVideoProgress() {
    if (!mounted) return;
    final position = widget.youtubeController.value.position.inSeconds;
    final duration =
        widget.youtubeController.value.metaData.duration.inSeconds;

    if (duration > 0) {
      final progress = (position / duration).clamp(0.0, 1.0);
      if ((progress - _videoProgress).abs() > 0.001) {
        setState(() => _videoProgress = progress);
      }
    }
  }

  // ─── الانتقال إلى فيديو ذي صلة ─────────────────────────────────────────
  void _playRelatedVideo(Video relatedVideo) {
    // إيقاف الفيديو الحالي
    try {
      widget.youtubeController.pause();
    } catch (_) {}

    final newController = YoutubePlayerController(
      initialVideoId: relatedVideo.id,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: false,
        forceHD: false,
        loop: false,
        useHybridComposition: false,
        showLiveFullscreenButton: false,
      ),
    );

    // تحديث الفيديو المحدد في الـ provider
    ref.read(selectedVideoProvider.notifier).state = SelectedVideo(
      video: relatedVideo,
      youtubeController: newController,
      relatedVideos:
          widget.relatedVideos.where((v) => v.id != relatedVideo.id).toList(),
    );

    // الرجوع لأعلى القائمة
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerBuilder(
      player: YoutubePlayer(
        controller: widget.youtubeController,
        showVideoProgressIndicator: true,
        progressIndicatorColor: Colors.red,
        progressColors: const ProgressBarColors(
          playedColor: Colors.red,
          handleColor: Colors.redAccent,
          bufferedColor: Colors.white38,
          backgroundColor: Colors.black26,
        ),
        onReady: () {
          debugPrint('▶ Player is ready — videoId: ${widget.video.id}');
          widget.youtubeController.play();
        },
        onEnded: (metaData) {
          debugPrint('⏹ Video ended');
          // تشغيل الفيديو التالي تلقائياً إن وُجد
          if (widget.relatedVideos.isNotEmpty) {
            _playRelatedVideo(widget.relatedVideos.first);
          }
        },
      ),
      builder: (context, player) {
        return GestureDetector(
          onTap: () => ref
              .read(miniPlayerControllerProvider)
              .animateToHeight(state: PanelState.MAX),
          child: Scaffold(
            body: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: SafeArea(
                    child: Column(
                      children: [
                        // ─── مشغّل الفيديو ────────────────────────
                        Stack(
                          children: [
                            player,
                            // زر التصغير
                            Positioned(
                              top: 4,
                              left: 4,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => ref
                                      .read(miniPlayerControllerProvider)
                                      .animateToHeight(
                                          state: PanelState.MIN),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black45,
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    padding: const EdgeInsets.all(4),
                                    child: const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        // ─── شريط تقدم الفيديو ────────────────────
                        LinearProgressIndicator(
                          value: _videoProgress,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.red),
                          backgroundColor: Colors.grey.shade800,
                          minHeight: 3,
                        ),

                        // ─── التحكم في الصوت (Volume Master) ──────
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16.0, vertical: 4.0),
                          child: Row(
                            children: [
                              Icon(
                                _currentVolume == 0
                                    ? Icons.volume_off
                                    : _currentVolume < 0.5
                                        ? Icons.volume_down
                                        : Icons.volume_up,
                                color: Colors.white70,
                                size: 20,
                              ),
                              Expanded(
                                child: Slider(
                                  value: _currentVolume,
                                  min: 0.0,
                                  max: 1.0,
                                  divisions: 20,
                                  activeColor: Colors.red,
                                  inactiveColor: Colors.grey.shade700,
                                  onChanged: (value) {
                                    setState(() => _currentVolume = value);
                                    FlutterVolumeController.setVolume(value);
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 38,
                                child: Text(
                                  '${(_currentVolume * 100).round()}%',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ─── معلومات الفيديو ───────────────────────
                        VideoInfo(video: widget.video),
                      ],
                    ),
                  ),
                ),

                // ─── الفيديوهات ذات الصلة ─────────────────────────
                if (widget.relatedVideos.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(
                        child: Text(
                          'جارٍ تحميل الفيديوهات ذات الصلة...',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final relatedVideo = widget.relatedVideos[index];
                        return VideoCard(
                          video: relatedVideo,
                          hasPadding: true,
                          relatedVideos: widget.relatedVideos,
                          onTap: () => _playRelatedVideo(relatedVideo),
                        );
                      },
                      childCount: widget.relatedVideos.length,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
