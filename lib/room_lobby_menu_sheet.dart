import 'package:flutter/material.dart';

class RoomLobbyMenuSheet extends StatelessWidget {
  final VoidCallback onMusicTap;
  final VoidCallback onGiftToolsTap;
  
  final VoidCallback
      onSoundEffectTap; // 👈 ১. নতুন সাউন্ড ইফেক্ট কলব্যাক যোগ করা হলো
  final VoidCallback?
      onLucky77Tap; // 👈 নতুন ৭৭ বাটনের কলব্যাক (অপশনাল, পুরাতন কলগুলোতে সমস্যা হবে না)
  final VoidCallback? onCrazyFruitTap;
  final VoidCallback? onTeenPattiTap;

  const RoomLobbyMenuSheet({
    Key? key,
    required this.onMusicTap,
    required this.onGiftToolsTap,
    required this.onSoundEffectTap, // 👈 ২. কনস্ট্রাক্টরে রিকোয়ার্ড করা হলো
    this.onLucky77Tap,
    this.onCrazyFruitTap,
    this.onTeenPattiTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: const BoxDecoration(
        color: Color(0xFF1A103C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        border: Border(top: BorderSide(color: Colors.amberAccent, width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "👑 Room Lobby Menu",
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white70),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(color: Colors.white24),
         const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // ১. Music (assets/images/ ফোল্ডারে আপনার ফাইলের আসল নাম দিন)
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  onMusicTap();
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/music_icon.webp',
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.music_note,
                        color: Color(0xFF75E1F4),
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Music",
                      style: TextStyle(color: Colors.white, fontSize: 11.5),
                    ),
                  ],
                ),
              ),

              // ২. Gift & PK (assets/images/ ফোল্ডারে আপনার ফাইলের আসল নাম দিন)
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  onGiftToolsTap();
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/gift_pk_icon.webp',
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.star,
                        color: Colors.purpleAccent,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Gift & PK",
                      style: TextStyle(color: Colors.white, fontSize: 11.5),
                    ),
                  ],
                ),
              ),

              // ৪. Sound Effect (assets/images/ ফোল্ডারে আপনার ফাইলের আসল নাম দিন)
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  onSoundEffectTap();
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/sound_effect_icon.webp',
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.volume_up_rounded,
                        color: Colors.cyanAccent,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Sound Effect",
                      style: TextStyle(color: Colors.white, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // 👇 নিচের সারিতে নতুন ৭৭ বাটন
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  if (onLucky77Tap != null) {
                    onLucky77Tap!();
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2B0D4E),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.amberAccent, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.amberAccent.withOpacity(0.35),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Image.asset(
                            'assets/images/Lucky_777.webp',
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "LUCKY",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 22),

              // ঠিক এর পাশেই নতুন CRAZY FRUIT বাটন
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  if (onCrazyFruitTap != null) {
                    onCrazyFruitTap!();
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B1A0B),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.amberAccent, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orangeAccent.withOpacity(0.35),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Image.asset(
                            'assets/images/crazyfrut.webp',
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Text("🍓", style: TextStyle(fontSize: 26)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "CRAZY FRUIT",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // CRAZY FRUIT-এর ঠিক নিচে নতুন TEEN PATTI বাটন (অরজিনাল লোগোসহ)
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  const SizedBox(width: 14),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      if (onTeenPattiTap != null) {
                        onTeenPattiTap!();
                      }
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF3E1C0C),
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.amberAccent, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amberAccent.withOpacity(0.35),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/Ten_Patti.webp',
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.style,
                                color: Colors.amberAccent,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "TEEN PATTI",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
