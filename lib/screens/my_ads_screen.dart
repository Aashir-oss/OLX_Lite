import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ad_model.dart';
import '../services/ad_service.dart';
import 'ad_detail_screen.dart';

class _RemoveReason {
  final String label;
  final String soldVia;
  final bool wasSold;

  const _RemoveReason({
    required this.label,
    required this.soldVia,
    required this.wasSold,
  });
}
class MyAdsScreen extends StatefulWidget {
  const MyAdsScreen({super.key});

  @override
  State<MyAdsScreen> createState() => _MyAdsScreenState();
}

class _MyAdsScreenState extends State<MyAdsScreen> {
  bool _showSold = false;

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

  static const List<_RemoveReason> _removeReasons = <_RemoveReason>[
    _RemoveReason(
      label: 'Sold on OLX Lite',
      soldVia: 'OLX Lite',
      wasSold: true,
    ),
    _RemoveReason(
      label: 'Sold on Facebook',
      soldVia: 'Facebook',
      wasSold: true,
    ),
    _RemoveReason(
      label: 'Sold to a friend',
      soldVia: 'Friend',
      wasSold: true,
    ),
    _RemoveReason(
      label: 'Sold elsewhere',
      soldVia: 'Elsewhere',
      wasSold: true,
    ),
    _RemoveReason(
      label: 'Change of mind',
      soldVia: '',
      wasSold: false,
    ),
    _RemoveReason(
      label: 'Item no longer available',
      soldVia: '',
      wasSold: false,
    ),
    _RemoveReason(
      label: 'Wrong price',
      soldVia: '',
      wasSold: false,
    ),
    _RemoveReason(
      label: 'Duplicate ad',
      soldVia: '',
      wasSold: false,
    ),
  ];

  Future<void> _removeAd(AdModel ad) async {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      return;
    }

    final _RemoveReason? reason = await showDialog<_RemoveReason>(
      context: context,
      builder: (BuildContext context) {
        _RemoveReason? selected;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              title: const Text('Remove this ad?'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('Why are you removing it?'),
                    const SizedBox(height: 8),
                    for (final _RemoveReason option in _removeReasons)
                      CheckboxListTile(
                        value: selected == option,
                        onChanged: (bool? checked) {
                          setDialogState(() {
                            selected = checked == true ? option : null;
                          });
                        },
                        title: Text(option.label),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: selected == null
                      ? null
                      : () {
                          Navigator.of(context).pop(selected);
                        },
                  child: const Text('Remove'),
                ),
              ],
            );
          },
        );
      },
    );
    if (reason == null || !mounted) {
      return;
    }
    final AdService adService =
        Provider.of<AdService>(context, listen: false);
    await adService.removeListing(
      adId: ad.id,
      userId: me.uid,
      wasSold: reason.wasSold,
      soldVia: reason.soldVia,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            reason.wasSold
                ? 'Marked as sold via ${reason.soldVia}.'
                : 'Ad removed.',
          ),
        ),
      );
    }
  }

  void _openAdDetail(AdModel ad) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => AdDetailScreen(ad: ad),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('My Ads'),
        ),
        body: const Center(
          child: Text('Please login first.'),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('My Ads'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ChoiceChip(
                  label: const Text('Active'),
                  selected: !_showSold,
                  selectedColor: const Color(0xFFE8F5F5),
                  onSelected: (bool chosen) {
                    if (chosen) {
                      setState(() {
                        _showSold = false;
                      });
                    }
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Sold'),
                  selected: _showSold,
                  selectedColor: const Color(0xFFE8F5F5),
                  onSelected: (bool chosen) {
                    if (chosen) {
                      setState(() {
                        _showSold = true;
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Consumer<AdService>(
                builder: (
                  BuildContext context,
                  AdService adService,
                  Widget? child,
                ) {
                  return StreamBuilder<List<AdModel>>(
                    stream: adService.getMyAdsStream(me.uid),
                    builder: (
                      BuildContext context,
                      AsyncSnapshot<List<AdModel>> snapshot,
                    ) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text('Something went wrong. Try again.'),
                        );
                      }
                      final List<AdModel> allAds =
                          List<AdModel>.from(snapshot.data ?? <AdModel>[]);
                      // Sort newest first here, in the app.
                      // AdService does not orderBy, so no
                      // Firestore composite index is needed.
                      allAds.sort(
                        (AdModel a, AdModel b) =>
                            b.createdAt.compareTo(a.createdAt),
                      );
                      final List<AdModel> ads = _showSold
                          ? allAds.where((AdModel ad) => ad.isSold).toList()
                          : allAds
                              .where((AdModel ad) => !ad.isSold)
                              .toList();
                      if (ads.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(
                                Icons.store,
                                size: 64,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _showSold
                                    ? 'No sold items yet'
                                    : 'No active ads yet',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _showSold
                                    ? 'Sold items will show here with a SOLD mark.'
                                    : 'Post an ad from the Sell tab.',
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        );
                      }
                      return ListView.separated(
                        itemCount: ads.length,
                        separatorBuilder: (
                          BuildContext context,
                          int index,
                        ) {
                          return const SizedBox(height: 12);
                        },
                        itemBuilder: (BuildContext context, int index) {
                          final AdModel ad = ads[index];
                          return InkWell(
                            onTap: () => _openAdDetail(ad),
                            borderRadius: BorderRadius.circular(8),
                            child: Card(
                              color: const Color(0xFFF2F2F2),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Container(
                                      width: 80,
                                      height: 80,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: ad.images.isNotEmpty
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.network(
                                                ad.images.first,
                                                fit: BoxFit.cover,
                                                width: 80,
                                                height: 80,
                                                errorBuilder: (
                                                  BuildContext context,
                                                  Object error,
                                                  StackTrace? stackTrace,
                                                ) {
                                                  return const Text(
                                                    'PHOTO',
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.grey,
                                                    ),
                                                  );
                                                },
                                              ),
                                            )
                                          : const Text(
                                              'NO PHOTO',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.grey,
                                                fontSize: 11,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          if (ad.isSold)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFF6F00),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                ad.soldVia.isNotEmpty
                                                    ? 'SOLD via ${ad.soldVia}'
                                                    : 'SOLD',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          if (ad.isSold)
                                            const SizedBox(height: 4),
                                          Text(
                                            'Rs ${ad.price.toStringAsFixed(0)}',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            ad.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                const TextStyle(fontSize: 14),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${ad.city} - ${_timeAgo(ad.createdAt)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          if (!ad.isSold) ...<Widget>[
                                            const SizedBox(height: 8),
                                            OutlinedButton(
                                              onPressed: () =>
                                                  _removeAd(ad),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.red,
                                                side: const BorderSide(
                                                  color: Colors.red,
                                                ),
                                                minimumSize:
                                                    const Size(0, 36),
                                              ),
                                              child: const Text('Remove'),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}