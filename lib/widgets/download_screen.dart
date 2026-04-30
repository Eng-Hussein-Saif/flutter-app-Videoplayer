// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// تحميل الفيديو بجودة محددة باستخدام videoId
Future<void> downloadVideo(String videoId, {String quality = '720p'}) async {
  final yt = YoutubeExplode();

  try {
    // جلب تفاصيل الفيديو
    final video = await yt.videos.get(videoId);

    // جلب ملفات الصوت والفيديو
    final manifest = await yt.videos.streamsClient.getManifest(videoId);

    // اختيار الجودة المناسبة أو أفضل جودة متاحة
    final muxedStreams = manifest.muxed;
    MuxedStreamInfo? streamInfo;

    // محاولة اختيار الجودة المطلوبة
    try {
      streamInfo = muxedStreams.firstWhere(
        (s) => s.qualityLabel.contains(quality),
      );
    } catch (_) {
      // إذا لم تتوفر الجودة المطلوبة نأخذ الأفضل المتاح
      streamInfo = muxedStreams.bestQuality;
    }

    if (streamInfo != null) {
      // الحصول على المسار لتخزين الفيديو
      final directory = await getApplicationDocumentsDirectory();
      // تنظيف اسم الملف من الأحرف غير المسموح بها
      final safeTitle = video.title.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      final filePath = '${directory.path}/$safeTitle.mp4';

      // فتح البث وتحميل الفيديو
      final fileStream = File(filePath).openWrite();
      final stream = yt.videos.streamsClient.get(streamInfo);
      await stream.pipe(fileStream);

      await fileStream.flush();
      await fileStream.close();

      debugPrint('Video downloaded to $filePath');
    } else {
      debugPrint('No available stream for videoId: $videoId');
    }
  } catch (e) {
    debugPrint('Failed to download video: $e');
  } finally {
    yt.close();
  }
}
