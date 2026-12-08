import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class OfferBannerItem {
  final String category;
  final String title;
  final String description;
  final String imageUrl;
  final double aspectRatio;

  const OfferBannerItem({
    required this.category,
    required this.title,
    required this.description,
    required this.imageUrl,
    this.aspectRatio = 4 / 5,
  });
}

class PaglaChatOfferPage extends StatefulWidget {
  final Color accentColor;

  const PaglaChatOfferPage({
    Key? key,
    this.accentColor = Colors.cyanAccent,
  }) : super(key: key);

  @override
  State<PaglaChatOfferPage> createState() => _PaglaChatOfferPageState();
}

class _PaglaChatOfferPageState extends State<PaglaChatOfferPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  // এখানে আপনার রিচার্জ অফার, ভিআইপি অফার ও ইভেন্ট অফারের অরজিনাল ইমেজ লিংক বসাবেন
  final List<OfferBannerItem> _offers = const [
    OfferBannerItem(
      category: "VIP Offer",
      title: "VIP Privilege & Frame Offer",
      description:
          "Unlock exclusive VIP status, profile frame highlights, and premium room privileges available for a limited period.",
      imageUrl:
          "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/offerlist/VIP_Offer.webp",
      aspectRatio: 3 / 4,
    ),
    OfferBannerItem(
      category: "Recharge Offer",
      title: "Special Diamond Recharge Offer",
      description:
          "Top up diamonds during the active offer window to enjoy extra bonus perks and special pack benefits inside PaglaChat.",
      imageUrl:
          "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/offerlist/Recharge_Offer.webp",
      aspectRatio: 3 / 4,
    ),
    OfferBannerItem(
      category: "Event Offer",
      title: "Grand Event Special Offer",
      description:
          "Join ongoing room and community events to check special event rewards, milestones, and seasonal highlights.",
      imageUrl:
          "https://raw.githubusercontent.com/robelmiah2692-bit/vip-badges/main/offerlist/PaglaChat_Monthly_Bonus.webp",
      aspectRatio: 3 / 4,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (index < 0 || index >= _offers.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _openFullOfferReader(OfferBannerItem offer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: widget.accentColor.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: widget.accentColor.withOpacity(0.5)),
                    ),
                    child: Text(
                      offer.category,
                      style: TextStyle(
                        color: widget.accentColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    offer.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _buildNaturalOfferImage(
                      offer: offer,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    offer.description,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.55,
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

  Widget _buildNaturalOfferImage({
    required OfferBannerItem offer,
    BoxFit fit = BoxFit.contain,
  }) {
    final cleanUrl = offer.imageUrl.trim();
    if (cleanUrl.isNotEmpty) {
      return Container(
        width: double.infinity,
        color: Colors.black.withOpacity(0.25),
        alignment: Alignment.center,
        child: CachedNetworkImage(
          imageUrl: cleanUrl,
          fit: fit,
          width: double.infinity,
          placeholder: (context, url) => AspectRatio(
            aspectRatio: offer.aspectRatio,
            child: Container(
              color: Colors.black26,
              alignment: Alignment.center,
              child: CircularProgressIndicator(color: widget.accentColor),
            ),
          ),
          errorWidget: (context, url, error) => _buildFallbackBanner(
            category: offer.category,
            title: offer.title,
            aspectRatio: offer.aspectRatio,
          ),
        ),
      );
    }

    return _buildFallbackBanner(
      category: offer.category,
      title: offer.title,
      aspectRatio: offer.aspectRatio,
    );
  }

  Widget _buildFallbackBanner({
    required String category,
    required String title,
    required double aspectRatio,
  }) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.black.withOpacity(0.55),
              widget.accentColor.withOpacity(0.18),
              Colors.black.withOpacity(0.75),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_offer_rounded,
                color: widget.accentColor, size: 42),
            const SizedBox(height: 10),
            Text(
              category,
              style: TextStyle(
                color: widget.accentColor,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Add your offer image URL in PaglaChatOfferPage",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.campaign_rounded,
                      color: widget.accentColor, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    "PaglaChat Offers",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "${_currentIndex + 1} / ${_offers.length}",
                  style: TextStyle(
                    color: widget.accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _offers.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final offer = _offers[index];
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: widget.accentColor.withOpacity(0.35),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Stack(
                          children: [
                            _buildNaturalOfferImage(
                              offer: offer,
                              fit: BoxFit.contain,
                            ),
                            Positioned(
                              top: 12,
                              left: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.65),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: widget.accentColor.withOpacity(0.6),
                                  ),
                                ),
                                child: Text(
                                  offer.category,
                                  style: TextStyle(
                                    color: widget.accentColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  offer.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _openFullOfferReader(offer),
                                icon: Icon(
                                  Icons.open_in_full_rounded,
                                  size: 16,
                                  color: widget.accentColor,
                                ),
                                label: Text(
                                  "Read Full",
                                  style: TextStyle(
                                    color: widget.accentColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            offer.description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: _currentIndex > 0
                    ? () => _goToPage(_currentIndex - 1)
                    : null,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 14),
                label: const Text("Prev"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withOpacity(0.25)),
                ),
              ),
              Row(
                children: List.generate(_offers.length, (index) {
                  final isActive = index == _currentIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: isActive ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: isActive ? widget.accentColor : Colors.white30,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }),
              ),
              ElevatedButton.icon(
                onPressed: _currentIndex < _offers.length - 1
                    ? () => _goToPage(_currentIndex + 1)
                    : null,
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                label: const Text("Next"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.accentColor,
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}