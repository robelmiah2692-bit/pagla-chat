import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:pagla_chat/pages/agency_recharge_page.dart';
import 'package:pagla_chat/widgets/app_loading_widgets.dart';

class AgentTransferPage extends StatefulWidget {
  const AgentTransferPage({super.key});

  @override
  State<AgentTransferPage> createState() => _AgentTransferPageState();
}

class _AgentTransferPageState extends State<AgentTransferPage> {
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  Map<String, dynamic>? foundUser;
  String? receiverFirestoreId;
  bool isLoading = false;

  // 🔴 [নতুন যুক্ত করা স্টেট]: সার্চ ও ট্রান্সফারিং লোডিং আলাদা রাখার জন্য
  bool isSearching = false;
  bool isTransferring = false;
  // 🔴 [নতুন যুক্ত করা স্টেট শেষ]

  final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

  // ইউজার ডাটা সার্চ লজিক ঠিক করা হয়েছে
  void searchUser(String input) async {
    if (input.isEmpty) return;

    setState(() {
      isLoading = true;
      // 🔴 [মার্ক করা অংশ]: সার্চিং লোডিং শুরু
      isSearching = true;
      isTransferring = false;
      // 🔴 [মার্ক করা অংশ শেষ]
      foundUser = null;
      receiverFirestoreId = null;
    });

    try {
      // ১. সরাসরি ডকুমেন্ট আইডি (Firestore Doc ID) দিয়ে চেক
      var directDoc =
          await FirebaseFirestore.instance.collection('users').doc(input).get();
      if (directDoc.exists) {
        _processFoundUser(
            directDoc.data() as Map<String, dynamic>, directDoc.id);
        return;
      }

      // ২. অন্যান্য ফিল্ড (uID, email, authUID) দিয়ে চেক
      List<String> fields = ['uID', 'email', 'authUID', 'uid'];
      for (var field in fields) {
        var queryRes = await FirebaseFirestore.instance
            .collection('users')
            .where(field, isEqualTo: input)
            .limit(1)
            .get();

        if (queryRes.docs.isNotEmpty) {
          _processFoundUser(queryRes.docs.first.data(), queryRes.docs.first.id);
          return;
        }
      }

      if (mounted) {
        setState(() {
          isLoading = false;
          isSearching = false;
        });
      }
      _showSnackBar("User not found!", isError: true);
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          isSearching = false;
        });
      }
      _showSnackBar("Error searching user: $e", isError: true);
    }
  }

  void _processFoundUser(Map<String, dynamic> userData, String docId) {
    bool isTargetAgent = userData['isAgent'] ?? false;
    String myAuthUID = FirebaseAuth.instance.currentUser?.uid ?? "";
    bool isMe = (userData['authUID'] == myAuthUID);

    if (isTargetAgent && !isMe) {
      if (mounted) {
        setState(() {
          isLoading = false;
          isSearching = false;
        });
      }
      _showSnackBar("You cannot send diamonds to another agent!",
          isError: true);
    } else {
      if (mounted) {
        setState(() {
          foundUser = userData;
          receiverFirestoreId = docId;
          isLoading = false;
          isSearching = false;
        });
      }
    }
  }

  Future<void> confirmTransfer() async {
    if (foundUser == null ||
        _amountController.text.isEmpty ||
        receiverFirestoreId == null ||
        isTransferring) return;

    int amount = int.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      _showSnackBar("Enter a valid amount", isError: true);
      return;
    }

    if (mounted) {
      setState(() {
        isLoading = true;
        // 🔴 [মার্ক করা অংশ]: ডায়মন্ড সেন্ড হওয়ার সময় TRANSFERRING লোডিং শুরু
        isTransferring = true;
        isSearching = false;
        // 🔴 [মার্ক করা অংশ শেষ]
      });
    }

    try {
      // ১. এজেন্টকে খুঁজে বের করা
      var agentQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('authUID', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .limit(1)
          .get();

      if (agentQuery.docs.isEmpty) throw Exception("Agent record not found!");

      DocumentReference senderRef = agentQuery.docs.first.reference;
      String agentDocId = agentQuery.docs.first.id;
      DocumentReference receiverRef = FirebaseFirestore.instance
          .collection('users')
          .doc(receiverFirestoreId!);

      // চেক করা হচ্ছে এটি ঠিক ৩০,০০০ ডায়মন্ডের প্রিমিয়াম কার্ড প্যাকেজ কিনা
      bool isPremiumCardPackage = (amount == 30000);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        DocumentSnapshot senderSnap = await transaction.get(senderRef);
        if (!senderSnap.exists) throw Exception("Agent data not found!");

        int currentAgencyWallet =
            (senderSnap.get('agency_wallet') ?? 0).toInt();
        if (currentAgencyWallet < amount)
          throw Exception("Insufficient balance!");

        // এজেন্টের ওয়ালেট থেকে অ্যামাউন্ট কাটা হবে
        transaction
            .update(senderRef, {'agency_wallet': currentAgencyWallet - amount});

        int earnedXP = 0;
        String notificationText = "";
        String chatLastMsg = "";

        if (isPremiumCardPackage) {
          // --- ৩০ হাজার রিচার্জের ক্ষেত্রে: কোনো ডায়মন্ড যোগ হবে না, প্রিমিয়াম কার্ড অ্যাক্টিভ হবে ---
          DateTime premiumExpiry = DateTime.now().add(const Duration(days: 30));

          const String premiumFrameUrl =
              "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/newanimeframe/kingframe.webp";
          transaction.update(receiverRef, {
            'hasPremiumCard': true,
            'premiumUntil': Timestamp.fromDate(premiumExpiry),
            'hasFreeFrame': true,
            'frameUntilDate': Timestamp.fromDate(premiumExpiry),
            'activeFrameUrl': premiumFrameUrl,
          });

          notificationText =
              "🎉 Congratulations! Your Pagla Premium Card has been activated successfully via Agency (30K Recharge) for 1 Month!";
          chatLastMsg = "🎉 Pagla Premium Card Activated!";
        } else {
          // --- সাধারণ রিচার্জের ক্ষেত্রে আগের মতো ডায়মন্ড এবং এক্সপি যোগ হবে ---
          earnedXP = amount ~/ 250;
          transaction.update(receiverRef, {
            'diamonds': FieldValue.increment(amount),
            'vip_xp': FieldValue.increment(earnedXP),
          });

          notificationText =
              "🎉 You've received $amount Diamonds and $earnedXP XP bonus from Official Agency.";
          chatLastMsg = "🎉 Received $amount Diamonds";
        }

        // --- ২. ইউজারের ইনবক্সে অফিশিয়াল মেসেজ পাঠানো ---
        String chatId = "paglachat_official_$receiverFirestoreId";
        DocumentReference chatDocRef =
            FirebaseFirestore.instance.collection('chats').doc(chatId);
        DocumentReference msgRef = chatDocRef.collection('messages').doc();

        Map<String, dynamic> officialMsg = {
          'senderId': 'paglachat_official',
          'receiverId': receiverFirestoreId,
          'text': notificationText,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': 'system_msg'
        };

        transaction.set(msgRef, officialMsg);

        transaction.set(
            chatDocRef,
            {
              'lastMessage': chatLastMsg,
              'lastTimestamp': FieldValue.serverTimestamp(),
              'users': ['paglachat_official', receiverFirestoreId],
              'unReadCount': FieldValue.increment(1),
            },
            SetOptions(merge: true));

        // ৩. ডায়মন্ড/ট্রানজেকশন হিস্ট্রি সেভ করা
        transaction.set(
            FirebaseFirestore.instance.collection('diamond_history').doc(), {
          'senderId': agentDocId,
          'receiverId': receiverFirestoreId,
          'receiverName': foundUser!['name'] ?? "User",
          'amount': amount,
          'earnedXP': earnedXP,
          'type':
              isPremiumCardPackage ? 'agency_premium_card' : 'agency_transfer',
          'timestamp': FieldValue.serverTimestamp(),
        });

        // ৪. ইউজারের রিচার্জ হিস্টোরি
        DocumentReference rechargeRef =
            receiverRef.collection('recharge_history').doc();
        transaction.set(rechargeRef, {
          'amount': amount,
          'timestamp': FieldValue.serverTimestamp(),
          'method': isPremiumCardPackage
              ? 'Agency Premium Card (30K)'
              : 'Agency Transfer',
          'status': 'Success'
        });
      });

      // 🔴 [মার্ক করা অংশ]: ট্রান্সফার শেষ হলে ইংরেজিতে Success মেসেজ
      _showSnackBar(isPremiumCardPackage
          ? "Success! Premium Card Activated for User."
          : "Success! Diamonds sent & User Notified.");
      // 🔴 [মার্ক করা অংশ শেষ]

      if (mounted) {
        setState(() {
          foundUser = null;
          receiverFirestoreId = null;
          _idController.clear();
          _amountController.clear();
          isLoading = false;
          isTransferring = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          isTransferring = false;
        });
      }
      _showSnackBar(e.toString().replaceAll("Exception:", ""), isError: true);
    }
  }

  void _openHistorySheet() async {
    // নিশ্চিত করা হচ্ছে সঠিক এজেন্টের ডকুমেন্ট আইডি নেওয়া হচ্ছে
    var agentQuery = await FirebaseFirestore.instance
        .collection('users')
        .where('authUID', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
        .limit(1)
        .get();

    if (agentQuery.docs.isNotEmpty) {
      String agentDocId = agentQuery.docs.first.id;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => TransactionHistoryWidget(agentId: agentDocId),
      );
    } else {
      _showSnackBar("Agent ID not found for history", isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating, // একটু স্টাইলিশ দেখানোর জন্য
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 🌌 প্রিমিয়াম ব্যাকগ্রাউন্ড গ্রেডিয়েন্ট
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF1a001a), // ডিপ পার্পল/ম্যাজেন্টা শেড
              Color(0xFF2b0909), // ডার্ক রেড/মেরুন শেড
              Color(0xFF0F0F0F), // রিচ ব্ল্যাক
              Color(0xFF000000), // পিওর ব্ল্যাক
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Scaffold(
            backgroundColor: Colors
                .transparent, // ভেতরের স্ক্যাফোল্ড ট্রান্সপারেন্ট রাখা হলো
            appBar: AppBar(
              title: const Text(
                "Agency Diamond Wallet",
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              backgroundColor: const Color(0xFF1E1E2F).withOpacity(0.8),
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.white),
              actions: [
                Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.withOpacity(0.3)),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.history_rounded,
                        size: 24, color: Colors.amber),
                    onPressed: _openHistorySheet,
                    tooltip: "History",
                  ),
                ),
              ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // 💎 এজেন্সি ওয়ালেট কার্ড (প্রিমিয়াম স্টাইল)
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .where('authUID',
                            isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const SizedBox();
                      }
                      var myData = snapshot.data!.docs.first.data()
                          as Map<String, dynamic>;

                      return Container(
                        padding: const EdgeInsets.all(18),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.pinkAccent.withOpacity(0.15),
                              Colors.purple.withOpacity(0.1),
                              const Color(0xFF1E1E2F).withOpacity(0.6),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.pinkAccent.withOpacity(0.4),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.pinkAccent.withOpacity(0.1),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  "Agency Wallet:",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  "💎 ${myData['agency_wallet'] ?? 0}",
                                  style: const TextStyle(
                                    color: Colors.greenAccent,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            // রিচার্জ বাটন
                            SizedBox(
                              width: double.infinity,
                              height: 45,
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const AgencyRechargePage(),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.amber,
                                  foregroundColor: Colors.black,
                                  elevation: 5,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  "RECHARGE YOUR AGENCY WALLET",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  // 🔍 সার্চ ইনপুট (আপনার আগের মেথড ঠিক রেখে এটি রিফ্লেক্ট করবে)
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E2F).withOpacity(0.6),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.amber.withOpacity(0.2)),
                    ),
                    child: _buildSearchInput(),
                  ),

                  const SizedBox(height: 15),

                  // 🔴 [মার্ক করা অংশ]: সার্চ করার সময় SEARCHING লোডার
                  if (isLoading && isSearching)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: GlowRingLoader(
                          size: 82,
                          text: 'SEARCHING',
                        ),
                      ),
                    ),
                  // 🔴 [মার্ক করা অংশ শেষ]

                  if (foundUser != null && !isSearching) _buildUserCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
          color: const Color(0xFF1E1E2F),
          borderRadius: BorderRadius.circular(30)),
      child: TextField(
        controller: _idController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: "Search by ID, Email, or uID...",
          hintStyle: const TextStyle(color: Colors.white24),
          suffixIcon: IconButton(
            icon: const Icon(Icons.search, color: Colors.pinkAccent),
            onPressed: () => searchUser(_idController.text.trim()),
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildUserCard() {
    return Container(
      margin: const EdgeInsets.only(top: 25),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.pinkAccent.withOpacity(0.12),
            const Color(0xFF1E1E2F).withOpacity(0.8),
            const Color(0xFF2b0909).withOpacity(0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(12),
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(30),
        ),
        border: Border.all(
          color: Colors.pinkAccent.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // প্রোফাইল পিকচার উইথ গ্লোয়িং বর্ডার
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border:
                  Border.all(color: Colors.amber.withOpacity(0.5), width: 2),
            ),
            child: CircleAvatar(
              radius: 45,
              backgroundColor: const Color(0xFF1E1E2F),
              backgroundImage: (foundUser!['profilePic'] != null &&
                      foundUser!['profilePic'] != "")
                  ? NetworkImage(foundUser!['profilePic'])
                  : null,
              child: (foundUser!['profilePic'] == null ||
                      foundUser!['profilePic'] == "")
                  ? const Icon(Icons.person, size: 50, color: Colors.white70)
                  : null,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            foundUser!['name'] ?? "User",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 20),

          // 💎 প্রিমিয়াম এমাউন্ট ইনপুট বক্স (আপনার দেওয়া ছবির ভাব ও কালার মিক্সড)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0F0F).withOpacity(0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.blueAccent.withOpacity(0.4),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blueAccent.withOpacity(0.1),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: TextField(
              controller: _amountController,
              enabled: !isTransferring,
              style: const TextStyle(
                color: Colors.greenAccent,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: "Enter Amount",
                hintStyle: TextStyle(
                  color: Colors.white30,
                  fontSize: 18,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ),
          ),

          const SizedBox(height: 25),

          // 🔴 [মার্ক করা অংশ]: ডায়মন্ড সেন্ড হওয়ার সময় TRANSFERRING লোডার, নাহলে SEND DIAMONDS বাটন
          if (isTransferring)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Center(
                child: GlowRingLoader(
                  size: 100,
                  text: 'Transferring',
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: confirmTransfer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  foregroundColor: Colors.white,
                  elevation: 6,
                  shadowColor: Colors.pinkAccent.withOpacity(0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  "SEND DIAMONDS",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          // 🔴 [মার্ক করা অংশ শেষ]
        ],
      ),
    );
  }
}
class TransactionHistoryWidget extends StatelessWidget {
  final String agentId;
  const TransactionHistoryWidget({super.key, required this.agentId});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Color(0xFF151525),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text("Transaction History",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('diamond_history')
                  .where('senderId', isEqualTo: agentId)
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                // ১. যদি কোনো এরর আসে (যেমন: ইনডেক্স সমস্যা)
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Text("Error: ${snapshot.error}",
                          style: const TextStyle(
                              color: Colors.redAccent, fontSize: 12),
                          textAlign: TextAlign.center),
                    ),
                  );
                }
// ২. ডাটা লোড হওয়ার সময়
                if (snapshot.connectionState == ConnectionState.waiting) {
                  // 🔴 [মার্ক করা অংশ]: GlowRingLoader বসানো হয়েছে
                  return const Center(
                    child: GlowRingLoader(
                      size: 82,
                      text: 'LOADING',
                    ),
                  );
                  // 🔴 [মার্ক করা অংশ শেষ]
                }

                // ৩. যদি ডাটা খালি থাকে
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                      child: Text("No history found",
                          style: TextStyle(color: Colors.white54)));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var data = snapshot.data!.docs[index].data()
                        as Map<String, dynamic>;

                    // টাইমস্ট্যাম্প সেফলি হ্যান্ডেল করা
                    String date = "Unknown Date";
                    if (data['timestamp'] != null) {
                      date = DateFormat('dd MMM, hh:mm a')
                          .format((data['timestamp'] as Timestamp).toDate());
                    }

                    return ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.white10,
                        child: Icon(Icons.diamond, color: Colors.pinkAccent),
                      ),
                      title: Text(
                          "Receiver: ${data['receiverName'] ?? data['receiverId']}",
                          style: const TextStyle(
                              color: Colors.white, fontSize: 14)),
                      subtitle: Text(date,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12)),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text("${data['amount']} 💎",
                              style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          const Text("Success",
                              style: TextStyle(
                                  color: Colors.white24, fontSize: 10)),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
