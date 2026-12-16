import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';
import 'package:pagla_chat/agency_badge.dart';
import 'package:pagla_chat/agency_list_page.dart';
import 'package:pagla_chat/auth_service.dart';
import 'package:pagla_chat/delete_account_service.dart';
import 'package:pagla_chat/help_desk_page.dart';
import 'package:pagla_chat/level_image_config.dart';
import 'package:pagla_chat/privacy_policy_page.dart';
import 'package:pagla_chat/services/crown_benefits_screen.dart';
import 'package:pagla_chat/services/diamond_recharge_view.dart';
import 'package:pagla_chat/services/follow_service.dart';
import 'package:pagla_chat/services/soulmate_detail_page.dart';
import 'package:pagla_chat/team_panel_and_soulmate_section.dart';
import 'package:pagla_chat/user_badge_widget.dart';
import 'package:pagla_chat/user_badges_row.dart';
import 'package:pagla_chat/user_profile_features.dart';
import 'package:pagla_chat/utils/daily_bonus_popup.dart';
import 'package:pagla_chat/vip_benefits_screen.dart';
import 'package:pagla_chat/widgets/active_level_bar.dart';
import 'package:pagla_chat/widgets/app_loading_widgets.dart';
import 'package:pagla_chat/widgets/gift_level_bar.dart';
import 'package:shimmer/shimmer.dart';
// পাথটি আপনার ফোল্ডার অনুযায়ী ঠিক করে নিন
import 'package:firebase_storage/firebase_storage.dart';
// ফাইলের নাম অনুযায়ী
import 'dart:math' as math;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart';
import 'package:pagla_chat/user_list_screen.dart';
import 'chat_screen.dart';
import 'package:pagla_chat/services/database_service.dart';
import 'package:pagla_chat/services/soulmate_service.dart';
import 'package:lottie/lottie.dart';

class ProfilePage extends StatefulWidget {
  final String? userId;

  const ProfilePage({
    super.key,
    this.userId,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final DatabaseService _dbService = DatabaseService();
  // ... বাকি ভেরিয়েবলগুলো এখানে থাকবে

// --- ইন-অ্যাপ পারচেজ (Google Pay) ভেরিয়েবলসমূহ ---
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  bool _isAvailable = false;
  late StreamSubscription<List<PurchaseDetails>> _subscription;

  String sixDigitProfileID = ""; // এটি ক্লাসের শুরুতে ভেরিয়েবল হিসেবে যোগ করুন
  // ক্লাসের একদম উপরে এই ভেরিয়েবলটি যোগ করুন
  String myAuthUID = FirebaseAuth.instance.currentUser?.uid ?? "";
  String mySixDigitUID = ""; // এটি আপনার নিজের ৬ ডিজিটের আইডি
  // এই ভেরিয়েবলগুলো ক্লাসের একদম উপরে (build মেথডের বাইরে) যোগ করুন
  bool hasEntryEffect = false;
  DateTime? entryUntilDate;
  String activeEntryUrl = "";
  bool hasFreeFrame = false;
  String activeFrameUrl = "";
  DateTime? frameUntilDate;
  DateTime? premiumUntilDate;
  String userImageURL = "";
  String userName = "Unfixed";
  String uIDValue = "";
  String gender = "Unfixed";
  int age = 22;
  int diamonds = 200;
  int xp = 0;
  int vipExpiry = 0; // 🔥 এই লাইনটিই মিসিং ছিল, এখন যোগ করে দিলাম
  int followers = 0;
  int following = 0;
  bool isFollowing = false;
  bool hasPremiumCard = false;
  bool isVIP = false;
  DateTime premiumExpiryDate = DateTime.now().add(const Duration(days: 30));
  DateTime lastLevelUpDate = DateTime.now();
  bool isAgent = false; // একদম উপরে যেখানে অন্য ভেরিয়েবল আছে
  int vipLevel = 0; // 🔥 ভিআইপি লেভেলের জন্য এটি যোগ করুন
  String activeSpecialUrl =
      ""; // বর্তমানে কোন স্পেশাল ইফেক্টটি ব্যবহার হচ্ছে তার URL
  bool hasSpecialEffect =
      false; // ইউজার কি কোনো স্পেশাল ইফেক্ট অন করে রেখেছে কি না

  bool isMarried = false;
  String partnerUid = '';
  String marriageDocId = '';

  int totalActiveXp = 0;
  int totalGiftXp = 0;
  bool isFriend = false; // নতুন ভেরিয়েবল
  DateTime? lastClaimTime;
  bool isClaiming = false;
  // আপনার ক্লাসের ভেতরে এই ভেরিয়েবলগুলো থাকবে
  final TextEditingController _bioController = TextEditingController();
  bool _showSaveButton = false;
  String profileWallpaper = ""; // স্টেট ভেরিয়েবল ডিক্লেয়ার করুন
  @override
  void initState() {
    super.initState();
    loadUserData(); // আইডি জেনারেশন বন্ধ, শুধু ডাটা লোড হবে
    _initializeIAP();
    // টাইপ করার সময় শুধু সেভ বাটন দেখানোর জন্য লিসেনার
    _bioController.addListener(() {
      final hasText = _bioController.text.trim().isNotEmpty;
      if (hasText != _showSaveButton) {
        setState(() {
          _showSaveButton = hasText;
        });
      }
    });
  }

  @override
  void dispose() {
    _bioController.dispose(); // ডিসপোজ করতে ভুলবেন না
    if (_isAvailable) {
      _subscription.cancel(); // স্ট্রিম ডিসপোজ করা
    }
    super.dispose();
  }

// --- গুগল পে (In-App Purchase) ইনিশিয়াল এবং লিসেনার লজিক ---
  void _initializeIAP() async {
    final bool available = await _inAppPurchase.isAvailable();
    setState(() {
      _isAvailable = available;
    });

    if (!available) return;

    final Stream<List<PurchaseDetails>> purchaseUpdated =
        _inAppPurchase.purchaseStream;
    _subscription = purchaseUpdated.listen((purchaseDetailsList) {
      _listenToPurchaseUpdated(purchaseDetailsList);
    }, onDone: () {
      _subscription.cancel();
    }, onError: (error) {
      // হ্যান্ডেল এরর
    });
  }

  // পেমেন্ট স্ট্যাটাস ট্র্যাক করার লজিক
  void _listenToPurchaseUpdated(
      List<PurchaseDetails> purchaseDetailsList) async {
    for (var purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        // লোডিং বা প্রসেসিং দেখাতে পারেন
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    "Purchase Failed: ${purchaseDetails.error?.message ?? ''}")),
          );
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
            purchaseDetails.status == PurchaseStatus.restored) {
          // পেমেন্ট সফল হলে ফায়ারবেজে প্রিমিয়াম কার্ড অ্যাক্টিভ করা
          await _activatePremiumCardOnFirebase();
        }

        if (purchaseDetails.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchaseDetails);
        }
      }
    }
  }

  // ফায়ারবেজে ডাটা আপডেট করার ফাংশন
  Future<void> _activatePremiumCardOnFirebase() async {
    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      // টার্গেট ইউজার ডক আইডি (uIDValue বা আপনার ৬ ডিজিটের আইডি)
      String docId = uIDValue.isNotEmpty ? uIDValue : currentUser.uid;
      DateTime newExpiry = DateTime.now().add(const Duration(days: 30));

      await FirebaseFirestore.instance.collection('users').doc(docId).update({
        'hasPremiumCard': true,
        'premiumUntil': Timestamp.fromDate(newExpiry),
      });

      setState(() {
        hasPremiumCard = true;
        premiumUntilDate = newExpiry;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Pagla Premium Card activated successfully! 🎉")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error updating database: $e")),
      );
    }
  }

  // --- লাল দাগ দূর করার জন্য প্রয়োজনীয় _initiatePurchase ফাংশন ---
  Future<void> _initiatePurchase(String productId) async {
    if (!_isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text("Google Play Billing is not available on this device!")),
      );
      return;
    }

    const Set<String> kIds = <String>{'premium_card_2usd'};
    ProductDetailsResponse response =
        await _inAppPurchase.queryProductDetails(kIds);

    if (response.notFoundIDs.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Product not found in Google Play Console!")),
      );
      return;
    }

    final ProductDetails productDetails = response.productDetails.first;
    final PurchaseParam purchaseParam =
        PurchaseParam(productDetails: productDetails);

    // গুগল পে এর মাধ্যমে কনজিউমেবল পারচেজ ফ্লো শুরু করা
    _inAppPurchase.buyConsumable(purchaseParam: purchaseParam);
  }

  Future<void> _claimDailyDiamonds() async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() {
      isClaiming = true;
    });

    try {
      String docId = uIDValue.isNotEmpty ? uIDValue : currentUser.uid;
      DocumentReference userRef =
          FirebaseFirestore.instance.collection('users').doc(docId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        DocumentSnapshot snapshot = await transaction.get(userRef);
        if (!snapshot.exists) throw Exception("User not found!");

        var data = snapshot.data() as Map<String, dynamic>;

        // ডাবল চেক করার জন্য ট্রানজেকশনের ভেতরেও ২৪ ঘণ্টা পার হয়েছে কিনা চেক করা নিরাপদ
        if (data['lastClaimTime'] != null) {
          DateTime lastClaim = (data['lastClaimTime'] as Timestamp).toDate();
          DateTime nextAllowedTime = lastClaim.add(const Duration(hours: 24));
          if (DateTime.now().isBefore(nextAllowedTime)) {
            throw Exception("You already claimed within 24 hours!");
          }
        }

        int currentDiamonds = data['diamonds'] is int
            ? data['diamonds']
            : int.tryParse(data['diamonds'].toString()) ?? 0;
        int newDiamonds = currentDiamonds + 1000;

        transaction.update(userRef, {
          'diamonds': newDiamonds,
          'lastClaimTime': FieldValue.serverTimestamp(),
        });
      });

      // সফলভাবে ক্লেইম হওয়ার পর ইউজারের ডাটা আবার লোড করে লেটেস্ট টাইম ও ডায়মন্ড সিংক্রোনাইজ করা
      loadUserData();

      setState(() {
        isClaiming = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("🎉 Successfully claimed 1,000 Diamonds!")),
        );
      }
    } catch (e) {
      setState(() {
        isClaiming = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  "Failed to claim: ${e.toString().replaceAll("Exception:", "").trim()}")),
        );
      }
    }
  }

  // আইডি জেনারেশন ছাড়া শুধু ডাটা খুঁজে বের করার নিখুঁত লজিক
  void loadUserData() async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    // টার্গেট আইডি নির্ধারণ (অন্যের প্রোফাইল হলে widget.userId, নিজের হলে currentUser.uid)
    String targetId = widget.userId ?? currentUser.uid;

    try {
      DocumentSnapshot? userDoc;
      final collection = FirebaseFirestore.instance.collection('users');

      // ১. যদি অন্যের প্রোফাইল হয় অথবা widget.userId দেওয়া থাকে
      if (widget.userId != null) {
        userDoc = await collection.doc(targetId).get();
      } else {
        // ২. নিজের প্রোফাইল হলে সবচেয়ে নির্ভরযোগ্য কুয়েরিগুলো ধাপে ধাপে চালানো:

        // ক) প্রথমে 'uID' ফিল্ডে ফায়ারবেস UID বা ৬-ডিজিটের আইডি দিয়ে চেক করা
        var queryuIDField = await collection
            .where('uID', isEqualTo: currentUser.uid)
            .limit(1)
            .get();
        if (queryuIDField.docs.isNotEmpty) {
          userDoc = queryuIDField.docs.first;
        }

        // খ) যদি না পাওয়া যায়, তবে 'authUID' ফিল্ড দিয়ে চেক করা
        if (userDoc == null || !userDoc.exists) {
          var queryAuth = await collection
              .where('authUID', isEqualTo: currentUser.uid)
              .limit(1)
              .get();
          if (queryAuth.docs.isNotEmpty) {
            userDoc = queryAuth.docs.first;
          }
        }

        // গ) যদি তাতেও না পাওয়া যায়, তবে 'uid' ফিল্ড দিয়ে চেক করা
        if (userDoc == null || !userDoc.exists) {
          var queryUidField = await collection
              .where('uid', isEqualTo: currentUser.uid)
              .limit(1)
              .get();
          if (queryUidField.docs.isNotEmpty) {
            userDoc = queryUidField.docs.first;
          }
        }

        // ঘ) সর্বশেষ ইমেইল দিয়ে চেক করা
        if ((userDoc == null || !userDoc.exists) && currentUser.email != null) {
          var queryEmail = await collection
              .where('email', isEqualTo: currentUser.email)
              .limit(1)
              .get();
          if (queryEmail.docs.isNotEmpty) {
            userDoc = queryEmail.docs.first;
          }
        }
      }

      // --- ডাটা পাওয়ার পর ভেরিয়েবলে সেট করা ---
      if (userDoc != null && userDoc.exists && mounted) {
        var data = userDoc.data() as Map<String, dynamic>;
        DateTime now = DateTime.now();

        // নিজের আইডি যদি খালি থাকে, তবে রিফ্রেশ করে নেওয়া
        if (widget.userId != null && mySixDigitUID.isEmpty) {
          _refreshMyOwnUID(currentUser);
        }

        setState(() {
          uIDValue = userDoc!.id;
          sixDigitProfileID = data['uID'] ?? userDoc.id;

          // নিজের আইডি সেট করার লজিক (এজেন্সি ও পার্সোনাল উভয় অ্যাকাউন্টের জন্য নিরাপদ)
          if ((userDoc.id == currentUser.uid ||
              data['authUID'] == currentUser.uid ||
              data['uid'] == currentUser.uid ||
              data['uID'] == currentUser.uid)) {
            mySixDigitUID = userDoc.id;
          }

          isAgent = data['isAgent'] == true;
          userName = data['name'] ?? data['userName'] ?? "Pagla User";
          userImageURL = data['profilePic'] ?? "";
          gender = data['gender'] ?? "Unfixed";

          var ageData = data['age'];
          age = (ageData is String)
              ? (int.tryParse(ageData) ?? 22)
              : (ageData ?? 22);

          // নিরাপদ উপায়ে ডায়মন্ড কনভার্ট (এজেন্সি বা পার্সোনাল অ্যাকাউন্টের লেনদেনের জন্য জরুরি)
          var diamondData = data['diamonds'];
          diamonds = (diamondData is String)
              ? (int.tryParse(diamondData) ?? 200)
              : (diamondData ?? 200).toInt();

          // নিরাপদ উপায়ে ভিআইপি এক্সপি কনভার্ট
          var xpData = data['vip_xp'];
          xp = (xpData is String)
              ? (int.tryParse(xpData) ?? 0)
              : (xpData ?? 0).toInt();

          // নিরাপদ উপায়ে ফলোয়ার্স কনভার্ট
          var followersData = data['followers'];
          followers = (followersData is String)
              ? (int.tryParse(followersData) ?? 0)
              : (followersData ?? 0).toInt();

          // নিরাপদ উপায়ে ফলোয়িং কনভার্ট
          var followingData = data['following'];
          following = (followingData is String)
              ? (int.tryParse(followingData) ?? 0)
              : (followingData ?? 0).toInt();

          isVIP = data['isVIP'] ?? false;

          // ১. Premium Card এক্সপায়ারি
          hasPremiumCard = data['hasPremiumCard'] ?? false;
          if (data['premiumUntil'] != null) {
            premiumUntilDate = (data['premiumUntil'] as Timestamp).toDate();
            if (now.isAfter(premiumUntilDate!)) {
              hasPremiumCard = false;
              _clearExpiredData('hasPremiumCard', 'premiumUntil');
            }
          }

          if (data['lastClaimTime'] != null) {
            lastClaimTime = (data['lastClaimTime'] as Timestamp).toDate();
          }

          // ২. Frame ও Special Effect
          activeSpecialUrl = data['activeSpecialUrl'] ?? "";
          hasSpecialEffect = data['hasSpecialEffect'] ?? false;
          hasFreeFrame = data['hasFreeFrame'] ?? false;
          activeFrameUrl = data['activeFrameUrl'] ?? "";
          profileWallpaper = data['profileWallpaper'] ?? "";

          if (data['frameUntil'] != null) {
            frameUntilDate = (data['frameUntil'] as Timestamp).toDate();
            if (now.isAfter(frameUntilDate!)) {
              hasFreeFrame = false;
              activeFrameUrl = "";
              _clearExpiredData('hasFreeFrame', 'frameUntil',
                  extraField: 'activeFrameUrl');
            }
          }

          // ৩. Entry Effect এক্সপায়ারি
          activeEntryUrl = data['activeEntryUrl'] ?? "";
          hasEntryEffect = data['hasEntryEffect'] ?? false;
          if (data['entryUntil'] != null) {
            entryUntilDate = (data['entryUntil'] as Timestamp).toDate();
            if (now.isAfter(entryUntilDate!)) {
              activeEntryUrl = "";
              hasEntryEffect = false;
              _clearExpiredData('hasEntryEffect', 'entryUntil',
                  extraField: 'activeEntryUrl');
            }
          }

          isMarried = data['isMarried'] ?? false;
          partnerUid = data['partnerUid'] ?? '';
          marriageDocId = data['marriageDocId'] ?? '';

          var totalActiveXpData = data['totalActiveXp'];
          totalActiveXp = (totalActiveXpData is String)
              ? (int.tryParse(totalActiveXpData) ?? 0)
              : (totalActiveXpData ?? 0).toInt();

          var totalGiftXpData = data['totalGiftXp'];
          totalGiftXp = (totalGiftXpData is String)
              ? (int.tryParse(totalGiftXpData) ?? 0)
              : (totalGiftXpData ?? 0).toInt();
        });

        _checkInitialStatus();
        _addVisitor();
      }
    } catch (e) {
      // সাইলেন্টলি হ্যান্ডেল করা হয়েছে
    }
  }

  // ২. আলাদা ফাংশন যা শুধু আপনার নিজের আইডি খুঁজে বের করবে
  void _refreshMyOwnUID(User currentUser) async {
    final collection = FirebaseFirestore.instance.collection('users');
    var query = await collection
        .where('authUID', isEqualTo: currentUser.uid)
        .limit(1)
        .get();
    if (query.docs.isNotEmpty) {
      setState(() {
        mySixDigitUID = query.docs.first.id;
      });
    }
  }

  // ৩. ফলো এবং ফ্রেন্ড স্ট্যাটাস চেক করার সম্পূর্ণ সুরক্ষিত লজিক
  void _checkInitialStatus() async {
    // ১. টার্গেট আইডি ভ্যালিডেশন
    String targetId = widget.userId ?? uIDValue;
    if (targetId.isEmpty) {
      // যদি উইজেটে আইডি না থাকে, তবে গ্লোবাল বা অন্য কোনো ভেরিয়েবল থেকে নেওয়ার চেষ্টা
      return;
    }

    // ২. নিজের বিভিন্ন ধরনের আইডি বা কেসগুলো সিকিউর করা (authUID, uID, uid, myId, sixDigitUID, email ইত্যাদি)
    User? currentUser = FirebaseAuth.instance.currentUser;
    String authUID = currentUser?.uid ?? "";
    String email = currentUser?.email ?? "";

    // আপনার প্রজেক্টে যে যে ভেরিয়েবল বা আইডি থাকতে পারে তার একটি কমপ্লিট প্রায়োরিটি লিস্ট
    String resolvedMyId = "";

    if (mySixDigitUID.isNotEmpty) {
      resolvedMyId = mySixDigitUID;
    } else if (uIDValue.isNotEmpty) {
      resolvedMyId = uIDValue;
    } else if (authUID.isNotEmpty) {
      resolvedMyId = authUID;
    }

    // যদি নিজের আইডি এবং টার্গেট আইডি দুটোই পাওয়া যায় তবেই সার্ভিসে চেক করতে পাঠাবে
    if (resolvedMyId.isNotEmpty &&
        targetId.isNotEmpty &&
        resolvedMyId != targetId) {
      try {
        // আপনি তাকে ফলো করেন কিনা চেক
        bool following =
            await FollowService().checkIfFollowing(targetId, resolvedMyId);

        // সেও আপনাকে ফলো করে কিনা (Mutual Friend / Friend স্ট্যাটাসের জন্য) চেক
        bool mutual =
            await FollowService().checkIfMutualFriend(targetId, resolvedMyId);

        if (mounted) {
          setState(() {
            isFollowing = following;
            isFriend =
                mutual; // এখানে ফ্রেন্ড ও ফলোইং স্টেটাস একদম পারফেক্টলি সেট হলো
          });
        }
      } catch (e) {
        // কোনো এরর হ্যান্ডেল করার জন্য
        print("Status Check Error: $e");
      }
    }
  }

  // ৪. ডাটা ফেচ করার ফাংশন
  void _fetchUserData() async {
    if (uIDValue.isEmpty) return;

    try {
      var userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uIDValue)
          .get();

      if (userDoc.exists && mounted) {
        setState(() {
          var fData = userDoc.data()?['followers'];
          followers = (fData is String)
              ? (int.tryParse(fData) ?? 0)
              : (fData ?? 0).toInt();

          var fgData = userDoc.data()?['following'];
          following = (fgData is String)
              ? (int.tryParse(fgData) ?? 0)
              : (fgData ?? 0).toInt();
        });
      }
    } catch (e) {
      // সাইলেন্টলি হ্যান্ডেল করা হয়েছে
    }
  }

  // ৫. ডাটাবেজ থেকে মেয়াদ শেষ হওয়া ডাটা মুছে ফেলার ফাংশন
  void _clearExpiredData(String boolField, String dateField,
      {String? extraField}) async {
    if (uIDValue.isEmpty) return;

    Map<String, dynamic> updateData = {
      boolField: false,
      dateField: FieldValue.delete(),
    };

    if (extraField != null) {
      updateData[extraField] = "";
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uIDValue)
          .update(updateData);
    } catch (e) {
      // সাইলেন্টলি হ্যান্ডেল করা হয়েছে
    }
  }

  Future<void> _saveBio(String docId) async {
    try {
      String newBio = _bioController.text.trim();
      if (newBio.length > 70) {
        newBio = newBio.substring(0, 70);
      }

      await FirebaseFirestore.instance.collection('users').doc(docId).update({
        'bio': newBio,
      });

      setState(() {
        _showSaveButton = false; // সফলভাবে সেভ হলে বাটন লুকিয়ে যাবে
      });

      FocusScope.of(context).unfocus(); // কিবোর্ড বন্ধ করবে

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Bio updated successfully! ✨")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to update bio: $e")),
        );
      }
    }
  }

  // ২০টি রিয়েল অবতার লিস্ট
  final List<String> maleAvatars = [
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(1).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(2).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(3).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(4).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(5).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(6).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(7).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(8).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(9).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(10).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(11).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(12).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(13).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(14).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(15).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(16).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(17).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(18).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(19).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(20).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(21).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(22).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(23).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(24).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/profilepic%20(25).jpg",
    "https://images.pexels.com/photos/2379004/pexels-photo-2379004.jpeg?auto=compress&cs=tinysrgb&w=200&v=1",
    "https://images.pexels.com/photos/2182970/pexels-photo-2182970.jpeg?auto=compress&cs=tinysrgb&w=200&v=2",
    "https://images.pexels.com/photos/1043474/pexels-photo-1043474.jpeg?auto=compress&cs=tinysrgb&w=200&v=3",
    "https://images.pexels.com/photos/91227/pexels-photo-91227.jpeg?auto=compress&cs=tinysrgb&w=200&v=5",
    "https://images.pexels.com/photos/1681010/pexels-photo-1681010.jpeg?auto=compress&cs=tinysrgb&w=200&v=6",
    "https://images.pexels.com/photos/837358/pexels-photo-837358.jpeg?auto=compress&cs=tinysrgb&w=200&v=7",
    "https://images.pexels.com/photos/775358/pexels-photo-775358.jpeg?auto=compress&cs=tinysrgb&w=200&v=8",
    "https://images.pexels.com/photos/1516680/pexels-photo-1516680.jpeg?auto=compress&cs=tinysrgb&w=200&v=9",
    "https://images.pexels.com/photos/1431282/pexels-photo-1431282.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1043471/pexels-photo-1043471.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1559486/pexels-photo-1559486.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1680172/pexels-photo-1680172.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1212984/pexels-photo-1212984.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1516680/pexels-photo-1516680.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/614810/pexels-photo-614810.jpeg?auto=compress&cs=tinysrgb&w=200",
    "https://images.pexels.com/photos/1080213/pexels-photo-1080213.jpeg?auto=compress&cs=tinysrgb&w=200",
  ];
  final List<String> femaleAvatars = [
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(1).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(2).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(3).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(4).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(5).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(6).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(7).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(8).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(9).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(10).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(11).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(12).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(13).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(14).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(15).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(16).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(17).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(18).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(19).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(20).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(21).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(22).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(23).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(24).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(25).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(26).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(27).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(28).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(29).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(30).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(31).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(32).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(33).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(34).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(35).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(36).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(37).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(38).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(39).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(40).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(41).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(42).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(43).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(44).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(45).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(46).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(47).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(48).jpg",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/femalepic%20(49).jpg",
    "https://images.pexels.com/photos/1181686/pexels-photo-1181686.jpeg?auto=compress&cs=tinysrgb&w=200&v=11",
    "https://images.pexels.com/photos/1239291/pexels-photo-1239291.jpeg?auto=compress&cs=tinysrgb&w=200&v=12",
    "https://images.pexels.com/photos/712513/pexels-photo-712513.jpeg?auto=compress&cs=tinysrgb&w=200&v=13",
    "https://images.pexels.com/photos/1181519/pexels-photo-1181519.jpeg?auto=compress&cs=tinysrgb&w=200&v=14",
    "https://images.pexels.com/photos/1130626/pexels-photo-1130626.jpeg?auto=compress&cs=tinysrgb&w=200&v=15",
    "https://images.pexels.com/photos/1587009/pexels-photo-1587009.jpeg?auto=compress&cs=tinysrgb&w=200&v=16",
    "https://images.pexels.com/photos/764529/pexels-photo-764529.jpeg?auto=compress&cs=tinysrgb&w=200&v=17",
    "https://images.pexels.com/photos/1852300/pexels-photo-1852300.jpeg?auto=compress&cs=tinysrgb&w=200&v=18",
    "https://images.pexels.com/photos/718978/pexels-photo-718978.jpeg?auto=compress&cs=tinysrgb&w=200&v=19",
    "https://images.pexels.com/photos/1036622/pexels-photo-1036622.jpeg?auto=compress&cs=tinysrgb&w=200&v=16",
    "https://images.pexels.com/photos/1310522/pexels-photo-1310522.jpeg?auto=compress&cs=tinysrgb&w=200&v=20",
  ];

  final List<String> vipFrames = [
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP1.gif",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP2.gif",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP3.gif",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP4.gif",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP5.gif",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP6.gif",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP7.gif",
    "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP8.gif",
  ];
  // ১. লোকাল অ্যাসেটের বেস পাথ (সব ছবির জন্য কমন)
  final String assetBasePath = "assets/images/vip";

// ২. VIP বেইজ লিংকের ফাংশন (লোকাল অ্যাসেট থেকে লোড হবে)
  String getVipBadge(int level) {
    if (level == 0) return "";

    switch (level) {
      case 1:
        return "$assetBasePath/vip1.webp";
      case 2:
        return "$assetBasePath/vip2.webp";
      case 3:
        return "$assetBasePath/vip3.webp";
      case 4:
        return "$assetBasePath/vip4.webp";
      case 5:
        return "$assetBasePath/vip5.webp";
      case 6:
        return "$assetBasePath/vip6.webp";
      case 7:
        return "$assetBasePath/vip7.webp";
      case 8:
        return "$assetBasePath/vip8.webp";
      default:
        return "";
    }
  }

// ৩. প্রিমিয়াম ব্যাজের জন্য লোকাল অ্যাসেট পাথ
  String get premiumBadgePath => "$assetBasePath/premium.webp";

  // VIP লেভেল ক্যালকুলেশন (মেয়াদসহ)
  int getVipLevel() {
    int currentTime = DateTime.now().millisecondsSinceEpoch;

    // যদি মেয়াদ শেষ হয়ে যায়, তবে VIP ০ (লেভেল নেই)
    if (vipExpiry != 0 && currentTime > vipExpiry) {
      return 0;
    }

    if (xp >= 65000) return 8;
    if (xp >= 60000) return 7;
    if (xp >= 38000) return 6;
    if (xp >= 28000) return 5;
    if (xp >= 18000) return 4;
    if (xp >= 14000) return 3;
    if (xp >= 8000) return 2;
    if (xp >= 3500) return 1;
    return 0;
  }

  void _editName(Map<String, dynamic> userData) {
    TextEditingController _nameController =
        TextEditingController(text: userData['name'] ?? "");

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            // ছবির সাথে মিল রেখে সাইবার-ব্লু এবং ডিপ ডার্ক গ্রেডিয়েন্ট ব্যাকগ্রাউন্ড
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0F2027),
                Color(0xFF203A43),
                Color(0xFF2C5364),
              ],
            ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: Colors.cyanAccent.withOpacity(0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 2,
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Change Name",
                style: TextStyle(
                  color: Colors.cyanAccent,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                maxLength: 13, // সর্বোচ্চ ১৩ ডিজিট/অক্ষরের লিমিট
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.black.withOpacity(0.3),
                  hintText: "Enter your name (max 13 chars)",
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                  counterStyle: const TextStyle(color: Colors.cyanAccent),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(
                        color: Colors.cyanAccent.withOpacity(0.5), width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(
                        color: Colors.cyanAccent,
                        width: 2), // এখানে borderSide যোগ করা হয়েছে
                  ),
                ),
              ),
              const SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Cancel",
                        style: TextStyle(color: Colors.cyanAccent)),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () async {
                      String newName = _nameController.text.trim();
                      if (newName.isNotEmpty) {
                        // ১. ম্যাপ থেকে আইডি খোঁজা
                        String? docId;
                        if (userData['uID'] != null &&
                            userData['uID'].toString().isNotEmpty &&
                            userData['uID'] != "null") {
                          docId = userData['uID'].toString();
                        } else if (userData['uid'] != null &&
                            userData['uid'].toString().isNotEmpty &&
                            userData['uid'] != "null") {
                          docId = userData['uid'].toString();
                        } else if (userData['email'] != null &&
                            userData['email'].toString().isNotEmpty &&
                            userData['email'] != "null") {
                          docId = userData['email'].toString();
                        }

                        // ২. ব্যাকআপ হিসেবে আপনার uIDValue ব্যবহার করা
                        if (docId == null || docId == "null" || docId.isEmpty) {
                          docId = uIDValue;
                        }

                        // ৩. আপডেট লজিক
                        if (docId.isNotEmpty && docId != "null") {
                          try {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(docId)
                                .update({'name': newName});

                            setState(() {
                              userName = newName; // স্ক্রিনে নাম পরিবর্তন হবে
                              if (userData.containsKey('name')) {
                                userData['name'] = newName;
                              }
                            });
                            Navigator.pop(context);
                          } catch (e) {}
                        } else {}
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyanAccent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text("Save",
                        style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAgePicker() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.transparent,
        content: Container(
          height: 320,
          width: double.maxFinite,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1a1a40), Color(0xFF2b0d3f), Color(0xFF0f2027)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.cyanAccent.withOpacity(0.6),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.purpleAccent.withOpacity(0.4),
                blurRadius: 20,
                spreadRadius: 2,
              ),
              BoxShadow(
                color: Colors.cyanAccent.withOpacity(0.3),
                blurRadius: 15,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                "SELECT YOUR AGE",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.cyanAccent,
                  letterSpacing: 1.2,
                ),
              ),
              const Divider(color: Colors.pinkAccent, thickness: 1.5),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: 40,
                  itemBuilder: (context, index) {
                    int calculatedAge = index + 15;
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue.withOpacity(0.2),
                            Colors.purple.withOpacity(0.2),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white24, width: 0.5),
                      ),
                      child: ListTile(
                        title: Text(
                          "$calculatedAge Years",
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () async {
                          // FirebaseAuth-এর uid দিয়ে ডাটাবেজে সঠিক ডকুমেন্ট খুঁজে বের করার জন্য query ব্যবহার করা হলো
                          final authUser = FirebaseAuth.instance.currentUser;
                          if (authUser != null) {
                            var querySnapshot = await FirebaseFirestore.instance
                                .collection('users')
                                .where('authUID', isEqualTo: authUser.uid)
                                .get();

                            if (querySnapshot.docs.isNotEmpty) {
                              String docId = querySnapshot.docs.first.id;
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(docId)
                                  .update({'age': calculatedAge});

                              setState(() => age = calculatedAge);
                            }
                          }
                          Navigator.pop(context);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // গ্রেডিয়েন্ট দেখানোর জন্য
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          // VIP Benefits এর সাথে মিলিয়ে প্রিমিয়াম ব্লু ও পার্পল গ্রেডিয়েন্ট
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF00B4DB), // Bright Cyan Blue
              Color(0xFF0083B0), // Mid Blue tone
              Color(0xFF4A00E0), // Deep Purple gradient match
              Color(0xFF190033), // Rich dark purple-blue base
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withOpacity(0.2),
              blurRadius: 20,
              spreadRadius: 5,
            )
          ],
        ),
        child: Stack(
          children: [
            // ব্যাকগ্রাউন্ডে তারার ঝিকিমিকি
            ...List.generate(
                15,
                (index) => Positioned(
                      top: (index * 50.0) % 300,
                      left: (index * 80.0) % 380,
                      child: Icon(
                        Icons.star,
                        size: index % 3 == 0 ? 12 : 6,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    )),

            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                // ড্র্যাগ হ্যান্ডেল
                Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text("Settings",
                        style: TextStyle(
                            color: Colors.cyanAccent,
                            fontSize: 22,
                            fontWeight: FontWeight.bold))),

                // সেটিংস অপশনগুলো রিয়েলিস্টিক কার্ড ডিজাইন এবং গ্লাস ইফেক্টসহ
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      children: [
                        // ১. বয়স পরিবর্তন (Age change)
                        ListTile(
                            leading: const Icon(Icons.cake,
                                color: Colors.orangeAccent),
                            title: Text("Age change (Now: $age)",
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500)),
                            onTap: () {
                              Navigator.pop(context);
                              _showAgePicker();
                            }),

                        // ২. প্রাইভেসি পলিসি
                        ListTile(
                          leading: const Icon(Icons.security,
                              color: Colors.cyanAccent),
                          title: const Text("Privacy Policy",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500)),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => PrivacyPolicyPage()),
                            );
                          },
                        ),

                        // ৩. হেল্প ডেস্ক (Help Desk)
                        ListTile(
                          leading: const Icon(Icons.support_agent,
                              color: Colors.greenAccent),
                          title: const Text(
                            "Help Desk",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500),
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const HelpDeskPage()),
                            );
                          },
                        ),

                        // ৪. অ্যাকাউন্ট ডিলিট করার বাটন
                        ListTile(
                          leading: const Icon(Icons.delete_forever,
                              color: Colors.purpleAccent),
                          title: const Text(
                            "Delete Account",
                            style: TextStyle(
                              color: Colors.purpleAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            _showDeleteConfirmationDialog(context);
                          },
                        ),

                        // ৫. লগআউট (Logout)
                        ListTile(
                          leading:
                              const Icon(Icons.logout, color: Colors.redAccent),
                          title: const Text(
                            "Logout",
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onTap: () async {
                            await AuthService().signOut();
                            if (context.mounted) {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const LoginScreen()),
                                (route) => false,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _addVisitor() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return;
    }
    if (widget.userId == null) {
      return;
    }

    var myUserQuery = await FirebaseFirestore.instance
        .collection('users')
        .where('authUID', isEqualTo: currentUser.uid)
        .limit(1)
        .get();

    if (myUserQuery.docs.isEmpty) {
      return;
    }

    var myData = myUserQuery.docs.first.data();
    String mySixDigitID = myData['uID'].toString();

    if (mySixDigitID == widget.userId.toString()) {
      return;
    }

    var ownerQuery = await FirebaseFirestore.instance
        .collection('users')
        .where('uID', isEqualTo: widget.userId)
        .limit(1)
        .get();

    if (ownerQuery.docs.isEmpty) {
      return;
    }

    String ownerDocId = ownerQuery.docs.first.id;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerDocId)
          .collection('visitors')
          .doc(mySixDigitID)
          .set({
        'userName': myData['name'] ?? 'User',
        'userImage': myData['profilePic'] ?? '',
        'frameUrl': myData['activeFrameUrl'] ?? '',
        'visitedAt': FieldValue.serverTimestamp(),
        'isSeen': false,
      });
    } catch (e) {
      // ক্যাচ ব্লকের প্রিন্ট রিমুভ করা হয়েছে
    }
  }

  void _showDeleteConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Account?"),
        content: const Text("Are you sure? "),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await DeleteAccountService.requestAccountDeletion(AppData.myID);
              Navigator.pop(context);
              // লগআউট করে দিন
              await AuthService().signOut();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showFreeAvatars() {
    List<String> avatars = (gender == "Male") ? maleAvatars : femaleAvatars;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.lightBlue.shade200,
              Colors.blue.shade50,
              Colors.white,
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [
            BoxShadow(
              color: Colors.blueAccent.withOpacity(0.3),
              blurRadius: 20,
              spreadRadius: 5,
            )
          ],
        ),
        child: Stack(
          children: [
            // প্রিমিয়াম তারার ইফেক্ট
            ...List.generate(
                15,
                (index) => Positioned(
                      top: (index * 35.0) % 300,
                      left: (index * 70.0) % 400,
                      child: Icon(
                        Icons.star,
                        size: index % 3 == 0 ? 12 : 6,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    )),

            Column(
              children: [
                const SizedBox(height: 12),
                // ড্র্যাগ হ্যান্ডেল
                Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 15),
                  child: Text("Free Avatars",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent)),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12),
                    itemCount: avatars.length,
                    itemBuilder: (context, index) => GestureDetector(
                      onTap: () async {
                        try {
                          // ✅ আপনার uIDValue ব্যবহার করে ইউনিক আইডি আপডেট
                          if (uIDValue.isNotEmpty) {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(uIDValue)
                                .update({'profilePic': avatars[index]});

                            if (mounted) {
                              setState(() {
                                userImageURL = avatars[index];
                              });
                            }
                          }
                        } catch (e) {
                          debugPrint("Error: $e");
                        }
                        if (mounted) Navigator.pop(context);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(color: Colors.black12, blurRadius: 4)
                          ],
                        ),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: avatars[index],
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey[800],
                              child: const Center(
                                child: GlowRingLoader(
                                  size: 32,
                                  text: '',
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey[900],
                              child: const Icon(Icons.person,
                                  color: Colors.white54, size: 20),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _pickProfileImage() {
    showModalBottomSheet(
        context: context,
        backgroundColor: Colors
            .transparent, // ব্যাকগ্রাউন্ড ট্রান্সপারেন্ট করে কাস্টম গ্রাডিয়েন্ট ব্যবহার করা হয়েছে
        isScrollControlled: true,
        builder: (context) => Container(
              // আপনার দেওয়া ছবির কালার কম্বিনেশন অনুযায়ী গ্রাডিয়েন্ট ব্যাকগ্রাউন্ড
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF2A1B4E), // ডিপ পার্পল
                    Color(0xFF1A1A2E), // ডার্ক ব্লু-পার্পল
                    Color(0xFF0F172A), // ডিপ ব্লু
                  ],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 15,
                    spreadRadius: 5,
                  )
                ],
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom +
                      60, // নিচের দিকে এক্সট্রা খালি জায়গা রাখার জন্য প্যাডিং বাড়ানো হয়েছে
                  top: 15,
                  left: 15,
                  right: 15,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ড্র্যাগ হ্যান্ডেল
                    Container(
                      width: 45,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white60,
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                    const SizedBox(height: 25),

                    // Real avatar অপশন
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                            color: Colors.blueAccent.withOpacity(0.3)),
                      ),
                      child: ListTile(
                          leading: const Icon(Icons.face,
                              color: Colors.blueAccent, size: 28),
                          title: const Text("Real avatar (Free)",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500)),
                          onTap: () {
                            Navigator.pop(context);
                            _showFreeAvatars();
                          }),
                    ),
                    const SizedBox(height: 15),

                    // Gallery photo avatar অপশন
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                            color: Colors.pinkAccent.withOpacity(0.3)),
                      ),
                      child: ListTile(
                          leading: const Icon(Icons.photo_library,
                              color: Colors.pinkAccent, size: 28),
                          title: const Text("Gallery photo avatar",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500)),
                          onTap: () async {
                            if (hasPremiumCard || getVipLevel() >= 1) {
                              try {
                                final ImagePicker picker = ImagePicker();
                                final XFile? pickedFile =
                                    await picker.pickImage(
                                        source: ImageSource.gallery,
                                        imageQuality: 100);

                                if (pickedFile != null) {
                                  // 🔥 ফরম্যাট ও ভিআইপি ভ্যালিডেশন চেক
                                  String fileExtension = pickedFile.path
                                      .split('.')
                                      .last
                                      .toLowerCase();

                                  // যদি ফাইলটি webp বা gif হয়, তবে অবশ্যই ভিআইপি লেভেল ১ বা তার বেশি হতে হবে
                                  if (fileExtension == 'webp' ||
                                      fileExtension == 'gif') {
                                    if (getVipLevel() < 1) {
                                      if (!mounted) return;
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                              content: Text(
                                                  "WebP and GIF formats are restricted to VIP users only!"),
                                              backgroundColor:
                                                  Colors.redAccent));
                                      return;
                                    }
                                  }

                                  // ছবি কম্প্রেস করে সাইজ ১০০ কেবি বা তার নিচে নিয়ে আসার লজিক
                                  File originalFile = File(pickedFile.path);
                                  File? compressedFile =
                                      await _compressImageToTargetSize(
                                          originalFile);

                                  if (!mounted) return;
                                  Navigator.pop(context);

                                  // কম্প্রেসড ফাইলটি পাস করা হলো (যদি কম্প্রেস ফেইল করে তবে অরিজিনাল ফাইল যাবে)
                                  await _handleProfileUpdate(
                                      compressedFile ?? originalFile);
                                }
                              } catch (e) {}
                            } else {
                              if (!mounted) return;
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          "Premium card or VIP 1 needed for Gallery!"),
                                      backgroundColor: Colors.redAccent));
                            }
                          }),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ));
  }

  Future<File?> _compressImageToTargetSize(File file) async {
    try {
      int originalSizeInBytes = await file.length();
      print(
          "📌 Original Image Size: ${(originalSizeInBytes / 1024).toStringAsFixed(2)} KB");

      final filePath = file.absolute.path;

      // ফাইলের এক্সটেনশন চেক করা (png নাকি jpg/webp)
      bool isPng = filePath.toLowerCase().endsWith('.png');

      // যদি পিএনজি হয় তবে কম্প্রেস না করে সরাসরি রিটার্ন করা ভালো, কারণ কম্প্রেস করলে ট্রান্সপারেন্সি নষ্ট হয়ে যায়
      final targetPath = isPng
          ? filePath.replaceAll('.png', '_compressed.png')
          : filePath.replaceAll(
              RegExp(r'.jp(e)?g', caseSensitive: false), '_compressed.jpg');

      File resultFile = file;
      int quality = 85;
      int width = 600;
      int height = 600;

      for (int i = 0; i < 4; i++) {
        var result = await FlutterImageCompress.compressAndGetFile(
          filePath,
          targetPath,
          quality: isPng
              ? 100
              : quality, // PNG-এর ক্ষেত্রে কোয়ালিটি কমানোর দরকার নেই, ট্রান্সপারেন্সি ঠিক থাকবে
          minWidth: width,
          minHeight: height,
          format: isPng ? CompressFormat.png : CompressFormat.jpeg,
        );

        if (result != null) {
          resultFile = File(result.path);
          int sizeInBytes = await resultFile.length();
          print(
              "🔄 Compression Step ${i + 1}: ${(sizeInBytes / 1024).toStringAsFixed(2)} KB");

          if (sizeInBytes <= 102400) {
            break; // ১০০ কেবির নিচে আসলে লুপ ব্রেক
          }
        }

        if (!isPng) {
          quality = (quality - 15).clamp(10, 90);
        }
        width = (width * 0.8).toInt();
        height = (height * 0.8).toInt();
      }

      return resultFile;
    } catch (e) {
      print("❌ Compression Error: $e");
      return file;
    }
  }

  Future<void> _handleProfileUpdate(File newFile) async {
    // 🔴 [মার্ক করা অংশ]: প্রোফাইল ছবি আপলোড শুরু হওয়ার সময় GlowRingLoader ডায়ালগ দেখানো হচ্ছে
    if (mounted) {
      GlowRingLoader.show(context, text: 'UPLOADING', size: 96);
    }
    // 🔴 [মার্ক করা অংশ শেষ]

    try {
      String targetUID = uIDValue.toString();
      String timestamp = DateTime.now().millisecondsSinceEpoch.toString();

      // ফাইলের অরিজিনাল এক্সটেনশন অনুযায়ী ফাইলের নাম ও কন্টেন্ট টাইপ নির্ধারণ করা
      String extension = newFile.path.split('.').last.toLowerCase();
      String contentType = 'image/jpeg';
      if (extension == 'png') contentType = 'image/png';
      if (extension == 'webp') contentType = 'image/webp';
      if (extension == 'gif') contentType = 'image/gif';

      String fileName = 'profile_$timestamp.$extension';

      Reference storageFolder = FirebaseStorage.instance
          .ref()
          .child('user_profiles')
          .child(targetUID);
      Reference newStorageRef = storageFolder.child(fileName);

      UploadTask uploadTask = newStorageRef.putFile(
          newFile, SettableMetadata(contentType: contentType));
      TaskSnapshot snapshot = await uploadTask;
      String newDownloadUrl = await snapshot.ref.getDownloadURL();

      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('uID', isEqualTo: targetUID)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        String docId = querySnapshot.docs.first.id;
        await FirebaseFirestore.instance.collection('users').doc(docId).update({
          'profilePic': newDownloadUrl,
        });
      } else {
        await FirebaseFirestore.instance.collection('users').add({
          'uID': targetUID,
          'profilePic': newDownloadUrl,
        });
      }

      if (mounted) {
        setState(() {
          userImageURL = newDownloadUrl;
        });
      }

      // পুরানো ছবিগুলো ফায়ারবেজ স্টোরেজ থেকে ডিলিট করা
      final ListResult result = await storageFolder.listAll();
      for (var item in result.items) {
        if (item.name != fileName) {
          await item.delete();
        }
      }

      // 🔴 [মার্ক করা অংশ]: আপলোড শেষ হলে লোডার বন্ধ করা হচ্ছে
      if (mounted) {
        GlowRingLoader.hide(context);
      }
      // 🔴 [মার্ক করা অংশ শেষ]

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Profile updated successfully!"),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      // 🔴 [মার্ক করা অংশ]: এরর হলেও যেন লোডার আটকে না থাকে সেজন্য বন্ধ করা হচ্ছে
      if (mounted) {
        GlowRingLoader.hide(context);
      }
      // 🔴 [মার্ক করা অংশ শেষ]

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Error: ${e.toString()}"),
            backgroundColor: Colors.redAccent));
      }
    }
  }
  void _openDiamondStore([Map<String, dynamic>? userData]) {
    // যদি বাইরে থেকে userData আসে তবে সেটা নিবে, নয়তো লোকাল ভেরিয়েবল নিবে
    Map<String, dynamic> currentData = userData ??
        {
          'diamonds': diamonds,
          'isAgent': isAgent,
          'uID': uIDValue,
          'name': userName,
        };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DiamondStoreView(
        userData: currentData,
        isAgent: isAgent,
      ),
    );
  }

  void _openVisitors() => UserProfileFeatures.openVisitors(context);
  void _openMyPosts() => UserProfileFeatures.openMyPosts(context);
  // প্রোফাইল পেজের ফাংশনটি হবে এরকম:
  // এই নতুন ফাংশনটি আপনার প্রোফাইল পেজে যোগ করুন
  Map<String, dynamic> getCurrentUserData() {
    return {
      'name': userName,
      'uID': sixDigitProfileID,
      'profilePic': userImageURL, // আপনার প্রোফাইল পিকচার ভেরিয়েবলটি এখানে দিন
      'vip_xp': xp, // আপনার প্রোফাইলের XP ভেরিয়েবল
      'isVIP': isVIP,
      'vipLevel': vipLevel,
      // অন্য প্রয়োজনীয় ফিল্ডগুলো এখানে যোগ করতে পারেন
    };
  }

// আপনার বর্তমান _openVIP ফাংশনটিকে এভাবে পরিবর্তন করুন:
  void _openVIP() {
    // ১. বর্তমান ডাটাগুলো একটি ম্যাপে নিয়ে নিন
    Map<String, dynamic> userDataMap = getCurrentUserData();

    // ২. এখন এটি পাস করুন (লাল দাগ আর থাকবে না)
    UserProfileFeatures.openVIP(context, userDataMap);
  }

// এটি আপনার ফাইলে যোগ করুন
  void _openFacebook() async {
    final Uri url =
        Uri.parse('https://www.facebook.com/profile.php?id=61591420921368');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      // এরর হ্যান্ডলিং
    }
  }

  // ১. প্রিমিয়াম স্টোর ওপেন করার ফাংশন
  void _openPremiumStore() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // গ্রেডিয়েন্ট দেখানোর জন্য
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => DefaultTabController(
        length: 5,
        child: Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
            // সেটিংস পেজের সেইম প্রিমিয়াম ব্লু ও পার্পল গ্রেডিয়েন্ট
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF00B4DB), // Bright Cyan Blue
                Color(0xFF0083B0), // Mid Blue tone
                Color(0xFF4A00E0), // Deep Purple gradient match
                Color(0xFF190033), // Rich dark purple-blue base
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: 5,
              )
            ],
          ),
          child: Stack(
            children: [
              // ব্যাকগ্রাউন্ডে তারার ঝিকিমিকি ইফেক্ট
              ...List.generate(
                15,
                (index) => Positioned(
                  top: (index * 50.0) % 450,
                  left: (index * 80.0) % 380,
                  child: Icon(
                    Icons.star,
                    size: index % 3 == 0 ? 12 : 6,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ),

              Column(
                children: [
                  const SizedBox(height: 12),
                  // ড্র্যাগ হ্যান্ডেল
                  Container(
                    width: 45,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.cyanAccent.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  const TabBar(
                    isScrollable: true,
                    indicatorColor: Colors.cyanAccent,
                    labelColor: Colors.cyanAccent,
                    unselectedLabelColor: Colors.white60,
                    labelStyle: TextStyle(fontWeight: FontWeight.bold),
                    tabs: [
                      Tab(text: "Cards"),
                      Tab(text: "Frames"),
                      Tab(text: "Entry"),
                      Tab(text: "Special"),
                      Tab(text: "Wallpapers"),
                    ],
                  ),

                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildStoreCardTab(), // স্টোর কার্ড ট্যাব
                        _buildFrameStoreTab(),
                        _buildEntryStoreTab(),
                        _buildSpecialStoreTab(),
                        _buildWallpaperStoreTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFrameStoreTab() {
    // আপনার এন্ট্রি লিস্টের মতো করেই ফ্রেমের লিস্ট
    final List<Map<String, String>> frameList = [
      {
        "name": "Love Wreath",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/Avtarframenoton/LoveWreathFrames.gif",
        "price": "38000"
      },
      {
        "name": "Fire King",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/Avtarframenoton/FireKingFrames.gif",
        "price": "35000"
      },
      {
        "name": "Royal CrownFrame",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/Avtarframenoton/CrownFrameCollection.gif",
        "price": "28000"
      },
      {
        "name": "Angel Crown Heart",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/Avtarframenoton/AngelicCrownHeart.gif",
        "price": "27000"
      },
      {
        "name": "fire dragon",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/Avtarframenoton/firedragon.gif",
        "price": "27500"
      },
      {
        "name": "Royal Gold 4 Star",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/royal_blue.webp",
        "price": "8000"
      },
      {
        "name": "Royal Gold",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/dolphin_flower.webp",
        "price": "10000"
      },
      {
        "name": "Royal 3 Star",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/lovlybluflawer.webp", // যদি লটি হয়
        "price": "16000"
      },
      {
        "name": "Royal 7",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/dragon_frame.webp", // যদি লটি হয়
        "price": "20000"
      },
      {
        "name": "Royal 11 Star",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/blue_moon.webp", // যদি লটি হয়
        "price": "23000"
      },
      {
        "name": "Royal 7 Star",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/redrose.webp", // যদি লটি হয়
        "price": "25000"
      },
      {
        "name": "Queen Blue",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/cupaleframe.webp", // যদি লটি হয়
        "price": "35500"
      },
      {
        "name": "Queen Blue",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/kingframe.webp", // যদি লটি হয়
        "price": "40500"
      },
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12),
      itemCount: frameList.length,
      itemBuilder: (context, index) {
        var item = frameList[index];
        int itemPrice = int.parse(item['price']!);
        String url = item['url']!;

        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: Colors.amber, width: 2), // ফ্রেমের জন্য গোল্ডেন বর্ডার
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: url.endsWith('.json')
                      ? Lottie.network(
                          url,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.error,
                            size: 40,
                            color: Colors.amber,
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => Container(
                            color: Colors.white10,
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => const Icon(
                            Icons.portrait,
                            size: 40,
                            color: Colors.amber,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(item['name']!,
                  style: const TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
              Text("${item['price']} 💎",
                  style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 35,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    if (diamonds >= itemPrice) {
                      try {
                        DateTime now = DateTime.now();
                        DateTime expiry =
                            now.add(const Duration(days: 15)); // ১৫ দিন মেযাদ

                        WriteBatch batch = FirebaseFirestore.instance.batch();
                        DocumentReference userRef = FirebaseFirestore.instance
                            .collection('users')
                            .doc(uIDValue);

                        // ফ্রেমের জন্য ব্যাকপ্যাক সাব-কালেকশন: 'my_frames'
                        DocumentReference backpackRef =
                            userRef.collection('my_frames').doc(item['name']);

                        // ১. ডায়মন্ড কাটা
                        batch.update(userRef, {
                          'diamonds': FieldValue.increment(-itemPrice),
                        });

                        // ২. ব্যাকপ্যাকে ফ্রেম সেভ করা
                        batch.set(backpackRef, {
                          'name': item['name'],
                          'image_url':
                              url, // আপনার ব্যাকপ্যাক কোডে 'image_url' আছে
                          'expiryDate': Timestamp.fromDate(expiry),
                          'isPicked': true,
                        });

                        await batch.commit();

                        setState(() {
                          diamonds -= itemPrice;
                          activeFrameUrl = url; // সাথে সাথে সেট হয়ে যাবে
                        });

                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              backgroundColor: Colors.green,
                              content:
                                  Text("Frame Bought & Added to Backpack!")),
                        );
                      } catch (e) {}
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            backgroundColor: Colors.redAccent,
                            content: Text("Not enough diamonds!")),
                      );
                    }
                  },
                  child: const Text("BUY",
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEntryStoreTab() {
    final List<Map<String, String>> entryList = [
      {
        "name": "Royal Entry 1",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/9994c4424e1097e9ff6c21d70b37b97ac341dd9c/entry%20(1).json",
        "price": "7000"
      },
      {
        "name": "Royal Entry 2",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(2).json",
        "price": "8000"
      },
      {
        "name": "Royal Entry 3",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(3).json",
        "price": "8000"
      },
      {
        "name": "Royal Entry 4",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(4).json",
        "price": "8000"
      },
      {
        "name": "Royal Entry 5",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(5).json",
        "price": "5000"
      },
      {
        "name": "Royal Entry 6",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(6).json",
        "price": "16000"
      },
      {
        "name": "Royal Entry 7",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(7).json",
        "price": "18000"
      },
      {
        "name": "Royal Entry 8",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(8).json",
        "price": "15000"
      },
      {
        "name": "Royal Entry 9",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(9).json",
        "price": "20000"
      },
      {
        "name": "Royal Entry 10",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(10).json",
        "price": "4000"
      },
      {
        "name": "Royal Entry 11",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(11).json",
        "price": "9000"
      },
      {
        "name": "Royal Entry 12",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(12).json",
        "price": "8000"
      },
      {
        "name": "Royal Entry 13",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(13).json",
        "price": "9000"
      },
      {
        "name": "Royal Entry 14",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(14).json",
        "price": "11000"
      },
      {
        "name": "Royal Entry 15",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(15).json",
        "price": "13000"
      },
      {
        "name": "RoyalEntry 16",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/entry%20(15).json",
        "price": "13000"
      },

      // নিচে ভিডিও এন্ট্রি (যেগুলোতে thumb দেওয়া আছে)
      {
        "name": "royalcar",
        "thumb":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1789989712700Th.jpg",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1789989712700.mp4",
        "price": "20000"
      },
      {
        "name": "royaltigar",
        "thumb":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1789992421091Th.jpg",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1789992421091.mp4",
        "price": "84000"
      },
      {
        "name": "royalDolphin",
        "thumb":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1790051784471Th.jpg",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1790051784471.mp4",
        "price": "210000"
      },
      {
        "name": "golddragon",
        "thumb":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1790052357253Th.jpg",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1790052357253.mp4",
        "price": "80000"
      },
      {
        "name": "kingqwinentry",
        "thumb":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1790266052402Th.jpg",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/1790266052402.mp4",
        "price": "90000"
      },
      {
        "name": "ballukentry",
        "thumb":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/2026092245Th.jpg",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/2026092245.mp4",
        "price": "250000"
      },
      {
        "name": "Dragonfir",
        "thumb":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/20260922Th.jpg",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/20260922.mp4",
        "price": "75000"
      },
      {
        "name": "fararientry",
        "thumb":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/2026092232Th.jpg",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newvediogift/2026092232.mp4",
        "price": "85000"
      },
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12),
      itemCount: entryList.length,
      itemBuilder: (context, index) {
        var item = entryList[index];
        int itemPrice = int.parse(item['price']!);

        // চেক করা হচ্ছে এটি ভিডিও এন্ট্রি নাকি লটি ফাইল
        bool isVideoEntry = item.containsKey('thumb') && item['thumb'] != null;
        String? thumbUrl = item['thumb'];
        String entryUrl = item['url']!; // লটি বা ভিডিওর মূল লিংক

        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.cyan, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: Column(
            children: [
              // প্রিভিউ সেকশন: ভিডিও হলে থাম্বনেইল, লটি ফাইল হলে Lottie.network দিয়ে সরাসরি অ্যানিমেশন দেখাবে
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: isVideoEntry
                      ? CachedNetworkImage(
                          imageUrl: thumbUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.white10,
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: Colors.cyan,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => const Icon(
                            Icons.videocam,
                            size: 40,
                            color: Colors.cyan,
                          ),
                        )
                      : Lottie.network(
                          entryUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(
                                Icons.error_outline,
                                size: 40,
                                color: Colors.redAccent,
                              ),
                            );
                          },
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(item['name']!,
                  style: const TextStyle(
                      color: Colors.blueAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
              Text("${item['price']} 💎",
                  style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 35,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    if (diamonds >= itemPrice) {
                      try {
                        DateTime now = DateTime.now();
                        DateTime expiry = now.add(const Duration(days: 15));

                        WriteBatch batch = FirebaseFirestore.instance.batch();
                        DocumentReference userRef = FirebaseFirestore.instance
                            .collection('users')
                            .doc(uIDValue);

                        DocumentReference backpackRef =
                            userRef.collection('myEntries').doc(item['name']);

                        // ১. ডায়মন্ড আপডেট
                        batch.update(userRef, {
                          'diamonds': FieldValue.increment(-itemPrice),
                        });

                        // ২. ব্যাকপ্যাকে মূল লিংক (লটি বা ভিডিও লিংক) সেভ করা হলো
                        batch.set(backpackRef, {
                          'name': item['name'],
                          'url': entryUrl,
                          'expiryDate': Timestamp.fromDate(expiry),
                          'isPicked': true,
                        });

                        await batch.commit();

                        setState(() {
                          diamonds -= itemPrice;
                          activeEntryUrl = entryUrl;
                        });

                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              backgroundColor: Colors.green,
                              content: Text(
                                  "Successfully Bought & Added to Backpack!")),
                        );
                      } catch (e) {
                        // Error handling
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            backgroundColor: Colors.redAccent,
                            content: Text("Not enough diamonds!")),
                      );
                    }
                  },
                  child: const Text("BUY",
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWallpaperStoreTab() {
    final List<Map<String, String>> wallpaperList = [
      {
        "name": "Neon Wallpaper 1",
        "url": "assets/images/wallpaper-1.webp",
        "price": "20500"
      },
      {
        'name': 'blue_soft_stage',
        'url': 'assets/images/blue_soft_stage.webp',
        'price': "7000"
      },
       {
        'name': 'velvet_star_stage',
        'url': 'assets/images/velvet_star_stage.webp',
        'price': "6000"
      },
      {
        'name': 'paglachat_voice',
        'url': 'assets/images/paglachat_voice.webp',
        'price': "6500"
      },
      {
        "name": "nightking",
        'url': 'assets/images/homewallpepar.webp',
        'price': "15000"
      },
      {
        'name': 'dreemking',
        'url': 'assets/images/roomlistnew.webp',
        'price': "25000"
      },
      {
        'name': 'dreem cuple',
        'url': 'assets/images/arvi1.jpg',
        'price': "6000"
      },
      {'name': 'dreem hush', 'url': 'assets/images/arvi2.jpg', 'price': "8000"},
      {'name': 'dreem yan', 'url': 'assets/images/arvi3.jpg', 'price': "4000"},
      {'name': 'dreem san', 'url': 'assets/images/arvi4.jpg', 'price': "6000"},
      {'name': 'dreem kal', 'url': 'assets/images/arvi5.jpg', 'price': "7000"},
      {'name': 'dreem jino', 'url': 'assets/images/arvi6.jpg', 'price': "8000"},
      {'name': 'dreem pino', 'url': 'assets/images/arvi7.jpg', 'price': "7500"},
      {
        'name': 'dreem latani',
        'url': 'assets/images/arvi8.jpg',
        'price': "9000"
      },
      {
        'name': 'dreemrose',
        'url': 'assets/images/roomlistwallpaper.webp',
        'price': "28000"
      },
      {
        "name": "Neon Wallpaper 2",
        "url": "assets/images/wallpaper-2.webp",
        "price": "16000"
      },
      {
        "name": "Neon Wallpaper 3",
        "url": "assets/images/wallpaper-3.webp",
        "price": "5000"
      },
      {
        "name": 'Sher Queen',
        'url': 'assets/images/shherqwin.webp',
        'price': "120000"
      },
      {
        "name": 'Royal Queen',
        'url': 'assets/images/royalqwin.webp',
        'price': "130000"
      },
      {
        "name": 'Romantic Love',
        'url': 'assets/images/romanticlove.webp',
        'price': "110000"
      },
      {
        "name": 'Romantic',
        'url': 'assets/images/romantic.webp',
        'price': "85000"
      },
      {
        "name": 'King & Queen Wallpaper',
        'url': 'assets/images/kingweenwallpepar.webp',
        'price': "95000"
      },
      {
        "name": 'King Royal',
        'url': 'assets/images/kingroyal.webp',
        'price': "90000"
      },
      {
        "name": 'King & Queen Love',
        'url': 'assets/images/kingqwinlove.webp',
        'price': "100000"
      },
      {"name": 'King', 'url': 'assets/images/king.webp', 'price': "76000"},
      {
        "name": 'Couple Wallpaper',
        'url': 'assets/images/cuplewallpepar.webp',
        'price': "75000"
      },
      {
        "name": 'Blue Queen',
        'url': 'assets/images/bluqwen.webp',
        'price': "88000"
      },
      {
        "name": 'fire Queen',
        'url': 'assets/images/dealer_bg.webp',
        'price': "308000"
      },
      {
        "name": 'fire Queen',
        'url': 'assets/images/game_bg.webp',
        'price': "208000"
      },
      {
        "name": 'Gold Queen',
        'url': 'assets/images/gold_qween.webp',
        'price': "308000"
      },
      {
        "name": 'sulmate',
        'url': 'assets/images/sulmate.webp',
        'price': "208000"
      },
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12),
      itemCount: wallpaperList.length,
      itemBuilder: (context, index) {
        var item = wallpaperList[index];
        int itemPrice = int.parse(item['price']!);
        String assetPath = item['url']!;

        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.cyan, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    assetPath,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.wallpaper,
                      size: 40,
                      color: Colors.cyan,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(item['name']!,
                  style: const TextStyle(
                      color: Colors.blueAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
              Text("${item['price']} 💎",
                  style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 35,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    if (diamonds >= itemPrice) {
                      try {
                        DateTime now = DateTime.now();
                        DateTime expiry = now.add(const Duration(days: 15));

                        WriteBatch batch = FirebaseFirestore.instance.batch();
                        DocumentReference userRef = FirebaseFirestore.instance
                            .collection('users')
                            .doc(uIDValue);

                        // ব্যাকপ্যাকে সাব-কালেকশন হিসেবে ওয়ালপেপার সেভ করার জন্য
                        DocumentReference backpackRef = userRef
                            .collection('myWallpapers')
                            .doc(item['name']);

                        // ১. ডায়মন্ড কাটা
                        batch.update(userRef, {
                          'diamonds': FieldValue.increment(-itemPrice),
                        });

                        // ২. ব্যাকপ্যাকে ওয়ালপেপার যোগ করা (লোকাল অ্যাসেট পাথ সহ)
                        batch.set(backpackRef, {
                          'name': item['name'],
                          'url': assetPath,
                          'expiryDate': Timestamp.fromDate(expiry),
                          'isPicked': true,
                        });

                        await batch.commit();

                        setState(() {
                          diamonds -= itemPrice;
                          profileWallpaper =
                              assetPath; // কেনার সাথে সাথে ব্যাকগ্রাউন্ডে সেট হয়ে যাবে
                        });

                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              backgroundColor: Colors.green,
                              content: Text("Wallpaper Bought & Added!")),
                        );
                      } catch (e) {}
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            backgroundColor: Colors.redAccent,
                            content: Text("Not enough diamonds!")),
                      );
                    }
                  },
                  child: const Text("BUY",
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSpecialStoreTab() {
    final List<Map<String, String>> specialList = [
      {
        "name": "musicframe",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/pageframe/Profile_Frame.json",
        "price": "15000",
        "type": "Profile Page"
      },
      {
        "name": "Full Page Love",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(1).png",
        "price": "20000",
        "type": "Profile Page"
      },
      {
        "name": "Lovly frame",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(2).png",
        "price": "22000",
        "type": "Profile Page"
      },
      {
        "name": "frame blu",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(3).png",
        "price": "23000",
        "type": "Profile Page"
      },
      {
        "name": "red love",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(3).png",
        "price": "25000",
        "type": "Profile Page"
      },
      {
        "name": "lovly frame",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(4).png",
        "price": "26000",
        "type": "Profile Page"
      },
      {
        "name": "super frame",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(5).png",
        "price": "27000",
        "type": "Profile Page"
      },
      {
        "name": "nion love",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(6).png",
        "price": "28000",
        "type": "Profile Page"
      },
      {
        "name": "jum love",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(7).png",
        "price": "29000",
        "type": "Profile Page"
      },
      {
        "name": "parpale love",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(8).png",
        "price": "30000",
        "type": "Profile Page"
      },
      {
        "name": "my frame f",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/pageframe/page%20frame%20(9).png",
        "price": "31000",
        "type": "Profile Page"
      },
      {
        "name": "parpul",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/pageframe/framing.json",
        "price": "31000",
        "type": "Profile Page"
      },
      {
        "name": "parpul2",
        "url":
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/pageframe/glowing-star.json",
        "price": "300",
        "type": "Profile Page"
      },
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12),
      itemCount: specialList.length,
      itemBuilder: (context, index) {
        var item = specialList[index];
        int itemPrice = int.parse(item['price']!);
        String url = item['url']!;

        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.purpleAccent, width: 2),
            boxShadow: [const BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: Column(
            children: [
              // ইমেজ বা লটি হ্যান্ডলিং অংশটুকু এভাবে লিখুন
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: url.toLowerCase().contains('.json')
                      ? LottieBuilder.network(
                          url,
                          fit: BoxFit.contain,
                          animate: true,
                          repeat: true,
                          onLoaded: (composition) {
                            print("Lottie Loaded Successfully: $url");
                          },
                          errorBuilder: (context, error, stackTrace) {
                            print("Lottie Error: $error | URL: $url");
                            return const Icon(Icons.error_outline,
                                color: Colors.red);
                          },
                        )
                      : CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => Container(
                            color: Colors.white10,
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => const Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(item['name']!,
                  style: const TextStyle(
                      color: Colors.purple,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
              Text(item['type']!,
                  style: const TextStyle(color: Colors.grey, fontSize: 10)),
              Text("${item['price']} 💎",
                  style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),

              // কিনুন বাটন
              SizedBox(
                width: double.infinity,
                height: 35,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purpleAccent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    int currentDiamonds = 0;
                    try {
                      currentDiamonds = int.parse(diamonds.toString());
                    } catch (e) {
                      currentDiamonds = 0;
                    }

                    if (currentDiamonds >= itemPrice) {
                      try {
                        DateTime expiry =
                            DateTime.now().add(const Duration(days: 30));
                        WriteBatch batch = FirebaseFirestore.instance.batch();
                        DocumentReference userRef = FirebaseFirestore.instance
                            .collection('users')
                            .doc(uIDValue);
                        DocumentReference backpackRef =
                            userRef.collection('my_special').doc(item['name']);

                        batch.update(userRef,
                            {'diamonds': FieldValue.increment(-itemPrice)});
                        batch.set(backpackRef, {
                          'name': item['name'],
                          'image_url': url,
                          'type': item['type'],
                          'expiryDate': Timestamp.fromDate(expiry),
                          'isPicked': true,
                        });

                        await batch.commit();
                        setState(() {
                          diamonds = currentDiamonds - itemPrice;
                        });

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text("অভিনন্দন! আইটেমটি কেনা হয়েছে।")));
                        }
                      } catch (e) {
                        print("Purchase Error: $e");
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                            content: Text(
                                "কিছু একটা সমস্যা হয়েছে! পরে চেষ্টা করুন।")));
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text("আপনার যথেষ্ট ডায়মন্ড নেই!"),
                        backgroundColor: Colors.redAccent,
                      ));
                    }
                  },
                  child: const Text("BUY",
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ২. ব্যাকপ্যাক ওপেন করার ফাংশন
  void _openBackpack() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor:
          Colors.transparent, // গ্রেডিয়েন্ট দেখানোর জন্য স্বচ্ছ রাখা হয়েছে
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => DefaultTabController(
        length: 5,
        child: Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
            // সেটিংসের মতো সেইম প্রিমিয়াম ব্লু ও পার্পল গ্রেডিয়েন্ট
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF00B4DB), // Bright Cyan Blue
                Color(0xFF0083B0), // Mid Blue tone
                Color(0xFF4A00E0), // Deep Purple gradient match
                Color(0xFF190033), // Rich dark purple-blue base
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: 5,
              )
            ],
          ),
          child: Stack(
            children: [
              // ব্যাকগ্রাউন্ডে তারার ঝিকিমিকি ইফেক্ট
              ...List.generate(
                  15,
                  (index) => Positioned(
                        top: (index * 50.0) % 300,
                        left: (index * 80.0) % 380,
                        child: Icon(
                          Icons.star,
                          size: index % 3 == 0 ? 12 : 6,
                          color: Colors.white.withOpacity(0.7),
                        ),
                      )),

              Column(
                children: [
                  const SizedBox(height: 12),
                  // ড্র্যাগ হ্যান্ডেল
                  Container(
                    width: 45,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.cyanAccent.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // ট্যাব বার ডিজাইন
                  TabBar(
                    isScrollable: true,
                    indicatorColor:
                        Colors.amber, // প্রিমিয়াম লুকের জন্য অ্যাম্বার কালার
                    labelColor: Colors.cyanAccent,
                    unselectedLabelColor: Colors.white60,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                    tabs: const [
                      Tab(text: "My Cards"),
                      Tab(text: "My Frames"),
                      Tab(text: "Entry Effects"),
                      Tab(text: "My Special"),
                      Tab(text: "Wallpapers"),
                    ],
                  ),

                  // ট্যাব কন্টেন্ট
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildMyCardsTab(),
                        _buildMyFramesTab(),
                        _buildMyEntriesTab(),
                        _buildMySpecialTab(),
                        _buildMyWallpapersTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ৩. স্টোর কার্ড কেনার ট্যাব (uIDValue ব্যবহার করা হয়েছে)
  Widget _buildStoreCardTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 10)
              ],
            ),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: CachedNetworkImage(
                    imageUrl:
                        "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/premiumcard.png",
                    height: 160,
                    width: 240,
                    fit: BoxFit.contain,
                    placeholder: (context, url) => Container(
                      height: 160,
                      width: 240,
                      color: Colors.white10,
                      child: const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 160,
                      width: 240,
                      color: Colors.grey[900],
                      child: const Icon(Icons.broken_image,
                          color: Colors.grey, size: 40),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  "Pagla Premium Card",
                  style: TextStyle(
                      color: Colors.blueAccent,
                      fontSize: 20,
                      fontWeight: FontWeight.bold),
                ),
                const Text(
                  "🎁 Bonus: Premium Frame (10 Days Free!)\n💎 Daily 1,000 Diamonds Back for 1 Month!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.4), // লাইন দুটির মাঝের দূরত্ব ঠিক রাখার জন্য
                ),
                const SizedBox(height: 8),
                const Text(
                  "Price: \$2.00 (Google Pay) OR 30K Agency Recharge 💎",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 14,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                // অপশন ১: Google Pay বাটন ($2 ডলার)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      elevation: 5,
                    ),
                    icon: const Icon(Icons.payment),
                    onPressed: () async {
                      // এখানে আপনার গুগল পে / ইন-অ্যাপ পারচেজ প্রোডাক্ট আইডি দিন (যেমন: 'premium_card_2usd')
                      await _initiatePurchase('premium_card_2usd');
                    },
                    label: const Text("BUY WITH GOOGLE PAY (\$2)",
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),

                // অপশন ২: Agency Recharge প্যানেল দেখানোর বাটন
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      elevation: 5,
                    ),
                    icon: const Icon(Icons.storefront),
                    onPressed: () {
                      // এজেন্সি লিস্ট পেজে নিয়ে যাবে যেখান থেকে ৩০ হাজার বা তার বেশি রিচার্জ চেক করা যাবে
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AgencyListPage(),
                        ),
                      );
                    },
                    label: const Text("BUY VIA AGENCY ",
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildMyCardsTab() {
    if (!hasPremiumCard) {
      return const Center(
          child:
              Text("No Cards Found", style: TextStyle(color: Colors.white54)));
    }

    // ২৪ ঘণ্টা পার হয়েছে কিনা নিখুঁতভাবে চেক করা
    bool canClaimNow = true;
    String countdownText = "";

    if (lastClaimTime != null) {
      DateTime nextClaimTime = lastClaimTime!.add(const Duration(hours: 24));
      if (DateTime.now().isBefore(nextClaimTime)) {
        canClaimNow = false;
        Duration remaining = nextClaimTime.difference(DateTime.now());

        int hours = remaining.inHours;
        int minutes = remaining.inMinutes % 60;
        int seconds = remaining.inSeconds % 60;

        countdownText = "Available in ${hours}h ${minutes}m ${seconds}s";
      }
    }

    return ListView(
      padding: const EdgeInsets.all(15),
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white24),
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            leading: CachedNetworkImage(
              imageUrl:
                  "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/refs/heads/main/premiumcard.png",
              width: 50,
              fit: BoxFit.contain,
              placeholder: (context, url) => const SizedBox(
                width: 30,
                height: 30,
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: Colors.white70,
                  ),
                ),
              ),
              errorWidget: (context, url, error) => const Icon(
                Icons.broken_image,
                color: Colors.grey,
                size: 30,
              ),
            ),
            title: const Text("Pagla Premium Card",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                    "Expires: ${premiumUntilDate?.toLocal().toString().split(' ')[0] ?? ''}",
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                    canClaimNow
                        ? "🎁 Daily 1,000 Diamonds Ready!"
                        : "⏳ $countdownText",
                    style: TextStyle(
                        color: canClaimNow
                            ? Colors.greenAccent
                            : Colors.orangeAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ],
            ),
            trailing: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    canClaimNow ? Colors.green : Colors.grey.shade800,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
              // ২৪ ঘণ্টা না হলে বাটন সম্পূর্ণ ডিজেবল (null) থাকবে, ফলে ইউজার বারবার ক্লিক করতে পারবে না
              onPressed: (canClaimNow && !isClaiming)
                  ? () => _claimDailyDiamonds()
                  : null,
              child: isClaiming
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(canClaimNow ? "GET 1K" : "CLAIMED",
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMyEntriesTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uIDValue)
          .collection('myEntries')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        var myEntries = snapshot.data!.docs;
        if (myEntries.isEmpty) {
          return const Center(
            child: Text("No Have Any Efect",
                style: TextStyle(color: Colors.blueGrey, fontSize: 16)),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.75, // কার্ডের সাইজ ঠিক রাখার জন্য
              crossAxisSpacing: 10,
              mainAxisSpacing: 10),
          itemCount: myEntries.length,
          itemBuilder: (context, index) {
            var data = myEntries[index].data() as Map<String, dynamic>;
            String url = data['url'] ?? "";
            String name = data['name'] ?? "Unknown";
            bool isPicked = activeEntryUrl == url;

            // এক্সপেয়ারি টাইম ক্যালকুলেশন
            Timestamp? expiryTimestamp = data['expiryDate'] as Timestamp?;
            DateTime expiryDate = expiryTimestamp?.toDate() ?? DateTime.now();
            Duration remaining = expiryDate.difference(DateTime.now());

            // সময় দেখানোর লজিক (দিন বা ঘণ্টা)
            String timeText = remaining.inDays > 0
                ? "${remaining.inDays} days left"
                : "${remaining.inHours} hours left";

            return Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                    color:
                        isPicked ? Colors.orangeAccent : Colors.blue.shade100,
                    width: 2),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // এন্ট্রি প্রিভিউ (Lottie/Image)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: url.endsWith('.json')
                          ? Lottie.network(
                              url,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(
                                Icons.error_outline,
                                color: Colors.red,
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: url,
                              fit: BoxFit.contain,
                              placeholder: (context, url) => Container(
                                color: Colors.white10,
                                child: const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => const Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            ),
                    ),
                  ),
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),

                  // এক্সপেয়ারি ওয়ার্নিং
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(timeText,
                        style: TextStyle(
                            color: remaining.inDays < 2
                                ? Colors.red
                                : Colors.blueGrey,
                            fontSize: 10,
                            fontWeight: FontWeight.w500)),
                  ),

                  // Pick/Unpick বাটন
                  Padding(
                    padding:
                        const EdgeInsets.only(bottom: 10, left: 8, right: 8),
                    child: SizedBox(
                      width: double.infinity,
                      height: 30,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isPicked ? Colors.redAccent : Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          String newUrl = isPicked ? "" : url;
                          bool newStatus = !isPicked;

                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(uIDValue)
                              .update({
                            'activeEntryUrl': newUrl,
                            'hasEntryEffect': newStatus,
                          });

                          setState(() {
                            activeEntryUrl = newUrl;
                            hasEntryEffect = newStatus;
                          });
                        },
                        child: Text(isPicked ? "Unpick" : "Pick",
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMyWallpapersTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uIDValue)
          .collection('myWallpapers')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        var myWallpapers = snapshot.data!.docs;
        if (myWallpapers.isEmpty) {
          return const Center(
            child: Text("no items",
                style: TextStyle(color: Colors.blueGrey, fontSize: 16)),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.75,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10),
          itemCount: myWallpapers.length,
          itemBuilder: (context, index) {
            var data = myWallpapers[index].data() as Map<String, dynamic>;
            String url = data['url'] ?? "";
            String name = data['name'] ?? "Unknown";
            bool isPicked =
                profileWallpaper == url; // বর্তমানে সেট করা থাকলে পিক দেখাবে

            Timestamp? expiryTimestamp = data['expiryDate'] as Timestamp?;
            DateTime expiryDate = expiryTimestamp?.toDate() ?? DateTime.now();
            Duration remaining = expiryDate.difference(DateTime.now());

            String timeText = remaining.inDays > 0
                ? "${remaining.inDays} days left"
                : "${remaining.inHours} hours left";

            return Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                    color:
                        isPicked ? Colors.orangeAccent : Colors.blue.shade100,
                    width: 2),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 5)
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: url.startsWith('http')
                            ? CachedNetworkImage(
                                imageUrl: url,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  color: Colors.white10,
                                  child: const Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.5,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) =>
                                    const Icon(
                                  Icons.broken_image,
                                  color: Colors.grey,
                                ),
                              )
                            : Image.asset(
                                url,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                  Icons.broken_image,
                                  color: Colors.grey,
                                ),
                              ),
                      ),
                    ),
                  ),
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(timeText,
                        style: TextStyle(
                            color: remaining.inDays < 2
                                ? Colors.red
                                : Colors.blueGrey,
                            fontSize: 10,
                            fontWeight: FontWeight.w500)),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.only(bottom: 10, left: 8, right: 8),
                    child: SizedBox(
                      width: double.infinity,
                      height: 30,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isPicked ? Colors.redAccent : Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          String newUrl = isPicked ? "" : url;

                          // ফায়ারস্টোরে প্রোফাইল ওয়ালপেপার আপডেট
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(uIDValue)
                              .update({
                            'profileWallpaper': newUrl,
                          });

                          setState(() {
                            profileWallpaper = newUrl;
                          });
                        },
                        child: Text(isPicked ? "Unpick" : "Pick",
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMySpecialTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uIDValue)
          .collection('my_special')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        var mySpecialItems = snapshot.data!.docs;
        if (mySpecialItems.isEmpty) {
          return const Center(
            child: Text("No have any special",
                style: TextStyle(color: Colors.blueGrey, fontSize: 16)),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.70,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10),
          itemCount: mySpecialItems.length,
          itemBuilder: (context, index) {
            var data = mySpecialItems[index].data() as Map<String, dynamic>;
            String url = data['image_url'] ?? "";
            String name = data['name'] ?? "Special Item";
            String type = data['type'] ?? "Effect";

            bool isPicked = (activeSpecialUrl == url);

            Timestamp? expiryTimestamp = data['expiryDate'] as Timestamp?;
            DateTime expiryDate = expiryTimestamp?.toDate() ?? DateTime.now();
            Duration remaining = expiryDate.difference(DateTime.now());

            String timeText = remaining.inDays > 0
                ? "${remaining.inDays} days left"
                : "${remaining.inHours} hours left";

            return Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                    color:
                        isPicked ? Colors.purpleAccent : Colors.purple.shade50,
                    width: 2),
                boxShadow: [
                  const BoxShadow(color: Colors.black12, blurRadius: 5)
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // একই লজিক এখানেও ব্যবহার করুন
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: url.toLowerCase().contains('.json')
                          ? LottieBuilder.network(
                              url,
                              fit: BoxFit.contain,
                              animate: true,
                              repeat: true,
                              onLoaded: (composition) {},
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(Icons.error_outline,
                                    color: Colors.red);
                              },
                            )
                          : CachedNetworkImage(
                              imageUrl: url,
                              fit: BoxFit.contain,
                              placeholder: (context, url) => Container(
                                color: Colors.white10,
                                child: const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => const Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            ),
                    ),
                  ),
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.purple)),
                  Text(type,
                      style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(timeText,
                        style: TextStyle(
                            color: remaining.inDays < 2
                                ? Colors.red
                                : Colors.blueGrey,
                            fontSize: 10,
                            fontWeight: FontWeight.w500)),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.only(bottom: 10, left: 8, right: 8),
                    child: SizedBox(
                      width: double.infinity,
                      height: 30,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isPicked ? Colors.redAccent : Colors.purpleAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          String newUrl = isPicked ? "" : url;
                          bool newStatus = !isPicked;
                          String newName = isPicked ? "" : name;

                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(uIDValue)
                              .update({
                            'activeSpecialUrl': newUrl,
                            'hasSpecialEffect': newStatus,
                            'activeSpecialName': newName,
                          });

                          QuerySnapshot marriageQuery = await FirebaseFirestore
                              .instance
                              .collection('marriages')
                              .where('myAuthUID', isEqualTo: uIDValue)
                              .limit(1)
                              .get();

                          if (marriageQuery.docs.isEmpty) {
                            marriageQuery = await FirebaseFirestore.instance
                                .collection('marriages')
                                .where('partnerAuthUID', isEqualTo: uIDValue)
                                .limit(1)
                                .get();
                          }

                          if (marriageQuery.docs.isNotEmpty) {
                            String marriageDocId = marriageQuery.docs.first.id;
                            await FirebaseFirestore.instance
                                .collection('marriages')
                                .doc(marriageDocId)
                                .update({
                              'ringIcon': newUrl,
                              'ringName': newName,
                            });
                          }

                          setState(() {
                            activeSpecialUrl = newUrl;
                            hasSpecialEffect = newStatus;
                          });

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isPicked
                                    ? "$name Unpicked!"
                                    : "$name Picked & Applied! 💍✨"),
                                backgroundColor:
                                    isPicked ? Colors.orange : Colors.purple,
                              ),
                            );
                          }
                        },
                        child: Text(isPicked ? "Unpick" : "Pick",
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMyFramesTab() {
    int currentLevel = getVipLevel();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uIDValue)
          .collection('my_frames')
          .snapshots(),
      builder: (context, snapshot) {
        List<Map<String, String>> myAvailableFrames = [];

        const String premiumFrameUrl =
            "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/kingframe.webp";
        bool isPremiumExpired =
            frameUntilDate != null && frameUntilDate!.isBefore(DateTime.now());

        if (hasFreeFrame && !isPremiumExpired) {
          myAvailableFrames.add({
            "name": "Premium Frame",
            "url": premiumFrameUrl,
            "expiry": frameUntilDate != null
                ? "${frameUntilDate!.day}/${frameUntilDate!.month}/${frameUntilDate!.year}"
                : "N/A"
          });
        }

        if (currentLevel >= 1 && currentLevel <= 8) {
          String vipFrameUrl =
              "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/FVIP/FVIP$currentLevel.gif";
          String vipExpiry = premiumUntilDate != null
              ? "${premiumUntilDate!.day}/${premiumUntilDate!.month}/${premiumUntilDate!.year}"
              : "Permanent";
          myAvailableFrames.add({
            "name": "VIP Level $currentLevel",
            "url": vipFrameUrl,
            "expiry": vipExpiry
          });
        }

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            dynamic expiryData = data['expiryDate'];
            String expiryString = "Permanent";

            if (expiryData != null && expiryData is Timestamp) {
              DateTime date = expiryData.toDate();
              expiryString = "${date.day}/${date.month}/${date.year}";
            }

            myAvailableFrames.add({
              "name": data['name']?.toString() ?? "Purchased Frame",
              "url": data['image_url']?.toString() ?? "",
              "expiry": expiryString,
            });
          }
        }

        if (myAvailableFrames.isEmpty) {
          return const Center(
              child: Text("No Active Frames",
                  style: TextStyle(color: Colors.white54)));
        }

        return GridView.builder(
          padding: const EdgeInsets.all(15),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.72,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10),
          itemCount: myAvailableFrames.length,
          itemBuilder: (context, index) {
            String currentUrl = myAvailableFrames[index]["url"]!;
            String currentName = myAvailableFrames[index]["name"]!;
            String expiryDate = myAvailableFrames[index]["expiry"]!;
            bool isPicked = activeFrameUrl == currentUrl;

            return Container(
              decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(15),
                  border: isPicked
                      ? Border.all(color: Colors.amber, width: 2)
                      : null),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 65,
                    child: currentUrl.contains('.json')
                        ? Lottie.network(currentUrl) // Lottie নিজেই ক্যাশ করে
                        : CachedNetworkImage(
                            imageUrl: currentUrl,
                            fit: BoxFit.contain,
                            errorWidget: (context, url, error) => const Icon(
                                Icons.broken_image,
                                color: Colors.grey),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Text(currentName,
                      style: const TextStyle(
                          color: Color.fromARGB(252, 66, 191, 244),
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text("Expiry: $expiryDate",
                      style: const TextStyle(
                          color: Colors.orangeAccent, fontSize: 10)),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isPicked ? Colors.redAccent : Colors.blueAccent,
                        minimumSize: const Size(80, 30),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10))),
                    onPressed: () async {
                      String newFrame = isPicked ? "" : currentUrl;
                      try {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(uIDValue)
                            .update({'activeFrameUrl': newFrame});
                        setState(() {
                          activeFrameUrl = newFrame;
                        });
                      } catch (e) {
                        debugPrint("Update Error: $e");
                      }
                    },
                    child: Text(isPicked ? "UNPICK" : "PICK",
                        style: const TextStyle(fontSize: 11)),
                  ),
                  const SizedBox(height: 5),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final String myAuthId = FirebaseAuth.instance.currentUser?.uid ?? "";

    // এখানে মূল সমাধান: নিজের প্রোফাইল হলে mySixDigitUID ব্যবহার করতে হবে,
    // কারণ আপনার আসল ডকুমেন্ট আইডি ফায়ারস্টোরের কাস্টম বা অটো আইডি হতে পারে।
    final String targetUserId =
        widget.userId ?? (mySixDigitUID.isNotEmpty ? mySixDigitUID : myAuthId);
    final bool isMe = widget.userId == null ||
        widget.userId == myAuthId ||
        targetUserId == mySixDigitUID;

    // পরবর্তী লেভেলের টার্গেট বের করার লজিক
    int getNextLevelTarget(int currentXP) {
      if (currentXP < 3500) return 3500;
      if (currentXP < 8000) return 8000;
      if (currentXP < 14000) return 14000;
      if (currentXP < 18000) return 18000;
      if (currentXP < 28000) return 28000;
      if (currentXP < 38000) return 38000;
      if (currentXP < 60000) return 60000;
      return 65000; // VIP 8 এর টার্গেট
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(targetUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            backgroundColor: Color(0xFF0F0F1E),
            body: Center(
                child: Text("Error!", style: TextStyle(color: Colors.white))),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            diamonds == 0) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D0D1A),
            body: Center(
              child: GlowRingLoader(
                size: 85,
                text: 'LOADING',
              ),
            ),
          );
        }

        Map<String, dynamic> userData = {};
        if (snapshot.hasData && snapshot.data!.exists) {
          userData = snapshot.data!.data() as Map<String, dynamic>;

          userName = userData['name'] ?? "User";
          uIDValue = (userData['uID'] ?? "N/A").toString();

          // রিয়েল-টাইম ডায়মন্ড আপডেট
          var diamondData = userData['diamonds'];
          diamonds = (diamondData is String)
              ? (int.tryParse(diamondData) ?? 0)
              : (diamondData ?? 0).toInt();

          var xpData = userData['vip_xp'];
          xp = (xpData is String)
              ? (int.tryParse(xpData) ?? 0)
              : (xpData ?? 0).toInt();

          vipExpiry = userData['vipExpiry'] ?? 0;
          userImageURL = userData['profilePic'] ?? "";
          gender = userData['gender'] ?? "Unfixed";
          hasPremiumCard = userData['hasPremiumCard'] ?? false;

          var followersData = userData['followers'];
          followers = (followersData is String)
              ? (int.tryParse(followersData) ?? 0)
              : (followersData ?? 0).toInt();

          var followingData = userData['following'];
          following = (followingData is String)
              ? (int.tryParse(followingData) ?? 0)
              : (followingData ?? 0).toInt();

          isMarried = userData['isMarried'] ?? false;
          partnerUid = userData['partnerUid'] ?? '';
          marriageDocId = userData['marriageDocId'] ?? '';
        }

        // ভিআইপি লেভেল এবং পরবর্তী টার্গেট ক্যালকুলেশন
        int vipLevel = getVipLevel();
        int nextTarget = getNextLevelTarget(xp);
        double progressValue = (xp / nextTarget).clamp(0.0, 1.0);

        return Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: const Color(0xFF0F0F1E),
          //এপবার ছিলো এইখানে
          body: Stack(
            children: [
              // ১. ব্যাকগ্রাউন্ড ওয়ালপেপার অথবা ডিফল্ট ডিজাইন চেক (হাফ স্ক্রিন ও ফেড ইফেক্ট সহ)
              Positioned.fill(
                child: profileWallpaper.isNotEmpty
                    ? ShaderMask(
                        shaderCallback: (rect) {
                          return LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: const [
                              Colors
                                  .white, // ওপরের দিকে ওয়ালপেপার ফুল ব্রাইট থাকবে
                              Colors.white, // মিডল পর্যন্ত ঠিক থাকবে
                              Colors
                                  .transparent, // নিচের দিকে আস্তে আস্তে মিলিয়ে যাবে
                            ],
                            stops: const [
                              0.0,
                              0.5,
                              0.8
                            ], // কতদূর পর্যন্ত ওয়ালপেপার দেখা যাবে (এখানে ০.৫ মানে অর্ধেক স্ক্রিন)
                          ).createShader(rect);
                        },
                        blendMode: BlendMode.dstIn,
                        child: profileWallpaper.startsWith('http')
                            ? CachedNetworkImage(
                                imageUrl: profileWallpaper,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => CustomPaint(
                                  painter: RainbowCascadePainter(),
                                ),
                                errorWidget: (context, url, error) =>
                                    CustomPaint(
                                  painter: RainbowCascadePainter(),
                                ),
                              )
                            : Image.asset(
                                profileWallpaper,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    CustomPaint(
                                  painter: RainbowCascadePainter(),
                                ),
                              ),
                      )
                    : CustomPaint(
                        painter: RainbowCascadePainter(),
                      ),
              ),
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: kToolbarHeight + 15),

                    // 🔥 পুরাতন প্রোফাইল সেকশনের জায়গায় ম্যারেজ লজিক ইন্টিগ্রেশন (১০০% অটোমেটিক লাইভ ফ্রেম ফিক্স)
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('marriages')
                          .doc(marriageDocId.isNotEmpty
                              ? marriageDocId
                              : targetUserId)
                          .snapshots(),
                      builder: (context, marriageSnapshot) {
                        // যদি ইউজার বিবাহিত হয় (marriages কালেকশনে ডাটা থাকে)
                        if (marriageSnapshot.hasData &&
                            marriageSnapshot.data!.exists) {
                          var marriageData = marriageSnapshot.data!.data()
                              as Map<String, dynamic>;

                          // 🔍 ১. ডাটাবেজ থেকে পার্টনারের ইউজার আইডি খুঁজে বের করা হচ্ছে
                          String partnerUid = marriageData['partnerUid'] ??
                              marriageData['partnerId'] ??
                              marriageData['partner_id'] ??
                              '';

                          // 🔄 ২. পার্টনারের আইডি ব্যবহার করে সরাসরি 'users' কালেকশন থেকে তার রিয়েল-টাইম ফ্রেম রিড করা হচ্ছে
                          // পার্টনারের আইডি ব্যবহার করে সরাসরি 'users' কালেকশন থেকে ডাটা নেওয়া হচ্ছে
                          return StreamBuilder<DocumentSnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(partnerUid) // পার্টনারের লাইভ ইউজার ডক
                                .snapshots(),
                            builder: (context, userSnapshot) {
                              // পার্টনারের লাইভ ডাটা
                              var partnerData = {};
                              if (userSnapshot.hasData &&
                                  userSnapshot.data!.exists) {
                                partnerData = userSnapshot.data!.data()
                                    as Map<String, dynamic>;
                              }

                              // 🔥 এখানে ভুল ছিল: আমরা marriageData থেকে না নিয়ে partnerData থেকে ডাটা নেবো
                              String partnerImg = partnerData['profilePic'] ??
                                  marriageData['partnerImage'] ??
                                  '';
                              String livePartnerFrame =
                                  partnerData['activeFrameUrl'] ??
                                      partnerData['activeFrame'] ??
                                      '';

                              // ফ্রেমের জন্য লজিক: লাইভ ফ্রেম না থাকলে পুরাতন বা ম্যারেজ ডাটা থেকে নিবে
                              String finalPartnerFrame =
                                  livePartnerFrame.isNotEmpty
                                      ? livePartnerFrame
                                      : (marriageData['partnerFrameUrl'] ?? '');

                              Map<String, dynamic> formattedMarriageData = {
                                'ringIcon': marriageData['ringIconUrl'] ??
                                    marriageData['ringIcon'],
                                'partnerImage':
                                    partnerImg, // এখানে এখন পার্টনারের লাইভ প্রোফাইল পিক আসবে
                                'partnerFrameUrl':
                                    finalPartnerFrame, // এখানে পার্টনারের লাইভ ফ্রেম আসবে
                              };

                              return Center(
                                child: _buildMarriageHeader(
                                  context,
                                  formattedMarriageData,
                                  userImageURL,
                                  activeFrameUrl,
                                  marriageData,
                                  isMe,
                                ),
                              );
                            },
                          );
                        }
                        // 👤 যদি সিঙ্গেল হয় (কোনো পার্টনার না থাকে), তবে শুধু নিজের পুরাতন প্রোফাইল পিকচারটি দেখা

                        return Center(
                          child: Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              // ১. ইউজার অবতার
                              // ক্যাশ ব্যবহারের জন্য অবশ্যই cached_network_image প্যাকেজ ইমপোর্ট থাকতে হবে
// import 'package:cached_network_image/cached_network_image.dart';

                              GestureDetector(
                                onTap: isMe ? _pickProfileImage : null,
                                child: ClipOval(
                                  child: Container(
                                    width:
                                        100, // radius 50 মানে মোট সাইজ 100x100
                                    height: 100,
                                    color: Colors
                                        .transparent, // পিছনের ব্যাকগ্রাউন্ড সম্পূর্ণ ট্রান্সপারেন্ট রাখার জন্য
                                    child: (userImageURL.isNotEmpty &&
                                            !userImageURL.startsWith('file:'))
                                        ? CachedNetworkImage(
                                            imageUrl: userImageURL,
                                            fit: BoxFit.cover,
                                            // 🔴 [মার্ক করা অংশ]: প্রোফাইল ছবি লোড হওয়ার সময় GlowRingLoader বসানো হয়েছে
                                            placeholder: (context, url) =>
                                                const Center(
                                              child: GlowRingLoader(
                                                size: 42,
                                                text: '',
                                              ),
                                            ),
                                            // 🔴 [মার্ক করা অংশ শেষ]
                                            errorWidget:
                                                (context, url, error) =>
                                                    const Icon(Icons.person,
                                                        size: 50,
                                                        color: Colors.white),
                                          )
                                        : const Icon(Icons.person,
                                            size: 50, color: Colors.white),
                                  ),
                                ),
                              ),
                              // ২. ফ্রেম (সাইজ ছোট করে অবতারের মাপে নিয়ে আসা হয়েছে)
                              if (activeFrameUrl.isNotEmpty &&
                                  !activeFrameUrl.startsWith('file:'))
                                IgnorePointer(
                                  child: SizedBox(
                                    width: 0,
                                    height: 0,
                                    child: Transform.translate(
                                      // 🔴 ফ্রেম উপরে-নিচে বা ডানে-বামে নেওয়ার জায়গা:
                                      // প্রথম সংখ্যা (dx = 0.0): মাইনাস (-) দিলে বামে যাবে, প্লাস (+) দিলে ডানে যাবে
                                      // দ্বিতীয় সংখ্যা (dy = 0.0): মাইনাস (-) দিলে উপরে যাবে, প্লাস (+) দিলে নিচে নামবে
                                      offset: const Offset(0.0, -6.0),
                                      child: OverflowBox(
                                        // 🔴 ফ্রেমের সাইজ বাড়ানো/কমানোর জায়গা (সবগুলো একই সংখ্যা রাখুন):
                                        // সংখ্যা বাড়ালে ফ্রেম বড় হবে, কমালে ফ্রেম ছোট হবে
                                        minWidth:
                                            155, // 🔵 ফ্রেমের সর্বনিম্ন প্রস্থ (সাইজ কমাতে/বাড়াতে বদলান)
                                        maxWidth:
                                            155, // 🔵 ফ্রেমের সর্বোচ্চ প্রস্থ (সাইজ কমাতে/বাড়াতে বদলান)
                                        minHeight:
                                            160, // 🔵 ফ্রেমের সর্বনিম্ন উচ্চতা (সাইজ কমাতে/বাড়াতে বদলান)
                                        maxHeight:
                                            160, // 🔵 ফ্রেমের সর্বোচ্চ উচ্চতা (সাইজ কমাতে/বাড়াতে বদলান)
                                        child: activeFrameUrl.contains('.json')
                                            ? Transform.scale(
                                                // 🟡 Lottie ফ্রেমের ভেতর থেকে জুম বাড়াতে/কমাতে এই scale (1.0) বদলান
                                                scale: 1.0,
                                                child: Lottie.network(
                                                  activeFrameUrl,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (c, e, s) =>
                                                      const SizedBox(),
                                                ),
                                              )
                                            : CachedNetworkImage(
                                                imageUrl: activeFrameUrl,
                                                fit: BoxFit.contain,
                                                placeholder: (context, url) =>
                                                    const SizedBox(),
                                                errorWidget: (c, e, s) =>
                                                    const SizedBox(),
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 5),

                    // --- নামের গ্লাস বর্ডার বক্স বাদ দিয়ে ফ্লাট ডিজাইন ---
                    (() {
                      // রোল বা স্ট্যাটাস চেক করার লজিক
                      bool isOfficial = (userData['isOfficial'] == true) ||
                          (userData['role'] == 'official');
                      bool isSuperAdmin = (userData['isSuperAdmin'] == true) ||
                          (userData['role'] == 'super_admin');
                      bool isSpecialUser = isOfficial || isSuperAdmin;

                      // অফিশিয়াল বা সুপার এডমিন হলে স্পেশাল শিমার ডিজাইন, না হলে নরমাল ডিজাইন (কোনো ব্যাকগ্রাউন্ড বা বর্ডার ছাড়াই)
                      return GestureDetector(
                        onTap: isMe ? () => _editName(userData) : null,
                        child: isSpecialUser
                            ? Shimmer.fromColors(
                                baseColor: isOfficial
                                    ? Colors.amber
                                    : Colors.purpleAccent,
                                highlightColor: Colors.white,
                                period: const Duration(milliseconds: 1500),
                                child: Text(
                                  userName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                    height: 1.0,
                                  ),
                                ),
                              )
                            : Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.8,
                                  height: 1.0,
                                ),
                              ),
                      );
                    })(),
// --- নামের গ্লাস বর্ডার বক্স শেষ ---
                    Stack(
                      clipBehavior: Clip
                          .none, // এটা খুব জরুরি, যাতে ব্যাজটি আইডির সীমানার বাইরেও ভেসে থাকতে পারে
                      children: [
                        // ১. আপনার আইডি (এটি যেমন ছিল ঠিক তেমনই থাকবে, কিচ্ছু সরবে না)
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(
                                ClipboardData(text: uIDValue.toString()));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("ID Copied!"),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          child: Builder(
                            builder: (context) {
                              bool isOfficial =
                                  (userData['isOfficial'] == true) ||
                                      (userData['role'] == 'official');
                              bool isSuperAdmin =
                                  (userData['isSuperAdmin'] == true) ||
                                      (userData['role'] == 'super_admin');
                              bool isSpecialUser = isOfficial || isSuperAdmin;

                              // যদি অফিশিয়াল বা সুপার এডমিন হয়, তবে আইডিতেও হালকা শিমার বা প্রিমিয়াম লুক আসবে
                              return isSpecialUser
                                  ? Shimmer.fromColors(
                                      baseColor: const Color.fromARGB(
                                          255, 4, 189, 251),
                                      highlightColor: Colors.white,
                                      period:
                                          const Duration(milliseconds: 1500),
                                      child: Text(
                                        "ID: $uIDValue",
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      "ID: $uIDValue",
                                      style: const TextStyle(
                                        color: Color.fromARGB(255, 4, 189, 251),
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    );
                            },
                          ),
                        ),

                        // ৩. ডান পাশের ব্যাজ (ভেরিফাইড ব্যাজ আগে এবং এজেন্সি ব্যাজ পরে)
                        Positioned(
                          right:
                              -55, // দুটি একসাথে আসলে জায়গা অ্যাডজাস্ট করার জন্য
                          top: -3,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // ১. ভেরিফাইড ট্রু হলে প্রথমে ভেরিফাইড ব্যাজ দেখাবে
                              if (userData['isVerified'] == true)
                                const Icon(
                                  Icons.verified,
                                  color: Color(0xFF00FBFF),
                                  size: 17,
                                ),

                              // দুটোই থাকলে মাঝে সামান্য গ্যাপ
                              if ((userData['isVerified'] == true) && isAgent)
                                const SizedBox(width: 4),

                              // ২. এজেন্সি থাকলে এরপরে এজেন্সি ব্যাজ দেখাবে
                              if (isAgent)
                                AgencyBadgeWidget(
                                  isAgent: isAgent,
                                  imageUrl:
                                      "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/officialall/agancy.webp",
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    UserBadgesRow(userId: uIDValue.toString()),
                    const SizedBox(height: 5),
// VIP এবং ডায়নামিক XP প্রগ্রেস বার সেকশন
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal:
                              15), // প্যাডিং সামান্য কমানো হলো যাতে উভয় পাশে পর্যাপ্ত জায়গা থাকে
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // 🌟 ১. এক্টিভ লেভেল ইমেজ বাটন
                          Builder(
                            builder: (context) {
                              int xpValue = userData['total_active_xp'] ??
                                  userData['totalActiveXp'] ??
                                  0;
                              int level = 1;
                              int currentLevelRequiredXp = 8000;

                              int remainingXp = xpValue;
                              while (remainingXp >= currentLevelRequiredXp &&
                                  level < 50) {
                                remainingXp -= currentLevelRequiredXp;
                                level++;
                                currentLevelRequiredXp += 2000;
                              }

                              if (level >= 50) {
                                level = 50;
                              }

                              return Padding(
                                padding: const EdgeInsets.only(
                                    right: 4.0), // স্পেস একটু অপ্টিমাইজ করা হলো
                                child: GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            ActiveLevelBar(userData: userData),
                                      ),
                                    );
                                  },
                                  child: DynamicLevelBadgeView(
                                    level: level,
                                    isGift: false,
                                  ),
                                ),
                              );
                            },
                          ),

                          // 🎁 ২. গিফট লেভেল ইমেজ বাটন
                          Builder(
                            builder: (context) {
                              int giftXpValue = userData['total_gift_xp'] ??
                                  userData['totalGiftXp'] ??
                                  0;
                              int giftLevel = 1;
                              int currentGiftRequiredXp = 8000;

                              int remainingGiftXp = giftXpValue;
                              while (remainingGiftXp >= currentGiftRequiredXp &&
                                  giftLevel < 50) {
                                remainingGiftXp -= currentGiftRequiredXp;
                                giftLevel++;
                                currentGiftRequiredXp += 2000;
                              }

                              if (giftLevel >= 50) {
                                giftLevel = 50;
                              }

                              return Padding(
                                padding: const EdgeInsets.only(right: 4.0),
                                child: GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            GiftLevelBar(userData: userData),
                                      ),
                                    );
                                  },
                                  child: DynamicLevelBadgeView(
                                    level: giftLevel,
                                    isGift: true,
                                  ),
                                ),
                              );
                            },
                          ),

                          // 👑 ক্রাউন ব্যাজ
                          Builder(
                            builder: (context) {
                              int xp = userData['vip_xp'] ?? 0;
                              int crownLvl = xp >= 120000
                                  ? 6
                                  : xp >= 85000
                                      ? 5
                                      : xp >= 65000
                                          ? 4
                                          : xp >= 45000
                                              ? 3
                                              : xp >= 25000
                                                  ? 2
                                                  : xp >= 12000
                                                      ? 1
                                                      : 0;

                              final Map<int, String> localCrownBadges = {
                                1: 'assets/images/crown/crown1.webp',
                                2: 'assets/images/crown/crown2.webp',
                                3: 'assets/images/crown/crown3.webp',
                                4: 'assets/images/crown/crown4.webp',
                                5: 'assets/images/crown/crown5.webp',
                                6: 'assets/images/crown/crown6.webp',
                              };

                              String crownPath =
                                  localCrownBadges[crownLvl] ?? '';

                              if (crownLvl == 0 || crownPath.isEmpty) {
                                return const SizedBox.shrink();
                              }

                              return Padding(
                                padding: const EdgeInsets.only(right: 4.0),
                                child: Image.asset(
                                  crownPath,
                                  width:
                                      36, // সাইজ সামান্য অ্যাডজাস্ট করা হয়েছে যেন লাইনে পারফেক্ট বসে
                                  height: 36,
                                  fit: BoxFit.contain,
                                  errorBuilder: (c, e, s) =>
                                      const SizedBox.shrink(),
                                ),
                              );
                            },
                          ),
                          // প্রিমিয়াম কার্ড
                          if (hasPremiumCard && premiumBadgePath.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(right: 4.0),
                              child: Image.asset(
                                premiumBadgePath,
                                width: 36,
                                height: 36,
                                fit: BoxFit.contain,
                                errorBuilder: (c, e, s) =>
                                    const SizedBox.shrink(),
                              ),
                            )
                          else
                            const SizedBox.shrink(),

// VIP ব্যাজ
                          if (vipLevel > 0 && getVipBadge(vipLevel).isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(right: 4.0),
                              child: Image.asset(
                                getVipBadge(vipLevel),
                                width: 36,
                                height: 36,
                                fit: BoxFit.contain,
                                errorBuilder: (c, e, s) =>
                                    const SizedBox.shrink(),
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          // 🌟 ৩. বয়স ও জেন্ডার ব্যাজ
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 2.0),
                              child: UserBadgeWidget(
                                gender: gender,
                                age: "$age yrs",
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),

                    // Followers & Following
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStat(
                            "Followers", followers, sixDigitProfileID, context),
                        const SizedBox(width: 25),
                        if (!isMe) ...[
                          // ফলো / আনফলো বাটন (ব্যাজের মতো গ্লাস ইফেক্ট, চিকন গোল্ডেন বর্ডার ও মাল্টি-কালার টেক্সট)
                          Container(
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.black
                                  .withOpacity(0.4), // গ্লাস ব্যাকগ্রাউন্ড
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(
                                    0xFFFFD700), // রিয়েল গোল্ড চিকন বর্ডার
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      const Color(0xFFFFD700).withOpacity(0.2),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () async {
                                  // সার্ভিস কল: ফলো বা আনফলো করা
                                  bool nowFollowing = await FollowService()
                                      .toggleFollowUser(
                                          targetUserId, mySixDigitUID);

                                  // সাথে সাথে চেক করা সেও আপনাকে ফলো করে কি না (Mutual Friend চেক)
                                  bool mutual = await FollowService()
                                      .checkIfMutualFriend(
                                          targetUserId, mySixDigitUID);

                                  if (mounted) {
                                    setState(() {
                                      isFollowing = nowFollowing;
                                      isFriend =
                                          mutual; // ফ্রেন্ড স্ট্যাটাস আপডেট

                                      // কাউন্ট আপডেট লজিক
                                      if (nowFollowing) {
                                        followers += 1;
                                      } else {
                                        followers =
                                            (followers > 0) ? followers - 1 : 0;
                                        isFriend =
                                            false; // আনফলো করলে ফ্রেন্ডশিপও থাকবে না
                                      }
                                    });
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14),
                                  child: Center(
                                    child: DefaultTextStyle(
                                      style: TextStyle(
                                        // গ্লোবাল থিম ওভাররাইড ঠেকানোর জন্য এখানে কালার ফিক্সড করে দেওয়া হলো
                                        color: isFriend || isFollowing
                                            ? const Color(0xFFFFE082)
                                            : const Color(0xFFFF80AB),
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                        height: 1.0,
                                      ),
                                      child: Text(
                                        isFriend
                                            ? "Friend"
                                            : (isFollowing
                                                ? "Following"
                                                : "Follow"),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(
                              width: 10), // আগের দূরত্ব অপরিবর্তিত রাখা হয়েছে
                          // মেইল বা মেসেজ আইকন (ব্যাজের স্টাইলের মতো গ্লাস ও চিকন গোল্ডেন বর্ডার)
                          Container(
                            height: 32,
                            width: 32,
                            decoration: BoxDecoration(
                              color: Colors.black
                                  .withOpacity(0.4), // গ্লাস ব্যাকগ্রাউন্ড
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(
                                    0xFFFFD700), // রিয়েল গোল্ড চিকন বর্ডার
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      const Color(0xFFFFD700).withOpacity(0.2),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.mail,
                                  color: Color(0xFF80D8FF),
                                  size:
                                      16), // মাল্টি-কালার লুকের জন্য লাইট সায়ান আইকন
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ChatScreen(
                                      receiverId: targetUserId,
                                      receiverName: userName,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ] else
                          const SizedBox(
                            width: 80,
                            child: Center(
                              child: Text(
                                "MY PROFILE",
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(width: 25),
                        _buildStat(
                            "Following", following, sixDigitProfileID, context),
                      ],
                    ),
                    const SizedBox(height: 5),

                    // ফলো বাটনগুলোর নিচে বায়ো সেকশন (বর্ডার ও ব্যাকগ্রাউন্ড ছাড়া, মেইন থিমের সাথে মিশে থাকবে)
                    Builder(
                      builder: (context) {
                        String currentBio = userData['bio'] ?? "";
                        if (_bioController.text.isEmpty &&
                            currentBio.isNotEmpty &&
                            !_showSaveButton) {
                          _bioController.text = currentBio;
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20.0, vertical: 6.0),
                          child: isMe
                              ? Container(
                                  constraints:
                                      const BoxConstraints(minHeight: 38),
                                  decoration: BoxDecoration(
                                    // সচ্ছ গ্লাস ব্যাকগ্রাউন্ড ইফেক্ট
                                    color: Colors.white.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFFFD700)
                                          .withOpacity(0.3),
                                      width: 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 6,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: TextField(
                                    controller: _bioController,
                                    maxLength: 70, // টেক্সট সীমা ৭০ করা হলো
                                    maxLines: null,
                                    keyboardType: TextInputType.multiline,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 12),
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: Colors.transparent,
                                      counterText: "",
                                      hintText:
                                          "Write your 70-char short bio...",
                                      hintStyle: const TextStyle(
                                          color: Colors.white54, fontSize: 11),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      disabledBorder: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 10),
                                      prefixIcon: const Padding(
                                        padding: EdgeInsets.only(
                                            bottom: 2, left: 4, right: 4),
                                        child: Icon(Icons.edit,
                                            color: Color(0xFFFFD700), size: 14),
                                      ),
                                      prefixIconConstraints:
                                          const BoxConstraints(
                                              minWidth: 24, minHeight: 0),
                                      suffixIcon: _showSaveButton
                                          ? IconButton(
                                              icon: const Icon(
                                                  Icons.check_circle,
                                                  color: Color(0xFFFFD700),
                                                  size: 18),
                                              onPressed: () =>
                                                  _saveBio(targetUserId),
                                              tooltip: "Save Bio",
                                            )
                                          : null,
                                      suffixIconConstraints:
                                          const BoxConstraints(
                                              minWidth: 30, minHeight: 0),
                                    ),
                                    onChanged: (val) {
                                      final hasChanges =
                                          val.trim() != currentBio.trim();
                                      if (hasChanges != _showSaveButton) {
                                        setState(() {
                                          _showSaveButton = hasChanges;
                                        });
                                      }
                                    },
                                  ),
                                )
                              : Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    // অন্যের প্রোফাইলের বায়োতেও একই সচ্ছ গ্লাস ইফেক্ট রাখা হয়েছে
                                    color: Colors.white.withOpacity(0.04),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFFFD700)
                                          .withOpacity(0.15),
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      currentBio.isNotEmpty
                                          ? currentBio
                                          : "This user has no bio.",
                                      style: TextStyle(
                                        color: currentBio.isNotEmpty
                                            ? Colors.white70
                                            : Colors.white38,
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                        );
                      },
                    ),
                    const SizedBox(height: 5),
                    // ✨ রিয়েল-টাইপ প্রিমিয়াম গ্রিড অ্যাকশন বাটন লেআউট
                    // ✨ রিয়েল-টাইপ প্রিমিয়াম গ্রিড অ্যাকশন বাটন লেআউট (শুধুমাত্র ইমেজ সহ)
                    if (isMe) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12.0, vertical: 4.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // --- ১ম লাইন: ২টি বড় বাটন (VIP এবং Crown) ---
                            Row(
                              children: [
                                Expanded(
                                  child: _buildLargeActionBox(
                                    "assets/images/vipbaton.webp", // 👈 শুধু ইমেজ পাথ
                                    _openVIP,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildLargeActionBox(
                                    "assets/images/crownbaton.webp", // 👈 শুধু ইমেজ পাথ
                                    () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              CrownBenefitsScreen(
                                                  userData: userData),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),

                            // --- ২য় লাইন ও পরবর্তী গ্রিড বাটনসমূহ (প্রতি লাইনে ৪টি করে মোট ৮টি বাটন) ---
                            GridView.count(
                              crossAxisCount: 4, // 👈 এক লাইনে ৪টি করে বাটন
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              mainAxisSpacing:
                                  2, // 👈 এক লাইন থেকে পরের লাইনের দূরত্ব কমানো হলো
                              crossAxisSpacing: 6,
                              childAspectRatio:
                                  1.0, // 👈 কম্প্যাক্ট ও নিখুঁত ফিটিংয়ের জন্য রেশিও আপডেট করা হলো
                              children: [
                                _buildActionBox(
                                    "Wallet", "assets/images/wallet_pass.webp",
                                    () {
                                  _openWalletPassDetails(context, diamonds);
                                }),
                                _buildActionBox(
                                    "Store",
                                    "assets/images/Shoping.webp",
                                    _openPremiumStore),
                                _buildActionBox(
                                    "Diamond",
                                    "assets/images/diamond.webp",
                                    () => _openDiamondStore(userData)),
                                _buildActionBox(
                                    "Backpack",
                                    "assets/images/backpack.webp",
                                    _openBackpack),
                                _buildActionBox(
                                    "Visitors",
                                    "assets/images/visitors.webp",
                                    _openVisitors),
                                _buildActionBox("My Post",
                                    "assets/images/mypost.webp", _openMyPosts),
                                _buildActionBox(
                                    "Facebook",
                                    "assets/images/facebook.webp",
                                    _openFacebook),
                                _buildActionBox(
                                    "Settings",
                                    "assets/images/settings.webp",
                                    _openSettings),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                    ],
                    const SizedBox(height: 0),
// ❤️ ১. সোলমেট সেকশন (আপনার আগের নিয়ম অনুযায়ী স্বাধীনভাবে থাকবে)
                    _buildSoulmateSection(),

                    const SizedBox(height: 5),

// 🛡️ ২. টিম প্যানেল সেকশন (এটি এখন সোলমেটের নিচে একদম স্বাধীনভাবে কাজ করবে)
                    TeamPanelSectionWidget(uIDValue: uIDValue),

                    const SizedBox(height: 5),
                  ], // Column এর children শেষ
                ), // Column শেষ
              ), // SingleChildScrollView শেষ
              // --- ফুল পেজ ফ্রেম ---
              () {
                return const SizedBox();
              }(),
// লজিক চেক: যদি URL থাকে তবেই লটি বা ইমেজ দেখাবে, নয়তো খালি থাকবে
              if (activeSpecialUrl.toString().isNotEmpty &&
                  !activeSpecialUrl.toString().startsWith('file:'))
                Positioned.fill(
                  child: IgnorePointer(
                    child: activeSpecialUrl
                            .toString()
                            .toLowerCase()
                            .contains('.json')
                        ? Lottie.network(
                            activeSpecialUrl,
                            fit: BoxFit.fill,
                            repeat: true,
                            animate: true,
                          )
                        : Container(
                            width: MediaQuery.of(context).size.width,
                            height: MediaQuery.of(context).size.height,
                            decoration: BoxDecoration(
                              image: DecorationImage(
                                image: NetworkImage(activeSpecialUrl),
                                fit: BoxFit.fill,
                              ),
                            ),
                          ),
                  ),
                ),
            ], // Stack এর children শেষ
          ), // Stack শেষ (বডি শেষ)
        ); // Scaffold শেষ
      }, // StreamBuilder builder শেষ
    ); // StreamBuilder শেষ
  }

  Widget _buildStat(
      String label, int value, String profileUID, BuildContext context) {
    // logic: যদি আমার নিজের আইডি (mySixDigitUID) এবং বর্তমানে যে প্রোফাইলটি দেখছি তার আইডি (profileUID) সমান হয়, তবেই লিস্ট দেখা যাবে।
    bool isMyProfile = (mySixDigitUID == profileUID);

    return GestureDetector(
      onTap: () {
        if (isMyProfile) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => UserListScreen(
                  title: label,
                  userId: profileUID,
                  mySixDigitUID: mySixDigitUID),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("You can only see your own list!"),
            backgroundColor: Colors.redAccent,
          ));
        }
      },
      child: Column(children: [
        Text(value.toString(),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]),
    );
  }

// ✨ ওয়ালেট পাস ক্লিক করলে যে পপআপ বা পেজটি ওপেন হবে
  void _openWalletPassDetails(BuildContext context, dynamic userDiamonds) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4A148C), Color(0xFF120826)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Wallet Pass Balance",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                // পুরোনো অ্যাপ বারের সেইম প্রিমিয়াম গ্লাস ডিজাইন + ডায়মন্ড কেনার (+) বাটন
                Container(
                  height: 45,
                  padding: const EdgeInsets.only(left: 16, right: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.purple.shade900.withOpacity(0.8),
                        Colors.blue.shade900.withOpacity(0.8),
                        Colors.black.withOpacity(0.6),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            Color(0xFF00E5FF),
                            Color(0xFF7C4DFF),
                            Color(0xFFFF4081)
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds),
                        child: const Text(
                          "💎",
                          style: TextStyle(fontSize: 20),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "$userDiamonds",
                        style: const TextStyle(
                          color: Color(0xFFFFE082),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // ✅ নতুন + বাটন (DiamondStoreView কল করবে)
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => const DiamondStoreView(
                              userData: {},
                              isAgent: false,
                            ),
                          );
                        },
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: Colors.pinkAccent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close",
                      style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ✨ ১ম লাইনের বড় বাটনগুলোর ডিজাইন (শুধুমাত্র পুরো বক্স জুড়ে কাস্টম ইমেজ থাকবে)
  Widget _buildLargeActionBox(String assetPath, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 55,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            assetPath,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.fill, // 👈 পুরো বক্স জুড়ে নিখুঁতভাবে ফিট হয়ে থাকবে
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: const Color(0xFF4A148C),
                child: const Center(
                  child:
                      Icon(Icons.broken_image, color: Colors.white54, size: 24),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

// ✨ বড় লোগো এবং নিচে নামসহ বাটন ডিজাইন
  Widget _buildActionBox(String title, String assetPath, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 👈 লোগোর সাইজ 32 থেকে বাড়িয়ে 40 করা হলো যেন বড় ও স্পষ্ট দেখায়
          SizedBox(
            width: 42,
            height: 42,
            child: Image.asset(
              assetPath,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.broken_image,
                    color: Colors.grey, size: 22);
              },
            ),
          ),
          const SizedBox(
              height: 2), // লোগো এবং নামের মাঝখানের গ্যাপ আরও একটু কমানো হলো
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

// ✅ ৩. প্রিয়জন (Soulmate) ৬ স্লট মেইন উইজেট (রোমান্টিক গ্লো স্টাইলিশ টেক্সট সহ)
  Widget _buildSoulmateSection() {
    String currentId = uIDValue.toString().trim();
    if (currentId.isEmpty) {
      currentId = FirebaseAuth.instance.currentUser?.uid ?? '';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                Color(0xFFFF4081), // উজ্জ্বল লাভ পিংক
                Color(0xFFFF80AB), // সফট পিংক
                Color(0xFFFF1744), // রোমান্টিক ডিপ রেড
                Color(0xFFFFD700), // গোল্ডেন শাইন
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: const Text(
              "💞╰⊰✿𝗦𝝝𝗨𝗟𝝮𝝙𝝩𝝨𝗦✿⊱╮࿐", // 👈 আরও লম্বা ও স্টাইলিশ রোমান্টিক ফন্ট লুক
              style: TextStyle(
                color: Colors
                    .white, // ShaderMask কাজ করার জন্য এটি হোয়াইট রাখতে হবে
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                shadows: [
                  Shadow(
                    color: Colors
                        .pinkAccent, // লেখার পেছনে লাভ রিপ্লে বা গ্লো এফেক্ট
                    blurRadius: 10.0,
                    offset: Offset(0, 0),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(currentId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(
                child: GlowRingLoader(
                  size: 76,
                  text: 'LOADING',
                ),
              );
            }

            var userData = snapshot.data!.data() as Map<String, dynamic>? ?? {};
            List<dynamic> soulmatesList = userData['soulmates'] ?? [];

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 15),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, // এক লাইনে ৩টি কার্ড
                childAspectRatio: 0.68,
                crossAxisSpacing: 8,
                mainAxisSpacing: 12,
              ),
              itemCount: 6, // সবসময় ৬টি ঘর
              itemBuilder: (context, index) {
                bool hasData = index < soulmatesList.length;

                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: const DecorationImage(
                      image: AssetImage("assets/images/soulmatecard.webp"),
                      fit: BoxFit.fill,
                    ),
                  ),
                  child: hasData
                      ? _buildFilledSoulmateFromId(soulmatesList[index])
                      : _buildEmptySoulmate(),
                );
              },
            );
          },
        ),
        const SizedBox(height: 20),
      ],
    );
  }

// 💡 হেল্পার উইজেট: আইডি থেকে পার্টনারের ডাটা লোড করবে
  Widget _buildFilledSoulmateFromId(String partnerUid) {
    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance.collection('users').doc(partnerUid).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        var partnerData = snapshot.data!.data() as Map<String, dynamic>;

        // এখানে partnerData থেকেই সব তথ্য নেওয়া হচ্ছে, যা আগে ঠিক ছিল
        Map<String, dynamic> displayData = {
          'partnerName': partnerData['name'] ?? 'Unknown',
          'partnerImage':
              partnerData['image'] ?? partnerData['profilePic'] ?? '',
          'soulmateTotalGift': partnerData['soulmateTotalGift'] ?? 0,
          // ব্রেকআপ বাটন কাজ করার জন্য পার্টনারের আইডিটি এখানে যোগ করে দিলাম
          'partnerId': partnerUid,
          'ownerId': uIDValue,
        };

        return _buildFilledSoulmate(displayData);
      },
    );
  }

// 🔥 সোলমেট কার্ড উইজেট (হার্ড সিকিউরিটি ও স্ট্রিক্ট ওনারশিপ চেক সহ)
  Widget _buildFilledSoulmate(Map<String, dynamic> data) {
    var rawGift = data['soulmateTotalGift'] ?? data['totalGift'];
    int totalGift = 0;
    if (rawGift != null) {
      totalGift = int.tryParse(rawGift.toString()) ?? 0;
    }

    int level = 1;
    int currentLevelBase = 8000;
    int tempXp = totalGift;

    while (tempXp >= currentLevelBase && level < 50) {
      tempXp -= currentLevelBase;
      level++;
      currentLevelBase += 2000;
    }

    if (level >= 50) {
      level = 50;
    }
    return GestureDetector(
      onTap: () async {
        // 🔥 পার্টনারের প্রোফাইলে যাওয়ার অংশ (আগের মতোই থাকবে)
        String partnerId = data['partnerId'] ?? data['partnerAuthUID'] ?? '';
        if (partnerId.isNotEmpty) {
          String finalIdToPass = partnerId;
          try {
            var userQuery = await FirebaseFirestore.instance
                .collection('users')
                .where('authUID', isEqualTo: partnerId)
                .limit(1)
                .get();

            if (userQuery.docs.isNotEmpty) {
              finalIdToPass = userQuery.docs.first.data()['uID']?.toString() ??
                  userQuery.docs.first.id;
            }
          } catch (e) {
            debugPrint("❌ সোলমেট আইডি লোড করতে ব্যর্থ: $e");
          }

          if (!context.mounted) return;

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProfilePage(userId: finalIdToPass),
            ),
          );
        }
      },
      // 🔥 লং প্রেস ব্রেকআপ অংশ (হার্ড কন্ডিশন ভ্যালিডেশন)
      onLongPress: () async {
        User? currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser == null) return;

        bool isOwner = false;
        String partnerId = data['partnerId'] ?? data['partnerAuthUID'] ?? '';

        try {
          // ইউজারের আসল ডকুমেন্ট ফেচ করা
          var userDocQuery = await FirebaseFirestore.instance
              .collection('users')
              .where('uid', isEqualTo: currentUser.uid)
              .limit(1)
              .get();

          if (userDocQuery.docs.isEmpty) {
            userDocQuery = await FirebaseFirestore.instance
                .collection('users')
                .where('authUID', isEqualTo: currentUser.uid)
                .limit(1)
                .get();
          }

          if (userDocQuery.docs.isNotEmpty) {
            var myDoc = userDocQuery.docs.first;
            var myData = myDoc.data();
            String myDocId = myDoc.id; // যেমন: 454488
            String myCustomUid = myData['uID']?.toString() ?? '';
            List<dynamic> mySoulmatesArray = myData['soulmates'] ?? [];

            // কার্ডের ডেটা থেকে ওনার আইডিগুলো চেক করা
            String cardOwnerId = data['ownerId']?.toString() ?? '';
            String cardAuthUid = data['authUID']?.toString() ?? '';

            // হার্ড কন্ডিশন: ইউজার নিজে যদি কার্ডের মালিক হয় অথবা তার soulmates অ্যারেতে পার্টনারের আইডি থাকে
            if (cardOwnerId == myDocId ||
                cardOwnerId == myCustomUid ||
                cardOwnerId == currentUser.uid ||
                cardAuthUid == currentUser.uid ||
                mySoulmatesArray.contains(partnerId) ||
                mySoulmatesArray.contains(cardOwnerId)) {
              isOwner = true;
            }
          }
        } catch (e) {
          debugPrint("❌ ওনারশিপ চেক ত্রুটি: $e");
        }

        if (!isOwner) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text("You are not the owner of this soulmate!")),
          );
          return;
        }

        if (partnerId.isNotEmpty) {
          _showBreakupDialog(partnerId);
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: GestureDetector(
              onTap: () async {
                // 🔥 কঠোর সিকিউরিটি চেক: লেভেল বা সোলমেট ডিটেইলে ঢোকার আগে ভ্যালিডেশন
                User? currentUser = FirebaseAuth.instance.currentUser;
                if (currentUser == null) return;

                bool isAuthorized = false;
                String partnerId =
                    data['partnerId'] ?? data['partnerAuthUID'] ?? '';
                String cardOwnerId = data['ownerId']?.toString() ?? '';
                String cardAuthUid = data['authUID']?.toString() ?? '';

                try {
                  // ইউজারের মূল ডাটাবেজ ডকুমেন্ট আনা
                  var userDocQuery = await FirebaseFirestore.instance
                      .collection('users')
                      .where('uid', isEqualTo: currentUser.uid)
                      .limit(1)
                      .get();

                  if (userDocQuery.docs.isEmpty) {
                    userDocQuery = await FirebaseFirestore.instance
                        .collection('users')
                        .where('authUID', isEqualTo: currentUser.uid)
                        .limit(1)
                        .get();
                  }

                  if (userDocQuery.docs.isNotEmpty) {
                    var myDoc = userDocQuery.docs.first;
                    var myData = myDoc.data();
                    String myDocId = myDoc.id; // যেমন: 454488
                    String myCustomUid = myData['uID']?.toString() ?? '';
                    List<dynamic> mySoulmatesArray = myData['soulmates'] ?? [];

                    // হার্ড কন্ডিশন ১: কার্ডের মালিক যদি ইউজার নিজেই হয়
                    bool isCardOwner = (cardOwnerId == myDocId ||
                        cardOwnerId == myCustomUid ||
                        cardOwnerId == currentUser.uid ||
                        cardAuthUid == currentUser.uid ||
                        cardAuthUid == myDocId);

                    // হার্ড কন্ডিশন ২: ইউজারের নিজের সোলমেট লিস্টে (অ্যারেতে) পার্টনার বা কার্ডের ওনারের আইডি থাকতে হবে
                    bool isInSoulmateList =
                        (mySoulmatesArray.contains(partnerId) ||
                            mySoulmatesArray.contains(cardOwnerId) ||
                            mySoulmatesArray.contains(cardAuthUid));

                    // যদি এই শর্তগুলোর যেকোনো একটিও পূরণ না হয়, তবে সে পেজে ঢুকতে পারবে না
                    if (isCardOwner || isInSoulmateList) {
                      isAuthorized = true;
                    }
                  }
                } catch (e) {
                  debugPrint("❌ সিকিউরিটি ভ্যালিডেশন ত্রুটি: $e");
                }

                if (!context.mounted) return;

                // যদি অথরাইজড বা নিজের সোলমেট হয়, তবেই ডিটেইল পেজে যাবে
                if (isAuthorized) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SoulmateDetailPage(
                        soulmateData: data,
                        uIDValue: uIDValue,
                      ),
                    ),
                  );
                } else {
                  // অন্য কেউ ঢুকতে গেলে সাথে সাথে ব্লক করে মেসেজ দেখাবে
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text("Access Denied! This is not your soulmate."),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: Container(
                margin: const EdgeInsets.only(right: 12, top: 12),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text("Lv.$level",
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          const Spacer(),
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.amber, width: 2),
              image: DecorationImage(
                image: NetworkImage(data['partnerImage'] ?? ""),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              data['partnerName'] ?? "Unknown",
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text("Soulmate",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 15),
        ],
      ),
    );
  }

// 🔒 কার্ড যখন খালি থাকবে (লক আইকন শো করবে)
  Widget _buildEmptySoulmate() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_outline,
            color: Colors.white.withOpacity(0.25),
            size: 28,
          ),
          const SizedBox(height: 4),
          Icon(
            Icons.add,
            color: Colors.white.withOpacity(0.2),
            size: 18,
          ),
        ],
      ),
    );
  }

// ✅ রিলেশনশিপ ব্রেকআপ ডায়ালগ (পুরাতন লজিক অক্ষুণ্ণ রাখা হলো)
  void _showBreakupDialog(String partnerId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Sure end relationship ?",
            style: TextStyle(color: Colors.white, fontSize: 16)),
        content: const Text("End relationship need 50000 daimond",
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          TextButton(
              onPressed: () async {
                Navigator.pop(context);
                String response =
                    await SoulmateService().breakRelation(partnerId);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(response),
                    backgroundColor: Colors.pinkAccent));
              },
              child:
                  const Text("Yes", style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
  }

// ✅ ৫. প্রিমিয়াম ম্যারেজ হেডার (চারপাশে সমান গোল ফ্রেম সাইজ কন্ট্রোল ১০০% ফিক্সড + লাইফটাইম রিং অ্যানিমেশন ও শিমার শাইনিং - ক্রাশপ্রুফ ফিক্সড)
  Widget _buildMarriageHeader(
      BuildContext context,
      Map<String, dynamic> data,
      String myImg,
      String myFrame,
      Map<String, dynamic> rawMarriageDoc,
      bool isMe) {
    String ringIconUrl = data['ringIcon'] ??
        data['ringIconUrl'] ??
        "https://i.ibb.co/ring-sample.png";
    String partnerImg = data['partnerImage'] ?? data['partnerProfilePic'] ?? '';

    // 🔥 পার্টনারের ফ্রেমের জন্য সেফ চেক ও ফলব্যাক (ইরর হ্যান্ডেলিং সহ)
    String partnerFrame = (data['partnerFrameUrl'] ??
            data['activeFrameUrl'] ??
            data['partnerFrame'] ??
            data['activeFrame'] ??
            '')
        .toString();

    // 🔥 পার্টনারের সঠিক আইডি বা uID বের করার জন্য সেফ চেক
    String partnerUid = rawMarriageDoc['partnerAuthUID'] ??
        rawMarriageDoc['partnerUid'] ??
        rawMarriageDoc['partnerId'] ??
        data['partnerAuthUID'] ??
        data['partnerUid'] ??
        '';

    double avatarRadius = 45; // ছবির ব্যাসার্ধ
    double profileSize = avatarRadius * 2;

    // 🔥 [১ নম্বর কন্ট্রোল] লত্তি (.json) ফ্রেমের সাইজ কম-বেশি করার অপশন
    double lottieMultiplier = 3.1;

    // 🔥 [২ নম্বর কন্ট্রোল] সাধারণ ইমেজ (PNG/JPG) ফ্রেমের সাইজ কম-বেশি করার অপশন
    double imageMultiplier = 2.8;

    bool hasMyFrame =
        myFrame.trim().isNotEmpty && myFrame.trim().startsWith('http');
    bool hasPartnerFrame = partnerFrame.trim().isNotEmpty &&
        partnerFrame.trim().startsWith('http');

    // বর্তমান ইউজারের ফ্রেমের টাইপ অনুযায়ী ডায়নামিক সাইজ নির্ধারণ
    bool isMyFrameLottie = hasMyFrame && myFrame.contains('.json');
    double myVisualSize = hasMyFrame
        ? avatarRadius * (isMyFrameLottie ? lottieMultiplier : imageMultiplier)
        : profileSize;

    // পার্টনারের ফ্রেমের টাইপ অনুযায়ী ডায়নামিক সাইজ নির্ধারণ
    bool isPartnerFrameLottie =
        hasPartnerFrame && partnerFrame.contains('.json');
    double partnerVisualSize = hasPartnerFrame
        ? avatarRadius *
            (isPartnerFrameLottie ? lottieMultiplier : imageMultiplier)
        : profileSize;

    // =========================================================================
    // 🎯 [৩ নম্বর কন্ট্রোল] ২টি প্রোফাইল ছবির মাঝখানের দূরত্ব কমানো-বাড়ানোর জায়গা:
    //
    // 👉 ফ্রেম থাকলে: '25' সংখ্যাটি বাড়ালে (যেমন 35, 45) ছবি দুটি আরও কাছে আসবে,
    //    আর কমালে (যেমন 10, 0, -10) ছবি দুটি দূরে সরে যাবে।
    // 👉 ফ্রেম না থাকলে: '-12' সংখ্যাটি বাড়ালে (যেমন 0, 10) ছবি দুটি কাছে আসবে,
    //    আর কমালে (যেমন -20, -30) ছবি দুটি আরও দূরে সরে যাবে।
    // =========================================================================
    bool anyFrameActive = hasMyFrame || hasPartnerFrame;
    double overlapDistance = anyFrameActive ? 10 : -20;

    // টোটাল উইডথ ও হাইট হিসাব (ফ্রেম না থাকলে অযথা বাড়তি উচ্চতা নেবে না)
    double totalWidth = (myVisualSize + partnerVisualSize) - overlapDistance;
    double totalHeight =
        myVisualSize > partnerVisualSize ? myVisualSize : partnerVisualSize;

    return Container(
      padding: EdgeInsets.zero,
      alignment: Alignment.topCenter,
      constraints: BoxConstraints(maxHeight: totalHeight),
      child: SizedBox(
        width: totalWidth,
        height: totalHeight,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // ১. নিজের প্রোফাইল ছবি ও ফ্রেম
            Positioned(
              left: 0,
              child: GestureDetector(
                onTap: isMe ? _pickProfileImage : null,
                child: _buildUserWithFrame(myImg, myFrame, avatarRadius,
                    lottieMultiplier, imageMultiplier),
              ),
            ),

            // ২. পার্টনারের প্রোফাইল ছবি ও ফ্রেম (ক্লিক করলে পার্টনারের প্রোফাইলে যাওয়ার নিরাপদ ব্যবস্থা)
            Positioned(
              right: 0,
              child: GestureDetector(
                onTap: () async {
                  if (partnerUid.isNotEmpty) {
                    // সরাসরি প্রোফাইল পেজে পুশ করার জন্য নিরাপদ লজিক
                    String finalIdToPass = partnerUid;
                    try {
                      var userQuery = await FirebaseFirestore.instance
                          .collection('users')
                          .where('authUID', isEqualTo: partnerUid)
                          .limit(1)
                          .get();

                      if (userQuery.docs.isNotEmpty) {
                        finalIdToPass =
                            userQuery.docs.first.data()['uID']?.toString() ??
                                userQuery.docs.first.id;
                      }
                    } catch (e) {
                      debugPrint("❌ পার্টনার আইডি লোড করতে ব্যর্থ: $e");
                    }

                    if (!context.mounted) return;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ProfilePage(userId: finalIdToPass),
                      ),
                    );
                  }
                },
                child: _buildUserWithFrame(partnerImg, partnerFrame,
                    avatarRadius, lottieMultiplier, imageMultiplier),
              ),
            ),

            // 💍 ম্যারেজ রিং আইকন (সম্পূর্ণ সেফ ও লাইফটাইম অ্যানিমেটেড রিং উইজেট)
            Positioned(
              top: anyFrameActive ? 15 : 22,
              child: GestureDetector(
                onTap: () async {
                  String currentAuthUid =
                      FirebaseAuth.instance.currentUser?.uid ?? '';
                  String currentUserEmail =
                      FirebaseAuth.instance.currentUser?.email ?? '';

                  // ডাটাবেজ থেকে ইউজারের সমস্ত আইডি বা তথ্য ফেচ করে মিলিয়ে দেখা হচ্ছে
                  bool isOwner = false;

                  // ১. র ম্যাারেজ ডকুমেন্ট বা পাসের ডেটা থেকে চেক
                  List<String> possibleOwnerIds = [
                    rawMarriageDoc['myAuthUID'] ?? '',
                    rawMarriageDoc['authUID'] ?? '',
                    rawMarriageDoc['uid'] ?? '',
                    rawMarriageDoc['uID'] ?? '',
                    rawMarriageDoc['userId'] ?? '',
                    rawMarriageDoc['email'] ?? '',
                    data['myAuthUID'] ?? '',
                    data['authUID'] ?? '',
                    data['uid'] ?? '',
                    data['uID'] ?? '',
                    data['email'] ?? '',
                  ];

                  if (possibleOwnerIds.contains(currentAuthUid) ||
                      (currentUserEmail.isNotEmpty &&
                          possibleOwnerIds.contains(currentUserEmail))) {
                    isOwner = true;
                  }

                  // ২. যদি উপর্যুক্ত ফিল্ডে সরাসরি না থাকে, তবে users কালেকশন থেকে emai, authUID, uID, uid দিয়ে কনফার্ম চেক করা
                  if (!isOwner && currentAuthUid.isNotEmpty) {
                    try {
                      var userDocCheck = await FirebaseFirestore.instance
                          .collection('users')
                          .where('authUID', isEqualTo: currentAuthUid)
                          .limit(1)
                          .get();

                      if (userDocCheck.docs.isEmpty) {
                        userDocCheck = await FirebaseFirestore.instance
                            .collection('users')
                            .where('uid', isEqualTo: currentAuthUid)
                            .limit(1)
                            .get();
                      }

                      if (userDocCheck.docs.isNotEmpty) {
                        var uMap = userDocCheck.docs.first.data();
                        String dbUid = uMap['uid']?.toString() ?? '';
                        String dbAuthUid = uMap['authUID']?.toString() ?? '';
                        String dbCustomUid = uMap['uID']?.toString() ?? '';
                        String dbEmail = uMap['email']?.toString() ?? '';

                        // marriages ডকুমেন্টের বিভিন্ন ফিল্ডের সাথে মিলিয়ে দেখা
                        List<String> dbFieldsToCheck = [
                          rawMarriageDoc['myAuthUID']?.toString() ?? '',
                          rawMarriageDoc['authUID']?.toString() ?? '',
                          rawMarriageDoc['uid']?.toString() ?? '',
                          rawMarriageDoc['uID']?.toString() ?? '',
                          rawMarriageDoc['userId']?.toString() ?? '',
                          rawMarriageDoc['email']?.toString() ?? '',
                        ];

                        if (dbFieldsToCheck.contains(dbAuthUid) ||
                            dbFieldsToCheck.contains(dbUid) ||
                            dbFieldsToCheck.contains(dbCustomUid) ||
                            (dbEmail.isNotEmpty &&
                                dbFieldsToCheck.contains(dbEmail))) {
                          isOwner = true;
                        }
                      }
                    } catch (e) {
                      debugPrint("❌ ওনারশিপ চেক করতে ত্রুটি: $e");
                    }
                  }

                  // যদি ইউজার রিংয়ের আসল মালিক না হয়, তবে নিচের কোড রান করবে না এবং বটম শিট ওপেন হবে না
                  if (!isOwner) {
                    return;
                  }

                  String partnerAuthUID =
                      rawMarriageDoc['partnerAuthUID'] ?? '';

                  String marriageDocId = rawMarriageDoc['marriageId'] ??
                      rawMarriageDoc['id'] ??
                      rawMarriageDoc['docId'] ??
                      "${currentAuthUid}_$partnerAuthUID";

                  String finalMyName = '';
                  String finalMyImage = '';

                  try {
                    if (currentAuthUid.isNotEmpty) {
                      QuerySnapshot userQuery = await FirebaseFirestore.instance
                          .collection('users')
                          .where('uid', isEqualTo: currentAuthUid)
                          .limit(1)
                          .get();

                      if (userQuery.docs.isNotEmpty) {
                        var uData =
                            userQuery.docs.first.data() as Map<String, dynamic>;

                        finalMyName = uData['name'] ??
                            uData['username'] ??
                            uData['nickName'] ??
                            '';
                        finalMyImage = uData['profilePic'] ??
                            uData['image'] ??
                            uData['avatar'] ??
                            '';
                      }
                    }
                  } catch (e) {
                    // ক্যাচ ব্লক
                  }

                  if (finalMyName.trim().isEmpty) {
                    finalMyName =
                        FirebaseAuth.instance.currentUser?.displayName ?? '';
                  }
                  if (finalMyImage.trim().isEmpty) {
                    finalMyImage =
                        FirebaseAuth.instance.currentUser?.photoURL ?? '';
                  }

                  if (finalMyName.trim().isEmpty) {
                    finalMyName = data['name'] ?? data['username'] ?? '';
                  }

                  if (finalMyName.trim().isEmpty) {
                    finalMyName = "User";
                  }

                  finalMyName = finalMyName.trim();
                  finalMyImage = finalMyImage.trim();

                  _showDivorceBottomSheet(
                    context: context,
                    marriageData: rawMarriageDoc,
                    marriageDocId: marriageDocId,
                    myName: finalMyName,
                    myImage: finalMyImage,
                  );
                },
                child: _InfiniteRingAnimator(
                  ringIconUrl: ringIconUrl,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserWithFrame(String imageUrl, String frameUrl, double radius,
      double lottieMultiplier, double imageMultiplier) {
    double profileSize = radius * 2;

    bool hasFrame =
        frameUrl.trim().isNotEmpty && frameUrl.trim().startsWith('http');
    bool isLottie = hasFrame && frameUrl.contains('.json');
    double boxSize = hasFrame
        ? radius * (isLottie ? lottieMultiplier : imageMultiplier)
        : profileSize;

    String validImageUrl = imageUrl.trim().isEmpty
        ? "https://i.ibb.co/empty.png"
        : imageUrl.trim();

    return SizedBox(
      width: boxSize,
      height: boxSize,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // ✅ প্রোফাইল গোল ছবি (CachedNetworkImage দিয়ে ক্যাশ করা)
          ClipOval(
            child: CachedNetworkImage(
              imageUrl: validImageUrl,
              width: profileSize,
              height: profileSize,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                width: profileSize,
                height: profileSize,
                color: Colors.white10,
              ),
              errorWidget: (context, url, error) => Container(
                width: profileSize,
                height: profileSize,
                color: Colors.white12,
                child: const Icon(Icons.person, color: Colors.white54),
              ),
            ),
          ),

          // ✅ রিয়েল-টাইম প্রোফাইল ফ্রেম (ইমেজ ফ্রেমও CachedNetworkImage দিয়ে ক্যাশ করা)
          if (hasFrame)
            IgnorePointer(
              child: SizedBox(
                width: boxSize,
                height: boxSize,
                child: isLottie
                    ? Lottie.network(
                        frameUrl.trim(),
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox(),
                      )
                    : ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: frameUrl.trim(),
                          width: boxSize,
                          height: boxSize,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) =>
                              const SizedBox(),
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }

// 💔 ম্যারেজ ডিটেইলস এবং ডিভোর্স বটম শিট (পপআপ বার)
  void _showDivorceBottomSheet({
    required BuildContext context,
    required Map<String, dynamic> marriageData,
    required String marriageDocId,
    required String myName,
    required String myImage,
  }) {
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;
    final FirebaseAuth _auth = FirebaseAuth.instance;

    // বিয়ের তারিখ ফরম্যাট করা
    String marriageDate = "Unknown";
    if (marriageData['marriedAt'] != null) {
      Timestamp timestamp = marriageData['marriedAt'];
      marriageDate =
          DateFormat('dd MMM yyyy, hh:mm a').format(timestamp.toDate());
    }

    // 👥 পার্টনারের তথ্য
    String partnerAuthUID = marriageData['partnerAuthUID'] ?? '';
    String partnerName = marriageData['partnerName'] ?? 'Partner';
    String partnerImage = marriageData['partnerImage'] ?? '';
    String ringName = marriageData['ringName'] ?? 'Wedding Ring';

// 💎 কাপল XP হিসাব
    int totalDiamonds =
        marriageData['totalDiamonds'] ?? marriageData['coupleDiamonds'] ?? 0;
    int coupleXp = marriageData['coupleXp'] ?? (totalDiamonds ~/ 200);

    String currentUid = _auth.currentUser?.uid ?? '';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors
          .transparent, // ব্যাকগ্রাউন্ড ট্রান্সপারেন্ট রাখতে হবে যাতে গ্রেডিয়েন্ট কর্নার দেখা যায়
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, setState) {
            return Container(
              decoration: BoxDecoration(
                // 🌈 ৩/৪ টি কালারের মিক্সড লাক্সারি গ্রেডিয়েন্ট ডিজাইন (Black, Deep Purple, Dark Red, Dark Grey)
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF1a001a), // ডিপ পার্পল/ম্যাজেন্টা শেড
                    Color(0xFF2b0909), // ডার্ক রেড/মেরুন শেড
                    Color(0xFF0F0F0F), // রিচ ব্ল্যাক
                    Color(0xFF000000), // পিওর ব্ল্যাক
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(25)),
                border: Border.all(
                  color: Colors.amber.withOpacity(
                      0.3), // চারপাশে একটি হালকা গোল্ডেন বর্ডার লাক্সারি লুক দেওয়ার জন্য
                  width: 1.5,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                          color: Colors.amber[700],
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    const SizedBox(height: 20),
                    Text("💍 $ringName 💍",
                        style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),

                    // 👥 ২ জনের ছবি ও নাম পাশাপাশি গ্রাফিক্স
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // 👤 নিজের প্রোফাইল (বাম পাশে)
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 35,
                                backgroundColor: Colors.grey[900],
                                child: ClipOval(
                                  child: myImage.trim().isEmpty
                                      ? const Icon(Icons.person,
                                          color: Colors.white, size: 35)
                                      : CachedNetworkImage(
                                          imageUrl: myImage.trim(),
                                          width: 70,
                                          height: 70,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: Center(
                                              child: CircularProgressIndicator(
                                                strokeWidth: 1.5,
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ),
                                          errorWidget:
                                              (context, error, stackTrace) =>
                                                  const Icon(Icons.person,
                                                      color: Colors.white,
                                                      size: 35),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                myName,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                              ),
                            ],
                          ),
                        ),

                        // ❤️ মাঝখানের লাভ আইকন এবং নিচে XP ব্যাজ
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 5),
                              child: Icon(Icons.favorite,
                                  color: Colors.red, size: 35),
                            ),
                            const SizedBox(height: 6),
                            // গোল্ডেন মিক্স কালার ডিজাইনযুক্ত XP টেক্সট
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  Color(0xFFFFD700),
                                  Color(0xFFFF4500),
                                  Color(0xFF00FFFF)
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ).createShader(bounds),
                              child: Text(
                                "XP : $coupleXp",
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // 👥 পার্টনারের প্রোফাইল (ডান পাশে)
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 35,
                                backgroundColor: Colors.grey[900],
                                child: ClipOval(
                                  child: partnerImage.trim().isEmpty
                                      ? const Icon(Icons.person,
                                          color: Colors.white, size: 35)
                                      : CachedNetworkImage(
                                          imageUrl: partnerImage.trim(),
                                          width: 70,
                                          height: 70,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: Center(
                                              child: CircularProgressIndicator(
                                                strokeWidth: 1.5,
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ),
                                          errorWidget:
                                              (context, error, stackTrace) =>
                                                  const Icon(Icons.person,
                                                      color: Colors.white,
                                                      size: 35),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                partnerName,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),

                    // 🗓️ বিয়ের তারিখ সেকশন
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 15, vertical: 10),
                      decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.calendar_month,
                              color: Colors.pinkAccent, size: 20),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              "Marriage Date: $marriageDate",
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),

                    // 💔 ডিভোর্স বাটন লজিক (১০০% ফিক্সড এবং হ্যাং ইস্যু মুক্ত)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      icon: const Icon(Icons.heart_broken, color: Colors.white),
                      label: const Text("Divorce Cost(100k 💎)",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                      onPressed: () async {
                        if (currentUid.isEmpty) return;

                        bool confirm = await showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                  backgroundColor: Colors.grey[900],
                                  title: const Text("Divorce Confirmation",
                                      style: TextStyle(color: Colors.white)),
                                  content: const Text(
                                      "Are You Sure? 100k Diamonds will be deducted.",
                                      style: TextStyle(color: Colors.grey)),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text("No")),
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text("Yes",
                                            style:
                                                TextStyle(color: Colors.red))),
                                  ]),
                            ) ??
                            false;

                        if (confirm) {
                          // ⏳ লোডিং ডায়ালগ ওপেন
                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (context) => const Center(
                                child: CircularProgressIndicator(
                                    color: Colors.redAccent)),
                          );

                          try {
                            // ১. সঠিক ইউজার ডকুমেন্ট খোঁজা (where কুয়েরি দিয়ে)
                            QuerySnapshot userQuery = await _firestore
                                .collection('users')
                                .where('uid', isEqualTo: currentUid)
                                .limit(1)
                                .get();

                            if (userQuery.docs.isEmpty) {
                              throw "User document not found in database!";
                            }

                            DocumentReference userRef =
                                userQuery.docs.first.reference;

                            // ২. ডায়মন্ড চেক এবং কাটা (Transaction)
                            await _firestore
                                .runTransaction((transaction) async {
                              DocumentSnapshot userSnapshot =
                                  await transaction.get(userRef);

                              if (!userSnapshot.exists) {
                                throw "User snapshot does not exist!";
                              }

                              var uData =
                                  userSnapshot.data() as Map<String, dynamic>;
                              int currentDiamonds = uData['diamonds'] ?? 0;

                              if (currentDiamonds < 100000) {
                                throw "Insufficient Diamonds! You need 100k 💎";
                              }

                              transaction.update(userRef, {
                                'diamonds': currentDiamonds - 100000,
                              });
                            });

                            // ৩. দুইজনের ম্যারেজ রেকর্ড মুছে ফেলা (আপনার এবং পার্টনারের)
                            WriteBatch batch = _firestore.batch();
                            batch.delete(_firestore
                                .collection('marriages')
                                .doc(currentUid));
                            if (partnerAuthUID.isNotEmpty) {
                              batch.delete(_firestore
                                  .collection('marriages')
                                  .doc(partnerAuthUID));
                            }
                            await batch.commit();

                            // ৪. সাবধানে ডায়ালগ এবং বটম শিট বন্ধ করা
                            Navigator.pop(context); // প্রথমে লোডিং ডায়ালগ বন্ধ
                            Navigator.pop(context); // এরপর বটম শিট বন্ধ

                            // ۵. সাকসেস মেসেজ
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      "💔 Divorce Completed Successfully! 100k 💎 Charged."),
                                  backgroundColor: Colors.green),
                            );
                          } catch (e) {
                            // এরর হলেও যাতে হ্যাং না হয়, সেজন্য লোডিংটা বন্ধ করতে হবে
                            Navigator.pop(context);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text("❌ Error: $e"),
                                  backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class RainbowCascadePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // ১. একদম ডিপ ব্ল্যাক ও ভায়োলেট কালার দিয়ে ফুল স্ক্রিন বেস ফিল করা
    final Rect rect = Rect.fromLTWH(0, 0, size.width, size.height);
    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFF070510), // খুব গাঢ় ডিপ ব্ল্যাক-পার্পল
        Color(0xFF030206), // নিরেট কালো
        Color(0xFF0A0612),
      ],
    ).createShader(rect);
    canvas.drawRect(rect, paint);

    // ২. ছবির বাম পাশের মতো প্রিমিয়াম নিয়ন পার্পল/ভায়োলেট গ্লো কার্ভ (Soft Glowing Wave)
    final Paint glowPaint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter =
          const MaskFilter.blur(BlurStyle.normal, 60); // হালকা ব্লার ইফেক্ট

    // বাম পাশের প্রধান পার্পল গ্লো
    glowPaint.shader = RadialGradient(
      center: const Alignment(-0.8, -0.3),
      radius: 0.9,
      colors: [
        const Color(0xFF8B00FF).withOpacity(0.55), // উজ্জ্বল ভায়োলেট/পার্পল
        const Color(0xFF4A00E0).withOpacity(0.3), // ডিপ ব্লু-পার্পল
        Colors.transparent,
      ],
    ).createShader(rect);

    canvas.drawCircle(Offset(size.width * 0.1, size.height * 0.3),
        size.width * 0.5, glowPaint);

    // ৩. মাঝখান থেকে ডানপাশের দিকে ছড়ানো ডিপ ব্লু এবং রয়্যাল পার্পল শ্যাডো
    final Paint secondaryGlow = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80);

    secondaryGlow.shader = RadialGradient(
      center: const Alignment(-0.2, 0.4),
      radius: 1.1,
      colors: [
        const Color(0xFF3F00FF).withOpacity(0.25), // রয়্যাল ব্লু আভা
        const Color(0xFF150033).withOpacity(0.15),
        Colors.transparent,
      ],
    ).createShader(rect);

    canvas.drawCircle(Offset(size.width * 0.3, size.height * 0.7),
        size.width * 0.7, secondaryGlow);

    // ৪. ছবির ফিনিশিংয়ের সাথে মিল রেখে অত্যন্ত সূক্ষ্ম ও মিহি কিছু স্পার্কল/তারকা (যা দেখতে রিয়েলিস্টিক গ্লাস ফিলের মতো লাগে)
    final random = math.Random(42);
    for (int i = 0; i < 40; i++) {
      final double x = random.nextDouble() * size.width;
      final double y = random.nextDouble() * size.height;
      final double starSize = random.nextDouble() * 1.5;

      paint.shader = null;
      paint.color = Colors.white.withOpacity(random.nextDouble() * 0.25);
      canvas.drawCircle(Offset(x, y), starSize, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// 🔄 শতভাগ নিরাপদ ও ক্রাশপ্রুফ ইনফিনিট লুপ রিং অ্যানিমেটর উইজেট (Assertion Error Fixed)
class _InfiniteRingAnimator extends StatefulWidget {
  final String ringIconUrl;
  const _InfiniteRingAnimator({required this.ringIconUrl});

  @override
  State<_InfiniteRingAnimator> createState() => _InfiniteRingAnimatorState();
}

class _InfiniteRingAnimatorState extends State<_InfiniteRingAnimator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double val = _controller.value;

        // সেফটি ক্যালকুলেশন যাতে অপাসিটি বা সাইজ কোনোভাবেই ০ এবং ১ এর সীমানা পার হয়ে এরর না দেয়
        double sineValue = sin(val * pi * 2);
        double scale = 1.0 + (0.05 * sineValue);
        double glowOpacity = (0.3 + (0.3 * sineValue)).clamp(0.0, 1.0);

        return Transform.scale(
          scale: scale,
          child: Container(
            width: 65,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withOpacity(glowOpacity),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipOval(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CachedNetworkImage(
                    imageUrl: widget.ringIconUrl,
                    width: 60,
                    height: 55,
                    fit: BoxFit.contain,
                    placeholder: (context, url) => const SizedBox(
                      width: 20,
                      height: 20,
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    errorWidget: (context, error, stackTrace) {
                      return const Icon(Icons.favorite,
                          color: Colors.pink, size: 30);
                    },
                  ),
                  // ✨ সেফ শিমার শাইনিং ইফেক্ট
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment(
                        (val * 4.0) - 2.0,
                        0.0,
                      ),
                      child: Container(
                        width: 15,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withOpacity(0.0),
                              Colors.white.withOpacity(0.4),
                              Colors.white.withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
