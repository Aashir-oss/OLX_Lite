import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:provider/provider.dart';

import '../models/ad_model.dart';
import '../models/avatar.dart';
import '../models/user_model.dart';
import '../services/ad_service.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/rating_service.dart';
import 'chat_detail_screen.dart';
import 'fullscreen_gallery_screen.dart';

class AdDetailScreen extends StatefulWidget {
  final AdModel ad;

  const AdDetailScreen({super.key, required this.ad});

  @override
  State<AdDetailScreen> createState() => _AdDetailScreenState();
}

class _AdDetailScreenState extends State<AdDetailScreen> {
  static const Color teal = Color(0xFF00A49F);
  static const Color orange = Color(0xFFFF6F00);

  final PageController _photoController = PageController();
  int _photoIndex = 0;
  VideoPlayerController? _videoController;
  bool _videoReady = false;
  bool _startingChat = false;
  late Future<UserModel?> _sellerFuture;
  int _selectedStars = 0;
  bool _submittingRating = false;
  bool _alreadyRated = false;
  bool _checkedRated = false;

  @override
  void initState() {
    super.initState();
    _sellerFuture = _loadSeller();
    _checkAlreadyRated();
    if (widget.ad.videoUrl.isNotEmpty) {
      final VideoPlayerController controller =
          VideoPlayerController.networkUrl(
        Uri.parse(widget.ad.videoUrl),
      );
      _videoController = controller;
      controller.initialize().then((_) {
        if (mounted) {
          setState(() {
            _videoReady = true;
          });
        }
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _photoController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  String _detailLabel(String key) {
    const Map<String, String> labels = <String, String>{
      'vehicleType': 'Vehicle Type',
      'brand': 'Brand',
      'model': 'Model',
      'year': 'Model Year',
      'kmDriven': 'KM Driven',
      'fuelAverage': 'Fuel Average',
      'fuelType': 'Fuel Type',
      'transmission': 'Transmission',
      'engineCc': 'Engine (cc)',
      'ram': 'RAM',
      'storage': 'Storage',
      'pta': 'PTA Status',
      'battery': 'Battery (mAh)',
      'propertyType': 'Property Type',
      'area': 'Area',
      'bedrooms': 'Bedrooms',
      'bathrooms': 'Bathrooms',
      'type': 'Type',
      'warranty': 'Warranty',
      'gender': 'Gender',
      'size': 'Size',
      'material': 'Material',
      'jobType': 'Job Type',
      'salary': 'Salary',
      'experience': 'Experience',
      'breed': 'Breed',
      'age': 'Age',
      'serviceType': 'Service Type',
      'registrationCity': 'Registration city',
      'color': 'Color',
      'assembly': 'Assembly',
      'bodyType': 'Body Type',
      'carDocuments': 'Car documents',
    };
    return labels[key] ?? key;
  }

  List<MapEntry<String, String>> _detailRows(AdModel ad) {
    const List<String> order = <String>[
      'brand',
      'model',
      'year',
      'kmDriven',
      'fuelAverage',
      'fuelType',
      'transmission',
      'engineCc',
      'vehicleType',
      'registrationCity',
      'color',
      'assembly',
      'bodyType',
      'carDocuments',
      'ram',
      'storage',
      'pta',
      'battery',
      'propertyType',
      'area',
      'bedrooms',
      'bathrooms',
      'type',
      'warranty',
      'gender',
      'size',
      'material',
      'jobType',
      'salary',
      'experience',
      'breed',
      'age',
      'serviceType',
    ];
    final List<MapEntry<String, String>> rows = <MapEntry<String, String>>[];
    for (final String key in order) {
      final String? value = ad.details[key];
      if (value != null && value.isNotEmpty) {
        rows.add(MapEntry<String, String>(_detailLabel(key), value));
      }
    }
    for (final MapEntry<String, String> entry in ad.details.entries) {
      if (!order.contains(entry.key) && entry.value.isNotEmpty) {
        rows.add(
          MapEntry<String, String>(_detailLabel(entry.key), entry.value),
        );
      }
    }
    rows.add(MapEntry<String, String>('Condition', ad.condition));
    rows.add(MapEntry<String, String>('City', ad.city));
    return rows;
  }

  String _timeAgo(DateTime date) {
    final Duration diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} h ago';
    }
    return '${diff.inDays} d ago';
  }

  Future<UserModel?> _loadSeller() async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(widget.ad.userId)
              .get();
      if (!doc.exists) {
        return null;
      }
      return UserModel.fromDoc(doc);
    } catch (_) {
      return null;
    }
  }

  Future<void> _checkAlreadyRated() async {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null || !widget.ad.isSold || me.uid == widget.ad.userId) {
      return;
    }
    try {
      final bool rated =
          await RatingService().hasRated(adId: widget.ad.id, buyerId: me.uid);
      if (mounted) {
        setState(() {
          _alreadyRated = rated;
          _checkedRated = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _checkedRated = true;
        });
      }
    }
  }

  Future<void> _submitRating() async {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null || _selectedStars == 0 || _submittingRating) {
      return;
    }
    setState(() {
      _submittingRating = true;
    });
    try {
      await Provider.of<RatingService>(context, listen: false).submitRating(
        sellerId: widget.ad.userId,
        buyerId: me.uid,
        buyerName: me.displayName ?? 'OLX Lite User',
        adId: widget.ad.id,
        adTitle: widget.ad.title,
        rating: _selectedStars,
      );
      if (mounted) {
        setState(() {
          _alreadyRated = true;
          _submittingRating = false;
          _sellerFuture = _loadSeller();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thanks, your rating is saved.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submittingRating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  Widget _rateSellerSection() {
    final User? me = FirebaseAuth.instance.currentUser;
    if (!widget.ad.isSold || me == null || me.uid == widget.ad.userId) {
      return const SizedBox.shrink();
    }
    if (!_checkedRated) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_alreadyRated) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F2F2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'You already rated this seller for this ad.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Rate this seller',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'This ad is sold. Tap the stars to rate the seller.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: List<Widget>.generate(5, (int index) {
              final int star = index + 1;
              return IconButton(
                onPressed: () {
                  setState(() {
                    _selectedStars = star;
                  });
                },
                icon: Icon(
                  star <= _selectedStars ? Icons.star : Icons.star_border,
                  color: const Color(0xFFFF6F00),
                  size: 32,
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  _selectedStars == 0 || _submittingRating ? null : _submitRating,
              child: Text(_submittingRating ? 'Saving...' : 'Submit rating'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startChat() async {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please login first.')),
        );
      }
      return;
    }
    if (me.uid == widget.ad.userId) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This is your own ad.')),
        );
      }
      return;
    }
    setState(() {
      _startingChat = true;
    });
    try {
      final UserModel? buyerModel =
          await Provider.of<AuthService>(context, listen: false)
              .getCurrentUserModel();
      final String buyerName = (buyerModel?.name ?? '').trim().isNotEmpty
          ? buyerModel!.name
          : (me.displayName ?? 'OLX Lite User');
      final String sellerName = widget.ad.userName.trim().isNotEmpty
          ? widget.ad.userName
          : await Provider.of<ChatService>(context, listen: false)
              .getUserName(widget.ad.userId);
      final String chatId =
          await Provider.of<ChatService>(context, listen: false)
              .createChat(
        adId: widget.ad.id,
        adTitle: widget.ad.title,
        buyerId: me.uid,
        buyerName: buyerName,
        sellerId: widget.ad.userId,
        sellerName: sellerName.isNotEmpty ? sellerName : 'OLX Lite User',
      );
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext context) => ChatDetailScreen(
              chatId: chatId,
              adId: widget.ad.id,
              adTitle: widget.ad.title,
              otherName:
                  sellerName.isNotEmpty ? sellerName : 'OLX Lite User',
              otherId: widget.ad.userId,
              sellerId: widget.ad.userId,
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not start the chat. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _startingChat = false;
        });
      }
    }
  }

  void _openFullscreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => FullscreenGalleryScreen(
          images: widget.ad.images,
          videoUrl: widget.ad.videoUrl,
          initialIndex: _photoIndex,
        ),
      ),
    );
  }

  void _jumpToSlide(int index) {
    _photoController.jumpToPage(index);
    setState(() {
      _photoIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AdModel ad = widget.ad;
    final bool isMyAd =
        FirebaseAuth.instance.currentUser?.uid == ad.userId;
    final int photoCount = ad.images.length;
    final bool hasVideo = ad.videoUrl.isNotEmpty;
    final int slideCount = photoCount + (hasVideo ? 1 : 0);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          ad.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          Consumer<AdService>(
            builder: (
              BuildContext context,
              AdService adService,
              Widget? child,
            ) {
              final User? me = FirebaseAuth.instance.currentUser;
              if (me == null) {
                return const SizedBox.shrink();
              }
              if (me.uid == ad.userId) {
                return const SizedBox.shrink();
              }
              return StreamBuilder<List<String>>(
                stream: adService.getFavouriteIdsStream(me.uid),
                builder: (
                  BuildContext context,
                  AsyncSnapshot<List<String>> snapshot,
                ) {
                  final bool isFavourite =
                      snapshot.data?.contains(ad.id) ?? false;
                  return IconButton(
                    icon: Icon(
                      isFavourite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: isFavourite ? Colors.red : Colors.white,
                    ),
                    tooltip: isFavourite
                        ? 'Remove from favourites'
                        : 'Add to favourites',
                    onPressed: () async {
                      await adService.toggleFavourite(
                        userId: me.uid,
                        adId: ad.id,
                        isFavourite: isFavourite,
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: 300,
              width: double.infinity,
              child: slideCount == 0
                  ? Container(
                      color: const Color(0xFFF2F2F2),
                      alignment: Alignment.center,
                      child: const Text(
                        'NO PHOTO',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                          fontSize: 18,
                        ),
                      ),
                    )
                  : Stack(
                      children: <Widget>[
                        PageView.builder(
                          controller: _photoController,
                          itemCount: slideCount,
                          onPageChanged: (int index) {
                            setState(() {
                              _photoIndex = index;
                            });
                          },
                          itemBuilder: (
                            BuildContext context,
                            int index,
                          ) {
                            if (hasVideo && index == 0) {
                              return Container(
                                color: Colors.black,
                                child: _videoReady
                                    ? Stack(
                                        alignment: Alignment.center,
                                        children: <Widget>[
                                          SizedBox.expand(
                                            child: FittedBox(
                                              fit: BoxFit.cover,
                                              clipBehavior: Clip.hardEdge,
                                              child: SizedBox(
                                                width: _videoController!
                                                    .value.size.width,
                                                height: _videoController!
                                                    .value.size.height,
                                                child: VideoPlayer(
                                                  _videoController!,
                                                ),
                                              ),
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                if (_videoController!
                                                    .value.isPlaying) {
                                                  _videoController!.pause();
                                                } else {
                                                  _videoController!.play();
                                                }
                                              });
                                            },
                                            child: Container(
                                              color: Colors.transparent,
                                              child: Icon(
                                                _videoController!
                                                        .value.isPlaying
                                                    ? Icons.pause_circle_filled
                                                    : Icons.play_circle_filled,
                                                size: 56,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                      ),
                              );
                            }
                            final int photoIndex =
                                hasVideo ? index - 1 : index;
                            return GestureDetector(
                              onTap: _openFullscreen,
                              child: Image.network(
                                ad.images[photoIndex],
                                fit: BoxFit.cover,
                                width: double.infinity,
                                errorBuilder: (
                                  BuildContext context,
                                  Object error,
                                  StackTrace? stackTrace,
                                ) {
                                  return Container(
                                    color: const Color(0xFFF2F2F2),
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'PHOTO',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                        if (slideCount > 1)
                          Positioned(
                            bottom: 12,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List<Widget>.generate(
                                slideCount,
                                (int index) {
                                  return Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: index == _photoIndex
                                          ? Colors.white
                                          : Colors.white.withValues(
                                              alpha: 0.5,
                                            ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        if (slideCount > 1)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(
                                  alpha: 0.6,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                hasVideo
                                    ? (_photoIndex == 0
                                        ? 'Video 1 of $slideCount'
                                        : 'Photo $_photoIndex of $photoCount')
                                    : 'Photo ${_photoIndex + 1} of $photoCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: GestureDetector(
                            onTap: _openFullscreen,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(
                                  alpha: 0.6,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(
                                Icons.fullscreen,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            if (slideCount > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SizedBox(
                  height: 56,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: slideCount,
                    separatorBuilder: (
                      BuildContext context,
                      int index,
                    ) {
                      return const SizedBox(width: 8);
                    },
                    itemBuilder: (BuildContext context, int index) {
                      final bool selected = index == _photoIndex;
                      final bool isVideo = hasVideo && index == 0;
                      final int photoIndex =
                          hasVideo ? index - 1 : index;
                      return GestureDetector(
                        onTap: () => _jumpToSlide(index),
                        child: Container(
                          width: 72,
                          height: 56,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: selected
                                  ? teal
                                  : const Color(0xFFDDDDDD),
                              width: selected ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            color: Colors.black,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: isVideo
                              ? const Center(
                                  child: Icon(
                                    Icons.play_circle_filled,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                )
                              : Image.network(
                                  ad.images[photoIndex],
                                  fit: BoxFit.cover,
                                  errorBuilder: (
                                    BuildContext context,
                                    Object error,
                                    StackTrace? stackTrace,
                                  ) {
                                    return const Center(
                                      child: Text(
                                        'PHOTO',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 10,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (ad.isSold)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: orange,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'SOLD',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (ad.isSold) const SizedBox(height: 8),
                  Text(
                    'Rs ${ad.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ad.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${ad.city} • Posted ${_timeAgo(ad.createdAt)}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      Chip(label: Text(ad.category)),
                      Chip(label: Text(ad.condition)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ad Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Table(
                    border: TableBorder.all(
                      color: const Color(0xFFDDDDDD),
                      width: 1,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    columnWidths: const <int, TableColumnWidth>{
                      0: FlexColumnWidth(2),
                      1: FlexColumnWidth(3),
                    },
                    children: _detailRows(ad).map((row) {
                      return TableRow(
                        children: <Widget>[
                          Container(
                            color: const Color(0xFFF2F2F2),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Text(
                              row.key,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Text(
                              row.value,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<UserModel?>(
                    future: _sellerFuture,
                    builder: (
                      BuildContext context,
                      AsyncSnapshot<UserModel?> snapshot,
                    ) {
                      final UserModel? seller = snapshot.data;
                      final String name = seller?.name.isNotEmpty == true
                          ? seller!.name
                          : ad.userName;
                      final String memberSince =
                          seller == null ? '' : '${seller.memberSince.year}';
                      final int adsCount = seller?.totalAds ?? 0;
                      final bool isBestSeller =
                          seller?.isBestSeller ?? ad.sellerIsBestSeller;
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F2F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: <Widget>[
                            Avatars.widget(
                              photoUrl: seller?.photoUrl,
                              name: name,
                              radius: 20,
                              fontSize: 18,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Flexible(
                                        child: Text(
                                          '$name - Seller',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                          overflow:
                                              TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (isBestSeller) ...<Widget>[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: orange,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: const Text(
                                            'BEST SELLER',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    memberSince.isEmpty
                                        ? '$adsCount ads'
                                        : 'Member since $memberSince • $adsCount ads',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: <Widget>[
                                      const Icon(
                                        Icons.star,
                                        color: Color(0xFFFF6F00),
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        seller == null || seller.ratingCount == 0
                                            ? 'No ratings yet'
                                            : '${seller.rating.toStringAsFixed(1)} '
                                                '(${seller.ratingCount} '
                                                '${seller.ratingCount == 1 ? 'rating' : 'ratings'})',
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _rateSellerSection(),
                  const SizedBox(height: 16),
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ad.description.isEmpty
                        ? 'No description given for this ad.'
                        : ad.description,
                    style: const TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 24),
                  if (!isMyAd) ...<Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: ad.isSold || _startingChat
                            ? null
                            : _startChat,
                        child: Text(
                          ad.isSold
                              ? 'This ad is sold'
                              : _startingChat
                                  ? 'Starting chat...'
                                  : 'Chat',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Phone number is hidden. Chat with the seller inside the app.',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}