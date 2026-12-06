import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ad_model.dart';
import '../models/avatar.dart';
import '../models/user_model.dart';
import '../services/ad_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'favourites_screen.dart';
import 'my_ads_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: Text('Please login first.')),
      );
    }
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Profile')),
      body: FutureBuilder<UserModel?>(
        future: Provider.of<AuthService>(context, listen: false)
            .getCurrentUserModel(),
        builder: (BuildContext context, AsyncSnapshot<UserModel?> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final UserModel? user = snapshot.data;
          final String name = user?.name.isNotEmpty == true
              ? user!.name
              : (me.displayName ?? 'OLX Lite User');
          final String email = user?.email ?? me.email ?? '';
          final String phone = user?.phone ?? '';
          final String city = user?.city ?? '';
          final int totalAds = user?.totalAds ?? 0;
          final int soldCount = user?.soldCount ?? 0;
          final bool isBestSeller = user?.isBestSeller ?? false;
          final String memberSince =
              user == null ? '' : '${user.memberSince.year}';
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Avatars.widget(
                        photoUrl: user?.photoUrl,
                        name: name,
                        radius: 32,
                        fontSize: 28,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Flexible(
                                  child: Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.ink,
                                    ),
                                    overflow: TextOverflow.ellipsis,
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
                                      color: AppTheme.badgeYellow,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'BEST SELLER',
                                      style: TextStyle(
                                        color: AppTheme.ink,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            if (email.isNotEmpty)
                              Text(
                                email,
                                style: const TextStyle(
                                  color: AppTheme.textGrey,
                                ),
                              ),
                            if (phone.isNotEmpty)
                              Text(
                                phone,
                                style: const TextStyle(
                                  color: AppTheme.textGrey,
                                ),
                              ),
                            if (city.isNotEmpty)
                              Text(
                                city,
                                style: const TextStyle(
                                  color: AppTheme.textGrey,
                                ),
                              ),
                            if (memberSince.isNotEmpty)
                              Text(
                                'Member since $memberSince',
                                style: const TextStyle(
                                  color: AppTheme.textGrey,
                                ),
                              ),
                            Row(
                              children: <Widget>[
                                const Icon(
                                  Icons.star,
                                  color: AppTheme.badgeYellow,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  user == null || user.ratingCount == 0
                                      ? 'No ratings yet'
                                      : '${user.rating.toStringAsFixed(1)} '
                                          '(${user.ratingCount} '
                                          '${user.ratingCount == 1 ? 'rating' : 'ratings'})',
                                  style: const TextStyle(
                                    color: AppTheme.textGrey,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _StatCard(
                          label: 'Total Ads',
                          value: '$totalAds',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          label: 'Sold',
                          value: '$soldCount',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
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
                                AsyncSnapshot<List<String>> favSnapshot,
                              ) {
                                final int count =
                                    favSnapshot.data?.length ?? 0;
                                return _StatCard(
                                  label: 'Favourites',
                                  value: '$count',
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext context) =>
                                EditProfileScreen(user: user),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        side: const BorderSide(color: AppTheme.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Edit Profile'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Sold History',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Consumer<AdService>(
                    builder: (
                      BuildContext context,
                      AdService adService,
                      Widget? child,
                    ) {
                      return StreamBuilder<List<AdModel>>(
                        stream: adService.getSoldAdsStream(me.uid),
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
                          final List<AdModel> sold =
                              snapshot.data ?? <AdModel>[];
                          if (sold.isEmpty) {
                            return const Text(
                              'No sold items yet. Sold items will show here.',
                              style: TextStyle(color: AppTheme.textGrey),
                            );
                          }
                          sold.sort(
                            (AdModel a, AdModel b) =>
                                b.createdAt.compareTo(a.createdAt),
                          );
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(
                                AppTheme.cardRadius,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            child: Column(
                              children: sold.map((AdModel ad) {
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: AppTheme.background,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: ad.images.isNotEmpty
                                        ? Image.network(
                                            ad.images.first,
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
                                                    color: AppTheme.hintGrey,
                                                    fontSize: 10,
                                                  ),
                                                ),
                                              );
                                            },
                                          )
                                        : const Center(
                                            child: Text(
                                              'NO PHOTO',
                                              style: TextStyle(
                                                color: AppTheme.hintGrey,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ),
                                  ),
                                  title: Text(
                                    ad.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTheme.ink,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Rs ${ad.price.toStringAsFixed(0)}'
                                    '${ad.soldVia.isNotEmpty ? ' • Sold via ${ad.soldVia}' : ''}',
                                    style: const TextStyle(
                                      color: AppTheme.textGrey,
                                    ),
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.ink,
                                      borderRadius: BorderRadius.circular(4),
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
                                );
                              }).toList(),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        AppTheme.cardRadius,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        ListTile(
                          leading: const Icon(Icons.store),
                          title: const Text('My Ads'),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext context) =>
                                    const MyAdsScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.favorite),
                          title: const Text('Favourites'),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext context) =>
                                    const FavouritesScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppTheme.textGrey)),
        ],
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  final UserModel? user;

  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _cityController;
  String? _avatarId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user?.name ?? '');
    _phoneController = TextEditingController(text: widget.user?.phone ?? '');
    _cityController = TextEditingController(text: widget.user?.city ?? '');
    _avatarId = Avatars.fromId(widget.user?.photoUrl)?.id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final User? me = FirebaseAuth.instance.currentUser;
    final String name = _nameController.text.trim();
    if (me == null || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty.')),
      );
      return;
    }
    setState(() {
      _saving = true;
    });
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .set(
        <String, dynamic>{
          'name': name,
          'phone': _phoneController.text.trim(),
          'city': _cityController.text.trim(),
          'photoUrl': _avatarId ?? widget.user?.photoUrl ?? '',
        },
        SetOptions(merge: true),
      );
      await me.updateDisplayName(name);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated.')),
        );
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Widget _avatarSection(String title, List<AvatarOption> options) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 6,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: options.length,
          itemBuilder: (BuildContext context, int index) {
            final AvatarOption option = options[index];
            final bool selected = _avatarId == option.id;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _avatarId = option.id;
                });
              },
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(option.color),
                  border: selected
                      ? Border.all(
                          color: AppTheme.primary,
                          width: 3,
                        )
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  option.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Avatars.widget(
                photoUrl: _avatarId,
                name: _nameController.text,
                radius: 40,
                fontSize: 36,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Choose an avatar (no photo from gallery)',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 12),
            _avatarSection('Male', Avatars.male),
            const SizedBox(height: 12),
            _avatarSection('Female', Avatars.female),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(hintText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'Phone'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cityController,
              decoration: const InputDecoration(hintText: 'City'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving...' : 'Save'),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your phone is only shown on your own profile. It is never shown on your ads.',
              style: TextStyle(color: AppTheme.textGrey, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}