import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pagla_chat/widgets/app_loading_widgets.dart';

class ReelsAdWidget extends StatefulWidget {
  const ReelsAdWidget({super.key});

  // রিলস ট্যাব ছাড়লে সক্রিয় সব নেটিভ অ্যাড ডিসপোজ করার মেথড
  static void disposeAllActiveAds() {
    final instances = List<_ReelsAdWidgetState>.from(_activeInstances);
    for (final state in instances) {
      state._disposeAdNow(triggerSetState: true);
    }
  }

  static final Set<_ReelsAdWidgetState> _activeInstances =
      <_ReelsAdWidgetState>{};

  @override
  State<ReelsAdWidget> createState() => _ReelsAdWidgetState();
}

class _ReelsAdWidgetState extends State<ReelsAdWidget> {
  NativeAd? _nativeAd;
  bool _isAdLoaded = false;
  bool _isDisposing = false;

  // প্রথমে টেস্ট আইডি দিয়ে কনফার্ম করো যে অ্যাড শো করছে কিনা।
  // ঠিকমতো কাজ করলে তোমার আসল আইডি বসাবে: 'ca-app-pub-3310579844012244/8050827477'
  final String _adUnitId = 'ca-app-pub-3310579844012244/8050827477';

  @override
  void initState() {
    super.initState();
    ReelsAdWidget._activeInstances.add(this);
    _loadNativeAd();
  }

  void _disposeAdNow({bool triggerSetState = true}) {
    final ad = _nativeAd;
    _nativeAd = null;
    _isAdLoaded = false;
    _isDisposing = true;

    if (triggerSetState && mounted) {
      try {
        setState(() {});
      } catch (_) {}
    }

    if (ad != null) {
      Future.delayed(const Duration(milliseconds: 150), () {
        try {
          ad.dispose();
        } catch (_) {}
      });
    }
  }

  void _loadNativeAd() {
    if (_isDisposing) return;
    _disposeAdNow(triggerSetState: false);
    _isDisposing = false;

    final ad = NativeAd(
      adUnitId: _adUnitId,
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (!mounted || _isDisposing) {
            ad.dispose();
            return;
          }
          setState(() {
            _nativeAd = ad as NativeAd;
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) {
            setState(() {
              _isAdLoaded = false;
              _nativeAd = null;
            });
          }
        },
      ),
      request: const AdRequest(),
      factoryId: 'listTile',
    );

    _nativeAd = ad;
    ad.load();
  }

  @override
  void dispose() {
    ReelsAdWidget._activeInstances.remove(this);
    _disposeAdNow(triggerSetState: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      alignment: Alignment.center,
      child: !_isDisposing && _isAdLoaded && _nativeAd != null
          ? SizedBox(
              height: 350,
              width: MediaQuery.of(context).size.width * 0.9,
              child: AdWidget(ad: _nativeAd!),
            )
          : const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlowRingLoader(
                    size: 75,
                    text: 'LOADING',
                  ),
                  SizedBox(height: 10),
                  Text(
                    "Sponsored Ad...",
                    style: TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                ],
              ),
            ),
    );
  }
}