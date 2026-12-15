import 'dart:math'; // নতুন বক্স লজিকের জন্য
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pagla_chat/pk_battle_feature.dart';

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

  // ২. গিফট প্রসেসিং (সোলমেট রিকোয়েস্ট, লাকি গিফট ৭০% রিটার্ন ও PK স্কোর লজিকসহ)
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
    bool isBox = (gift.containsKey('gifts') && gift['gifts'] is List) ||
        (gift.containsKey('isBoxSend') && gift['isBoxSend'] == true);

    Map<String, dynamic> finalGiftData = gift;

    int unitPrice = 0;
    if (gift.containsKey('boxPrice') && gift['boxPrice'] != null) {
      unitPrice = (gift['boxPrice'] ?? 0) as int;
    } else {
      unitPrice = (gift['price'] ?? 0) as int;
    }

    int effectiveUnitPrice = unitPrice;

    if (gift.containsKey('gifts') && gift['gifts'] is List) {
      List<dynamic> giftsInBox = gift['gifts'];
      if (giftsInBox.isNotEmpty) {
        final randomGift = pickRandomGiftFromBox(giftsInBox);
        finalGiftData = Map<String, dynamic>.from(randomGift);
        effectiveUnitPrice = (randomGift['price'] ?? 0).toInt();
        finalGiftData['boxPrice'] = unitPrice;
        finalGiftData['isBoxSend'] = true;
      }
    } else if (isBox) {
      effectiveUnitPrice = (gift['price'] ?? 0).toInt();
    }
    // ---------------------

    final int totalPrice = unitPrice * count;
    final int effectiveTotalPrice = effectiveUnitPrice * count;
    final Map<String, int> split = calculateSplit(effectiveTotalPrice);

    final bool isLucky = gift['isLuckyGift'] == true ||
        finalGiftData['isLuckyGift'] == true ||
        gift['tabType']?.toString().toLowerCase() == 'lucky' ||
        finalGiftData['tabType']?.toString().toLowerCase() == 'lucky';

    // লাকি গিফট ৫০০ ডায়মন্ড বা তার বেশি হলে সেন্ডার ৭০% ডায়মন্ড রিটার্ন ব্যাক পাবে
    final int luckyReturnDiamonds =
        (isLucky && totalPrice >= 500) ? (totalPrice * 0.70).floor() : 0;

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
      'totalPrice': totalPrice,
      'luckyReturnDiamonds': luckyReturnDiamonds,
      'giftPrice': effectiveTotalPrice,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'isLuckyGift': isLucky,
      'comboKey': comboKey,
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

    await batch.commit();

    // ঙ. PK চালু থাকলে যে রুমে গিফট হচ্ছে সেই রুমের স্কোরে ডায়মন্ড যোগ করা
    if (effectiveTotalPrice > 0) {
      final roomSnap = await roomRef.get();
      final rData = roomSnap.data() as Map<String, dynamic>?;
      final bool isPkActive = rData?['isPKActive'] == true;
      final Map<String, dynamic>? activePk =
          rData?['activePk'] is Map<String, dynamic>
              ? rData!['activePk'] as Map<String, dynamic>
              : null;
      final String rivalId = (activePk?['rivalRoomId'] ?? '').toString().trim();

      if (isPkActive && rivalId.isNotEmpty) {
        await PkFirestoreSyncService.addScoreToBattle(
          myRoomId: roomId,
          rivalRoomId: rivalId,
          giftRoomId: roomId,
          points: effectiveTotalPrice,
        );
      }
    }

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