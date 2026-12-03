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
  final VoidCallback? onDonggiBabaTap;

  const RoomLobbyMenuSheet({
    Key? key,
    required this.onMusicTap,
    required this.onGiftToolsTap,
    required this.onSoundEffectTap, // 👈 ২. কনস্ট্রাক্টরে রিকোয়ার্ড করা হলো
    this.onLucky77Tap,
    this.onCrazyFruitTap,
    this.onTeenPattiTap,
    this.onDonggiBabaTap,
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

          // ✅ প্রথম সারি: ৩টি বাটন সমান দূরত্বে
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // ১. Music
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

              // ২. Gift & PK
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

              // ৩. Sound Effect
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

          const SizedBox(height: 20),

          // 🔴 [মার্ক করা অংশ]: দ্বিতীয় সারি — ৪টি গেম বর্ডার/শ্যাডো ছাড়া ক্লিন লুকে
          Row(
            children: [
              // ১. LUCKY
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    if (onLucky77Tap != null) {
                      onLucky77Tap!();
                    }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Image.asset(
                          'assets/images/Lucky_777.webp',
                          width: 52,
                          height: 52,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "LUCKY",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ২. CRAZY FRUIT
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    if (onCrazyFruitTap != null) {
                      onCrazyFruitTap!();
                    }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Image.asset(
                          'assets/images/crazyfrut.webp',
                          width: 52,
                          height: 52,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text("🍓", style: TextStyle(fontSize: 24)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "CRAZY FRUIT",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ৩. TEEN PATTI
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    if (onTeenPattiTap != null) {
                      onTeenPattiTap!();
                    }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Image.asset(
                          'assets/images/Ten_Patti.webp',
                          width: 52,
                          height: 52,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.style,
                            color: Colors.amberAccent,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "TEEN PATTI",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

             // ৪. DONGGI BABA
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    if (onDonggiBabaTap != null) {
                      onDonggiBabaTap!();
                    }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 🔴 [মার্ক করা অংশ]: ইমোজি বাদ দিয়ে Image.asset বসানো হয়েছে
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Image.asset(
                          'assets/images/donggi_baba.webp',
                          width: 52,
                          height: 52,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text(
                              "🦁",
                              style: TextStyle(fontSize: 28),
                            ),
                          ),
                        ),
                      ),
                      // 🔴 [মার্ক করা অংশ শেষ]
                      const SizedBox(height: 8),
                      const Text(
                        "DONGGI BABA",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // 🔴 [মার্ক করা অংশ শেষ]

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}