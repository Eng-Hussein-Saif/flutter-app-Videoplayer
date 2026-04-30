import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ─── نموذج المستخدم / القناة ─────────────────────────────────────────────────
class User {
  final String username;
  final String profileImageUrl;
  final String subscribers;

  const User({
    required this.username,
    required this.profileImageUrl,
    required this.subscribers,
  });
}

// ─── نموذج الفيديو ────────────────────────────────────────────────────────────
class Video {
  final String id;
  final User author;
  final String title;
  final String thumbnailUrl;
  final String duration;
  final DateTime timestamp;
  final String viewCount;
  final String likes;
  final String dislikes;

  const Video({
    required this.id,
    required this.author,
    required this.title,
    required this.thumbnailUrl,
    required this.duration,
    required this.timestamp,
    required this.viewCount,
    required this.likes,
    required this.dislikes,
  });

  // ─── بناء Video من JSON ───────────────────────────────────────────────────
  factory Video.fromJson(Map<String, dynamic> json, String subscribers) {
    final snippet = json['snippet'] as Map<String, dynamic>? ?? {};
    final contentDetails =
        json['contentDetails'] as Map<String, dynamic>? ?? {};
    final statistics = json['statistics'] as Map<String, dynamic>? ?? {};
    final thumbnails =
        snippet['thumbnails'] as Map<String, dynamic>? ?? {};

    // ─── استخراج الـ videoId بأمان ────────────────────────────────────────
    String videoId = '';
    final rawId = json['id'];
    if (rawId is String) {
      videoId = rawId;
    } else if (rawId is Map) {
      videoId = (rawId['videoId'] as String?) ?? '';
    }

    // ─── اختيار أفضل صورة مصغّرة متاحة ──────────────────────────────────
    final thumbHigh = (thumbnails['high'] as Map<String, dynamic>?)?['url']
        as String?;
    final thumbMedium =
        (thumbnails['medium'] as Map<String, dynamic>?)?['url'] as String?;
    final thumbDefault =
        (thumbnails['default'] as Map<String, dynamic>?)?['url'] as String?;
    final thumbUrl =
        thumbHigh ?? thumbMedium ?? thumbDefault ?? '';

    // ─── صورة القناة ─────────────────────────────────────────────────────
    final channelThumb =
        (thumbnails['default'] as Map<String, dynamic>?)?['url'] as String?;
    final channelThumbUrl = channelThumb ??
        'https://ui-avatars.com/api/?name=${Uri.encodeComponent(snippet['channelTitle'] ?? 'U')}&background=1a1a2e&color=fff&size=64';

    // ─── إصلاح: تحويل likeCount و viewCount بأمان ───────────────────────
    final rawViewCount = statistics['viewCount'];
    final viewCountInt = rawViewCount is int
        ? rawViewCount
        : int.tryParse(rawViewCount?.toString() ?? '0') ?? 0;

    final rawLikes = statistics['likeCount'];
    final likesStr = rawLikes?.toString() ?? 'N/A';

    return Video(
      id: videoId,
      author: User(
        username: (snippet['channelTitle'] as String?) ?? 'قناة غير معروفة',
        profileImageUrl: channelThumbUrl,
        subscribers: subscribers,
      ),
      title: (snippet['title'] as String?) ?? 'بدون عنوان',
      thumbnailUrl: thumbUrl,
      duration: parseDuration(
          (contentDetails['duration'] as String?) ?? 'PT0S'),
      timestamp:
          DateTime.tryParse((snippet['publishedAt'] as String?) ?? '') ??
              DateTime.now(),
      viewCount: formatViewCount(viewCountInt),
      likes: likesStr,
      dislikes: 'N/A', // لم تعد YouTube API تُرجع dislikeCount
    );
  }
}

// ─── جلب عدد المشتركين ────────────────────────────────────────────────────────
// إصلاح: استخدام cache لتفادي تكرار الطلبات لنفس القناة
final Map<String, String> _subscribersCache = {};

Future<String> fetchSubscribers(String channelId) async {
  if (channelId.isEmpty) return 'N/A';

  // إرجاع القيمة المخزّنة إن وُجدت
  if (_subscribersCache.containsKey(channelId)) {
    return _subscribersCache[channelId]!;
  }

  try {
    const String apiKey = 'AIzaSyDGX8shj0UhADKsbUrhQAomTkNVtQQgW9A';
    final uri = Uri.parse(
        'https://www.googleapis.com/youtube/v3/channels'
        '?part=statistics&id=$channelId&key=$apiKey');

    final response = await http.get(uri).timeout(
          const Duration(seconds: 10),
        );

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final items = data['items'] as List?;
      if (items != null && items.isNotEmpty) {
        final stats =
            (items[0] as Map<String, dynamic>)['statistics']
                as Map<String, dynamic>?;
        final rawSubs = stats?['subscriberCount'];
        final count = rawSubs is int
            ? rawSubs
            : int.tryParse(rawSubs?.toString() ?? '0') ?? 0;
        final result = formatViewCount(count);
        _subscribersCache[channelId] = result;
        return result;
      }
    }
  } catch (e) {
    debugPrint('fetchSubscribers error: $e');
  }

  _subscribersCache[channelId] = 'N/A';
  return 'N/A';
}

// ─── جلب الفيديوهات الرائجة ───────────────────────────────────────────────────
Future<List<Video>> fetchTrendingVideos() async {
  try {
    const String apiKey = 'AIzaSyDGX8shj0UhADKsbUrhQAomTkNVtQQgW9A';
    const String apiUrl =
        'https://www.googleapis.com/youtube/v3/videos'
        '?part=snippet,statistics,contentDetails'
        '&chart=mostPopular'
        '&regionCode=US'
        '&maxResults=15'
        '&key=$apiKey';

    final response = await http
        .get(Uri.parse(apiUrl))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final items = data['items'] as List?;

      if (items == null || items.isEmpty) {
        throw Exception('لا توجد فيديوهات رائجة');
      }

      // ─── إصلاح: جلب المشتركين بشكل متوازٍ لتسريع التحميل ─────────────
      final videoFutures = items.map((item) async {
        final channelId =
            (item as Map<String, dynamic>)['snippet']?['channelId']
                    as String? ??
                '';
        final subscribers = await fetchSubscribers(channelId);
        return Video.fromJson(item, subscribers);
      }).toList();

      final videos = await Future.wait(videoFutures);
      // حذف الفيديوهات ذات الـ id الفارغ
      return videos.where((v) => v.id.isNotEmpty).toList();
    } else {
      throw Exception(
          'فشل جلب الفيديوهات الرائجة: ${response.statusCode}');
    }
  } catch (e) {
    debugPrint('fetchTrendingVideos error: $e');
    rethrow; // إعادة الخطأ لعرضه في الواجهة
  }
}

// ─── البحث عن فيديوهات ────────────────────────────────────────────────────────
Future<List<Video>> fetchVideosBySearch(String query) async {
  try {
    const String apiKey = 'AIzaSyDGX8shj0UhADKsbUrhQAomTkNVtQQgW9A';
    final encodedQuery = Uri.encodeComponent(query);
    final searchUrl =
        'https://www.googleapis.com/youtube/v3/search'
        '?part=snippet&type=video&q=$encodedQuery'
        '&maxResults=15&key=$apiKey';

    final searchResponse = await http
        .get(Uri.parse(searchUrl))
        .timeout(const Duration(seconds: 15));

    if (searchResponse.statusCode != 200) {
      throw Exception('فشل البحث: ${searchResponse.statusCode}');
    }

    final searchData =
        json.decode(searchResponse.body) as Map<String, dynamic>;
    final searchItems = searchData['items'] as List? ?? [];

    if (searchItems.isEmpty) return [];

    // ─── جلب videoIds بأمان ───────────────────────────────────────────
    final videoIds = searchItems
        .map((item) {
          final id = (item as Map<String, dynamic>)['id'];
          if (id is Map) return id['videoId'] as String? ?? '';
          return '';
        })
        .where((id) => id.isNotEmpty)
        .join(',');

    if (videoIds.isEmpty) return [];

    // ─── جلب تفاصيل الفيديوهات ───────────────────────────────────────
    final detailsUrl =
        'https://www.googleapis.com/youtube/v3/videos'
        '?part=snippet,statistics,contentDetails'
        '&id=$videoIds&key=$apiKey';

    final detailsResponse = await http
        .get(Uri.parse(detailsUrl))
        .timeout(const Duration(seconds: 15));

    if (detailsResponse.statusCode != 200) {
      throw Exception(
          'فشل جلب التفاصيل: ${detailsResponse.statusCode}');
    }

    final detailsData =
        json.decode(detailsResponse.body) as Map<String, dynamic>;
    final detailsItems = detailsData['items'] as List? ?? [];

    final videoFutures = detailsItems.map((item) async {
      final channelId =
          (item as Map<String, dynamic>)['snippet']?['channelId']
                  as String? ??
              '';
      final subscribers = await fetchSubscribers(channelId);
      return Video.fromJson(item, subscribers);
    }).toList();

    final videos = await Future.wait(videoFutures);
    return videos.where((v) => v.id.isNotEmpty).toList();
  } catch (e) {
    debugPrint('fetchVideosBySearch error: $e');
    rethrow;
  }
}

// ─── دوال المساعدة ────────────────────────────────────────────────────────────

/// تحويل مدة ISO 8601 إلى صيغة mm:ss أو hh:mm:ss
String parseDuration(String duration) {
  final regex = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?');
  final match = regex.firstMatch(duration);

  if (match == null) return '0:00';

  final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
  final minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
  final seconds = int.tryParse(match.group(3) ?? '0') ?? 0;

  if (hours > 0) {
    return '$hours:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  } else {
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}

/// تنسيق الأرقام الكبيرة (مشاهدات، مشتركون)
String formatViewCount(int count) {
  if (count >= 1000000000) {
    return '${(count / 1000000000).toStringAsFixed(1)} مليار';
  } else if (count >= 1000000) {
    return '${(count / 1000000).toStringAsFixed(1)} مليون';
  } else if (count >= 1000) {
    return '${(count / 1000).toStringAsFixed(1)} ألف';
  } else {
    return '$count';
  }
}
