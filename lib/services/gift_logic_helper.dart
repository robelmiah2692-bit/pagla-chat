import 'dart:math'; // নতুন বক্স লজিকের জন্য
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class GiftLogicHelper {
  // ১. ডায়মন্ড ভাগাভাগি লজিক (১০% রিসিভার, ০২% রুম ওনার)
  static Map<String, int> calculateSplit(int totalPrice) {
    return {
      'userShare': (totalPrice * 0.10).floor(),
      'ownerShare': (totalPrice * 0.02).floor(),
    };
  }

  // --- NEW BOX LOGIC --- (নতুন যোগ করা হয়েছে)
  static Map<String, dynamic> pickRandomGiftFromBox(List<dynamic> giftsInBox) {
    final _random = Random();
    final randomList = List.from(giftsInBox)..shuffle(_random);
    return randomList.first;
  }
  // ---------------------

  // ২. গিফট প্রসেসিং (সোলমেট রিকোয়েস্ট ও লাকি গিফট ৭০% রিটার্ন লজিকসহ)
  static Future<int> processGift({
    required String senderAuthId, // লগইন করা ইউজারের লম্বা uID
    required String targetAuthId, // রিসিভারের লম্বা uID
    required Map<String, dynamic> gift,
    required int count,
    required String roomId,
    required String senderName,
    required String? roomOwnerAuthId, // রুম ওনারের লম্বা uID
    required String senderImage,
    required String receiverImage,
    required String giftName,
  }) async {
    // --- FIXED BOX LOGIC ---
    // চেক করা এটি বক্স কি না অথবা ভেতর থেকে বক্সের প্রাইস পাঠানো হয়েছে কি না
    bool isBox = (gift.containsKey('gifts') && gift['gifts'] is List) ||
        (gift.containsKey('isBoxSend') && gift['isBoxSend'] == true);

    Map<String, dynamic> finalGiftData = gift;

    // বক্স হলে বক্সের নিজস্ব দাম (boxPrice বা মূল price) ধরবে, অন্যথায় সাধারণ গিফটের দাম
    int unitPrice = 0;
    if (gift.containsKey('boxPrice') && gift['boxPrice'] != null) {
      unitPrice = (gift['boxPrice'] ?? 0) as int;
    } else {
      unitPrice = (gift['price'] ?? 0) as int;
    }

    int effectiveUnitPrice = unitPrice;

    if (gift.containsKey('gifts') && gift['gifts'] is List) {
      // যদি রিসিভ করা অবজেক্টটি সরাসরি মেইন বক্স হয়, তবে ভেতর থেকে রেন্ডম গিফট বেছে নেব
      List<dynamic> giftsInBox = gift['gifts'];
      if (giftsInBox.isNotEmpty) {
        final randomGift = pickRandomGiftFromBox(giftsInBox);
        finalGiftData = Map<String, dynamic>.from(randomGift);
        // স্ক্রিন বা ব্যানারের জন্য ভেতরের গিফটের দাম নেব, কিন্তু সেন্ডারের ডায়মন্ড কাটার সময় unitPrice (বক্সের দাম) অপরিবর্তিত থাকবে!
        effectiveUnitPrice = (randomGift['price'] ?? 0).toInt();

        // ভেতরের ডেটাতে বক্সের প্রাইসটা যুক্ত করে দেব যাতে ব্যানার বা অন্য কোথাও মিস না হয়
        finalGiftData['boxPrice'] = unitPrice;
        finalGiftData['isBoxSend'] = true;
      }
    } else if (isBox) {
      // যদি অলরেডি ভেতর থেকে রেন্ডম গিফট পাঠানো হয়ে থাকে, তবে কার্যকর দাম হবে ভেতরের গিফটের নিজস্ব দাম
      effectiveUnitPrice = (gift['price'] ?? 0).toInt();
    }
    // ---------------------

    final int totalPrice =
        unitPrice * count; // 🔑 সেন্ডারের কাছ থেকে কাটার মোট দাম (সবসময় বক্সের দাম অনুযায়ী কাটবে!)
    final int effectiveTotalPrice =
        effectiveUnitPrice * count; // রিসিভার বা রুমের ডায়মন্ড যোগ হওয়ার কার্যকর দাম
    final Map<String, int> split = calculateSplit(effectiveTotalPrice);

    final bool isLucky = gift['isLuckyGift'] == true ||
        finalGiftData['isLuckyGift'] == true ||
        gift['tabType']?.toString().toLowerCase() == 'lucky' ||
        finalGiftData['tabType']?.toString().toLowerCase() == 'lucky';

    // লাকি গিফট ৫০০ ডায়মন্ড বা তার বেশি হলে সেন্ডার ৭০% ডায়মন্ড রিটার্ন ব্যাক পাবে
    final int luckyReturnDiamonds =
        (isLucky && totalPrice >= 500) ? (totalPrice * 0.70).floor() : 0;

    // 🛠️ সেন্ডারের লেটেস্ট ব্যাজ ও লেভেল ফেচ করে নেওয়া, যাতে মেসেজে সঠিক ডেটা থাকে
    DocumentSnapshot senderDocSnap = await FirebaseFirestore.instance
        .collection('users')
        .doc(senderAuthId)
        .get();

    Map<String, dynamic> senderData = senderDocSnap.exists
        ? (senderDocSnap.data() as Map<String, dynamic>)
        : {};

    WriteBatch batch = FirebaseFirestore.instance.batch();

    // ক. সেন্ডারের একাউন্ট আপডেট (আসল দাম কাটা + লাকি গিফট ৫০০+ হলে ৭০% রিটার্ন যোগ)
    if (unitPrice > 0 || luckyReturnDiamonds > 0) {
      DocumentReference senderRef =
          FirebaseFirestore.instance.collection('users').doc(senderAuthId);
      final int netDiamondChange = -totalPrice + luckyReturnDiamonds;
      batch.update(senderRef, {
        'diamonds': FieldValue.increment(netDiamondChange),
        'totalSpent': FieldValue.increment(totalPrice),
        if (luckyReturnDiamonds > 0)
          'luckyReturnedDiamonds': FieldValue.increment(luckyReturnDiamonds),
      });
    }

    // খ. রুমের তথ্য আপডেট (লাস্ট গিফট ব্যানার এবং টোটাল ডায়মন্ড)
    DocumentReference roomRef =
        FirebaseFirestore.instance.collection('rooms').doc(roomId);

    final String resolvedGiftName =
        (finalGiftData['name'] ?? gift['name'] ?? giftName).toString();

    final String comboKey =
        '${senderAuthId}_${finalGiftData['id'] ?? gift['id'] ?? resolvedGiftName}';

    Map<String, dynamic> giftBanner = {
      'id': finalGiftData['id'],
      'name': resolvedGiftName,
      'image': finalGiftData['image'] ??
          finalGiftData['profilePic'] ??
          finalGiftData['icon'],
      'senderAuthId': senderAuthId,
      'senderName': senderName,
      'senderImage': senderImage,
      'receiverImage': receiverImage,
      'targetAuthId': targetAuthId,
      'count': count,
      'totalPrice': totalPrice, // সেন্ডারের কত কাটল
      'luckyReturnDiamonds': luckyReturnDiamonds, // লাকি গিফট রিটার্ন ব্যাক (যদি থাকে)
      'giftPrice': effectiveTotalPrice, // রেন্ডম গিফটের কার্যকর মোট মূল্য
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'isLuckyGift': isLucky,
      'comboKey': comboKey,
      // 🛠 ব্যাজ ও লেভেলের ফিল্ডগুলো এখানে যুক্ত করে দেওয়া হলো
      'vip_xp': senderData['vip_xp'] ?? 0,
      'vip_expiry': senderData['vip_expiry'] ?? 0,
      'totalActiveXp':
          senderData['totalActiveXp'] ?? senderData['active_xp'] ?? 0,
      'totalGiftXp': senderData['totalGiftXp'] ?? senderData['gift_xp'] ?? 0,
      'hasPremiumCard':
          senderData['hasPremiumCard'] ?? senderData['isPremium'] ?? false,
      'isAgent': senderData['isAgent'] ?? false,
      'isVerified': senderData['isVerified'] ?? false,
      'isOfficial': senderData['isOfficial'] ?? false,
    };

    batch.update(roomRef, {
      'last_gift': giftBanner,
      'totalDiamonds': FieldValue.increment(effectiveTotalPrice),
    });

    // গ. রিসিভারের একাউন্টে যোগ করা
    if (targetAuthId != 'All Room' && targetAuthId != 'All Mic') {
      DocumentReference targetRef =
          FirebaseFirestore.instance.collection('users').doc(targetAuthId);
      int userAmount = split['userShare'] ?? 0;
      batch.update(targetRef, {
        'diamonds': FieldValue.increment(userAmount),
        'receivedDiamonds': FieldValue.increment(effectiveTotalPrice),
      });
    }

    // ঘ. রুম ওনারের একাউন্টে যোগ করা
    if (roomOwnerAuthId != null &&
        roomOwnerAuthId.isNotEmpty &&
        unitPrice > 0) {
      DocumentReference ownerRef =
          FirebaseFirestore.instance.collection('users').doc(roomOwnerAuthId);
      int ownerAmount = split['ownerShare'] ?? 0;
      batch.update(ownerRef, {'diamonds': FieldValue.increment(ownerAmount)});
    }

    // ট্রানজেকশন সম্পন্ন করা
    await batch.commit();
    return luckyReturnDiamonds;
  }

  // ৩. সিটে থাকা ইউজারদের ফিল্টার (সংশোধিত ভার্সন)
  static List getAllMicUsers(List<dynamic> currentSeats) {
    List micUsers = [];

    for (var seat in currentSeats) {
      if (seat != null &&
          seat['isOccupied'] == true &&
          seat['uID'] != null &&
          seat['uID'].toString() != "0" &&
          seat['uID'].toString().isNotEmpty) {
        String longID =
            seat['authUID']?.toString() ?? seat['uID_long']?.toString() ?? "";
        String shortID = seat['uID']?.toString() ?? "0";

        micUsers.add({
          'authUID': longID,
          'displayID': shortID,
          'name': seat['name'] ?? seat['userName'] ?? 'Unknown',
          'photoUrl': seat['profilePic'] ?? seat['userImage'] ?? '',
        });
      }
    }
    return micUsers;
  }

  // ৪. গিফট ব্যানার ডিজাইন (UI)
  static Widget buildGiftSuccessBanner({
    required BuildContext context,
    required Map<String, dynamic> bannerData,
    required VoidCallback onShare,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient:
            const LinearGradient(colors: [Colors.deepPurple, Colors.pink]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("🌟 TOP CHARMING 🌟",
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _bannerUserCircle(bannerData['senderName'] ?? "User", "SENDER"),
              Column(
                children: [
                  Image.network(bannerData['image'] ?? "",
                      width: 50,
                      height: 50,
                      errorBuilder: (c, e, s) =>
                          const Icon(Icons.card_giftcard, color: Colors.white)),
                  Text("x${bannerData['count']}",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              _bannerUserCircle(
                  bannerData['targetAuthId'].toString() == "All Room"
                      ? "Room"
                      : "Receiver",
                  "TARGET"),
            ],
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onShare,
            icon: const Icon(Icons.share, color: Colors.white, size: 16),
            label: const Text("Share to Story",
                style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  static Widget _bannerUserCircle(String name, String label) {
    return Column(
      children: [
        const CircleAvatar(
            radius: 20,
            backgroundColor: Colors.white24,
            child: Icon(Icons.person, color: Colors.white)),
        const SizedBox(height: 5),
        Text(name,
            style: const TextStyle(color: Colors.white, fontSize: 11),
            overflow: TextOverflow.ellipsis),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 8)),
      ],
    );
  }

  // ৫. টার্গেট সিলেক্টর পপআপ (displayID ব্যবহার করে সংশোধিত)
  static void showTargetSelector({
    required BuildContext context,
    required List micUsers,
    required Function(String authUID, String name) onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return ListView.builder(
          shrinkWrap: true,
          itemCount: micUsers.length,
          itemBuilder: (context, index) {
            final user = micUsers[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage: user['photoUrl'].toString().isNotEmpty
                    ? NetworkImage(user['photoUrl'])
                    : null,
                child: user['photoUrl'].toString().isEmpty
                    ? const Icon(Icons.person)
                    : null,
              ),
              title: Text(user['name'],
                  style: const TextStyle(color: Colors.white)),
              subtitle: Text("User ID: ${user['displayID']}",
                  style: const TextStyle(color: Colors.white54, fontSize: 10)),
              onTap: () {
                onSelected(user['authUID'], user['name']);
                Navigator.pop(context);
              },
            );
          },
        );
      },
    );
  }
}