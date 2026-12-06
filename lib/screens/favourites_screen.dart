import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ad_model.dart';
import '../services/ad_service.dart';
import 'ad_detail_screen.dart';

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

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

  Future<List<AdModel>> _loadFavouriteAds(
    List<String> ids,
    String myUid,
    AdService adService,
  ) async {
    final List<AdModel> ads = <AdModel>[];
    for (final String id in ids) {
      try {
        final DocumentSnapshot<Map<String, dynamic>> doc =
            await FirebaseFirestore.instance
                .collection('ads')
                .doc(id)
                .get();
        if (!doc.exists) {
          continue;
        }
        final AdModel ad = AdModel.fromDoc(doc);
        if (ad.userId == myUid) {
          try {
            await adService.removeFavourite(userId: myUid, adId: id);
          } catch (_) {}
          continue;
        }
        ads.add(ad);
      } catch (_) {
        // Skip one bad ad, show the rest.
      }
    }
    ads.sort((AdModel a, AdModel b) => b.createdAt.compareTo(a.createdAt));
    return ads;
  }

  void _openAdDetail(BuildContext context, AdModel ad) {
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
          title: const Text('Favourites'),
        ),
        body: const Center(
          child: Text('Please login first.'),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Favourites'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Consumer<AdService>(
          builder: (
            BuildContext context,
            AdService adService,
            Widget? child,
          ) {
            return StreamBuilder<List<String>>(
              stream: adService.getFavouriteIdsStream(me.uid),
              builder: (
                BuildContext context,
                AsyncSnapshot<List<String>> snapshot,
              ) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Something went wrong. Try again.'),
                  );
                }
                final List<String> ids = snapshot.data ?? <String>[];
                if (ids.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.favorite_border,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No favourites yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tap the heart on an ad to save it here.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                return FutureBuilder<List<AdModel>>(
                  future: _loadFavouriteAds(ids, me.uid, adService),
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<List<AdModel>> adSnapshot,
                  ) {
                    if (adSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }
                    final List<AdModel> ads =
                        adSnapshot.data ?? <AdModel>[];
                    if (ads.isEmpty) {
                      return const Center(
                        child: Text('No favourites yet.'),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${ads.length} saved ad${ads.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: GridView.builder(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.72,
                            ),
                            itemCount: ads.length,
                            itemBuilder: (
                              BuildContext context,
                              int index,
                            ) {
                              final AdModel ad = ads[index];
                              return InkWell(
                                onTap: () => _openAdDetail(context, ad),
                                borderRadius: BorderRadius.circular(8),
                                child: Card(
                                  color: const Color(0xFFF2F2F2),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Expanded(
                                          child: Container(
                                            width: double.infinity,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: ad.images.isNotEmpty
                                                ? ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      8,
                                                    ),
                                                    child: Image.network(
                                                      ad.images.first,
                                                      fit: BoxFit.cover,
                                                      width: double.infinity,
                                                      height: double.infinity,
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
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        if (ad.isSold)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFF6F00),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'SOLD',
                                              style: TextStyle(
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
                                        const SizedBox(height: 4),
                                        Text(
                                          ad.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${ad.city} - ${_timeAgo(ad.createdAt)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}