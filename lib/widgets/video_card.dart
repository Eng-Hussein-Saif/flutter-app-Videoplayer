import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:husseintube/data.dart';
import 'package:miniplayer/miniplayer.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../screens/nav_screen.dart';

class VideoCard extends StatelessWidget {
  final Video video;
  final bool hasPadding;
  final VoidCallback? onTap;
  final List<Video> relatedVideos;

  const VideoCard({
    super.key,
    required this.video,
    this.hasPadding = false,
    this.onTap,
    required this.relatedVideos,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        return GestureDetector(
          onTap: () {
            // ─── إنشاء YoutubePlayerController مع إعدادات مُحسَّنة ────
            final youtubeController = YoutubePlayerController(
              initialVideoId: video.id,
              flags: const YoutubePlayerFlags(
                autoPlay: true,
                mute: false,
                enableCaption: false,
                forceHD: false,
                loop: false,
                // إصلاح: تعطيل hybridComposition لتفادي بطء التحميل
                useHybridComposition: false,
                showLiveFullscreenButton: false,
                // إصلاح: تحديد دقة جيدة للتحميل السريع
                isLive: false,
              ),
            );

            // ─── إيقاف أي controller سابق قبل تعيين الجديد ────────────
            final previous = ref.read(selectedVideoProvider);
            if (previous != null) {
              try {
                previous.youtubeController.pause();
              } catch (_) {}
            }

            // ─── تعيين الفيديو المحدد مع قائمة الفيديوهات ذات الصلة ──
            ref.read(selectedVideoProvider.notifier).state = SelectedVideo(
              video: video,
              youtubeController: youtubeController,
              // الفيديوهات ذات الصلة = باقي الفيديوهات في القائمة
              relatedVideos:
                  relatedVideos.where((v) => v.id != video.id).toList(),
            );

            // ─── فتح الـ MiniPlayer بالحجم الكامل ──────────────────────
            ref
                .read(miniPlayerControllerProvider)
                .animateToHeight(state: PanelState.MAX);

            if (onTap != null) onTap!();
          },
          child: Column(
            children: [
              // ─── الصورة المصغّرة مع مدة الفيديو ───────────────────
              Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: hasPadding ? 12.0 : 0,
                    ),
                    child: Image.network(
                      video.thumbnailUrl,
                      height: 220.0,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 220.0,
                        color: Colors.grey.shade800,
                        child: const Icon(Icons.broken_image,
                            color: Colors.white54, size: 48),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8.0,
                    right: hasPadding ? 20.0 : 8.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6.0, vertical: 2.0),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(3.0),
                      ),
                      child: Text(
                        video.duration,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall!
                            .copyWith(color: Colors.white, fontSize: 12.0),
                      ),
                    ),
                  ),
                ],
              ),
              // ─── معلومات الفيديو ────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  textDirection: TextDirection.rtl,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // صورة القناة
                    GestureDetector(
                      onTap: () {},
                      child: CircleAvatar(
                        radius: 20,
                        foregroundImage:
                            NetworkImage(video.author.profileImageUrl),
                        onForegroundImageError: (_, __) {},
                        child: const Icon(Icons.person, size: 18),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    // عنوان + معلومات
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            video.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall!
                                .copyWith(
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 4.0),
                          Text(
                            '${video.author.username}  •  ${video.viewCount} مشاهدة  •  '
                            '${timeago.format(video.timestamp, locale: 'ar')}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall!
                                .copyWith(
                                    fontSize: 12.0, color: Colors.grey[400]),
                          ),
                        ],
                      ),
                    ),
                    // زر الخيارات
                    GestureDetector(
                      onTap: () {},
                      child: const Icon(Icons.more_vert,
                          size: 20.0, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
