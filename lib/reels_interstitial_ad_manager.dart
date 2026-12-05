import 'package:google_mobile_ads/google_mobile_ads.dart';

class ReelsInterstitialAdManager {
  static InterstitialAd? _interstitialAd;
  static bool _isAdLoaded = false;

  // আপনার তৈরি করা ইন্টার্সটিশিয়াল অ্যাড ইউনিট আইডি
  static const String _adUnitId = 'ca-app-pub-3310579844012244/1119523396';

  // অ্যাড লোড করার মেথড
  static void loadAd() {
    InterstitialAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _interstitialAd?.dispose();
          _interstitialAd = ad;
          _isAdLoaded = true;

          // অ্যাড ক্লোজ বা ফেল হলে মেমোরি থেকে ক্লিয়ার করে আবার লোড করার জন্য সেটআপ
          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (InterstitialAd ad) {
              ad.dispose();
              if (_interstitialAd == ad) {
                _interstitialAd = null;
                _isAdLoaded = false;
              }
              loadAd(); // পরবর্তী বারের জন্য নতুন অ্যাড প্রি-লোড করে রাখা
            },
            onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
              ad.dispose();
              if (_interstitialAd == ad) {
                _interstitialAd = null;
                _isAdLoaded = false;
              }
              loadAd();
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          _isAdLoaded = false;
          _interstitialAd = null;
        },
      ),
    );
  }

  // অ্যাড শো করার মেথড
  static void showAd() {
    if (_isAdLoaded && _interstitialAd != null) {
      final adToShow = _interstitialAd!;
      _interstitialAd = null;
      _isAdLoaded = false;
      adToShow.show();
    } else {
      loadAd(); // যদি লোড না থাকে তবে ব্যাকগ্রাউন্ডে লোড কল করে রাখা
    }
  }

  // রিলস থেকে বের হলে লোড থাকা ইন্টার্সটিশিয়াল অ্যাড ডিসপোজ করা
  static void disposeAd() {
    final ad = _interstitialAd;
    _interstitialAd = null;
    _isAdLoaded = false;
    try {
      ad?.dispose();
    } catch (_) {}
  }
}