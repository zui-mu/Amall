import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../models/banner_item.dart';

class HomeBannerCarousel extends StatefulWidget {
  const HomeBannerCarousel({
    super.key,
    required this.banners,
    required this.active,
    required this.onBannerTap,
  });

  final List<BannerItem> banners;
  final bool active;
  final ValueChanged<BannerItem> onBannerTap;

  @override
  State<HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel>
    with WidgetsBindingObserver {
  static const Duration _autoPlayInterval = Duration(seconds: 4);
  static const Duration _pageAnimation = Duration(milliseconds: 350);

  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentIndex = 0;
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant HomeBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentIndex >= widget.banners.length) {
      _currentIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
    _syncTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_appResumed == resumed) {
      return;
    }
    _appResumed = resumed;
    _syncTimer();
  }

  void _syncTimer() {
    final shouldPlay =
        widget.active && _appResumed && widget.banners.length > 1;
    if (!shouldPlay) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(_autoPlayInterval, (_) => _advance());
  }

  void _advance() {
    if (!mounted ||
        !widget.active ||
        !_appResumed ||
        widget.banners.length <= 1 ||
        !_pageController.hasClients) {
      return;
    }
    final nextIndex = (_currentIndex + 1) % widget.banners.length;
    _pageController.animateToPage(
      nextIndex,
      duration: _pageAnimation,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 1200 / 420,
              child: PageView.builder(
                key: const Key('home-banner-pager'),
                controller: _pageController,
                itemCount: widget.banners.length,
                onPageChanged: (index) {
                  if (mounted) {
                    setState(() => _currentIndex = index);
                  }
                },
                itemBuilder: (context, index) {
                  final banner = widget.banners[index];
                  return GestureDetector(
                    key: Key('banner-item-${banner.id}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onBannerTap(banner),
                    child: _BannerImage(banner: banner),
                  );
                },
              ),
            ),
          ),
          if (widget.banners.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < widget.banners.length; index++)
                    GestureDetector(
                      key: Key('banner-indicator-$index'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (_pageController.hasClients) {
                          _pageController.animateToPage(
                            index,
                            duration: _pageAnimation,
                            curve: Curves.easeInOut,
                          );
                        }
                      },
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: Center(
                          child: Container(
                            width: index == _currentIndex ? 18 : 8,
                            height: 6,
                            decoration: BoxDecoration(
                              color: index == _currentIndex
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BannerImage extends StatelessWidget {
  const _BannerImage({required this.banner});

  final BannerItem banner;

  @override
  Widget build(BuildContext context) {
    final url = resolveResourceUrl(banner.imageUrl);
    if (url.isEmpty) {
      return _placeholder(context);
    }
    return Image.network(
      url,
      key: Key('banner-image-${banner.id}'),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) {
          return child;
        }
        return Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: Key('banner-image-placeholder-${banner.id}'),
      color: theme.colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_not_supported_outlined,
        size: 36,
        color: theme.colorScheme.outline,
      ),
    );
  }
}
