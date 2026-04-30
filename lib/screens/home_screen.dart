// ignore_for_file: unnecessary_import, library_private_types_in_public_api

import 'package:flutter/material.dart';
import 'package:husseintube/data.dart';
import 'package:husseintube/widgets/video_card.dart';
import 'package:husseintube/widgets/widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  // ─── إصلاح: حفظ حالة الشاشة عند التنقل بين الصفحات ─────────────────────
  @override
  bool get wantKeepAlive => true;

  String _searchQuery = '';
  Future<List<Video>>? _videoFuture;

  // ─── تتبع ما إذا كانت البيانات محمّلة مسبقاً ───────────────────────────
  bool _hasLoaded = false;

  @override
  void initState() {
    super.initState();
    if (!_hasLoaded) {
      _hasLoaded = true;
      _loadTrendingVideos();
    }
  }

  void _loadTrendingVideos() {
    setState(() {
      _searchQuery = '';
      _videoFuture = fetchTrendingVideos();
    });
  }

  void _onSearch(String query) {
    final trimmed = query.trim();
    if (trimmed == _searchQuery) return; // لا إعادة تحميل إذا نفس الكلمة

    setState(() {
      _searchQuery = trimmed;
      if (_searchQuery.isEmpty) {
        _loadTrendingVideos();
      } else {
        _videoFuture = fetchVideosBySearch(_searchQuery);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // مطلوب لـ AutomaticKeepAliveClientMixin
    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ─── شريط التطبيق مع البحث ──────────────────────────────
          CustomSliverAppBar(onSearch: _onSearch),

          // ─── محتوى القائمة ──────────────────────────────────────
          FutureBuilder<List<Video>>(
            future: _videoFuture,
            builder: (context, snapshot) {
              // ─── حالة التحميل ──────────────────────────────────
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.6,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? 'جارٍ تحميل الفيديوهات الرائجة...'
                              : 'جارٍ البحث عن "$_searchQuery"...',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // ─── حالة الخطأ ─────────────────────────────────────
              if (snapshot.hasError) {
                return SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.6,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.wifi_off,
                            color: Colors.grey, size: 64),
                        const SizedBox(height: 16),
                        const Text(
                          'فشل تحميل الفيديوهات',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 13),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red),
                          onPressed: _loadTrendingVideos,
                          icon: const Icon(Icons.refresh),
                          label: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // ─── قائمة فارغة ────────────────────────────────────
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.6,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_off,
                            color: Colors.grey, size: 64),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? 'لا توجد فيديوهات رائجة حالياً'
                              : 'لا نتائج لـ "$_searchQuery"',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        if (_searchQuery.isEmpty)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red),
                            onPressed: _loadTrendingVideos,
                            icon: const Icon(Icons.refresh),
                            label: const Text('تحديث'),
                          ),
                      ],
                    ),
                  ),
                );
              }

              // ─── عرض الفيديوهات ──────────────────────────────────
              final videos = snapshot.data!;
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final video = videos[index];
                    return VideoCard(
                      video: video,
                      relatedVideos: videos,
                    );
                  },
                  childCount: videos.length,
                ),
              );
            },
          ),

          // ─── مساحة إضافية في الأسفل ─────────────────────────────
          const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
        ],
      ),
    );
  }
}
