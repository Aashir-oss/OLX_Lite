import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../models/ad_model.dart';
import '../services/ad_service.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import 'filters_screen.dart';

class _DetailField {
  final String key;
  final String label;
  final String hint;
  final bool isNumber;
  final List<String>? options;

  const _DetailField({
    required this.key,
    required this.label,
    required this.hint,
    this.isNumber = false,
    this.options,
  });
}

class PostAdScreen extends StatefulWidget {
  const PostAdScreen({super.key});

  @override
  State<PostAdScreen> createState() => _PostAdScreenState();
}

class _PostAdScreenState extends State<PostAdScreen> {
  static const Map<String, List<_DetailField>> _categoryFields =
      <String, List<_DetailField>>{
    'Vehicles': <_DetailField>[
      _DetailField(
        key: 'vehicleType',
        label: 'Vehicle Type',
        hint: 'Choose vehicle type',
        options: <String>['Car', 'Motorcycle', 'Rickshaw', 'Truck', 'Bus'],
      ),
      _DetailField(
        key: 'brand',
        label: 'Make / Brand',
        hint: 'e.g. Toyota, Honda, Suzuki',
      ),
      _DetailField(
        key: 'model',
        label: 'Model',
        hint: 'e.g. Corolla, CD 70, Mehran',
      ),
      _DetailField(
        key: 'year',
        label: 'Model Year',
        hint: 'e.g. 2020',
        isNumber: true,
      ),
      _DetailField(
        key: 'kmDriven',
        label: 'KM Driven',
        hint: 'e.g. 45000',
        isNumber: true,
      ),
      _DetailField(
        key: 'fuelAverage',
        label: 'Fuel Average (km/l)',
        hint: 'e.g. 15',
        isNumber: true,
      ),
      _DetailField(
        key: 'fuelType',
        label: 'Fuel Type',
        hint: 'Choose fuel type',
        options: <String>[
          'Petrol',
          'Diesel',
          'CNG',
          'Electric',
          'Hybrid',
        ],
      ),
      _DetailField(
        key: 'transmission',
        label: 'Transmission',
        hint: 'Choose transmission',
        options: <String>['Manual', 'Automatic'],
      ),
      _DetailField(
        key: 'engineCc',
        label: 'Engine (cc)',
        hint: 'e.g. 1300',
        isNumber: true,
      ),
      _DetailField(
        key: 'registrationCity',
        label: 'Registration city',
        hint: 'e.g. Punjab, Lahore, Multan',
      ),
      _DetailField(
        key: 'color',
        label: 'Color',
        hint: 'Choose colour',
        options: <String>[
          'White',
          'Black',
          'Silver',
          'Grey',
          'Red',
          'Blue',
          'Green',
          'Other',
        ],
      ),
      _DetailField(
        key: 'assembly',
        label: 'Assembly',
        hint: 'Choose assembly',
        options: <String>['Local', 'Imported'],
      ),
      _DetailField(
        key: 'bodyType',
        label: 'Body Type',
        hint: 'Choose body type',
        options: <String>[
          'Hatchback',
          'Sedan',
          'SUV',
          'Pickup',
          'Van',
          'Other',
        ],
      ),
      _DetailField(
        key: 'carDocuments',
        label: 'Car documents',
        hint: 'Choose documents',
        options: <String>['Original', 'Duplicate', 'File Missing'],
      ),
    ],
    'Mobiles': <_DetailField>[
      _DetailField(
        key: 'brand',
        label: 'Brand',
        hint: 'e.g. Samsung, Apple, Xiaomi',
      ),
      _DetailField(
        key: 'model',
        label: 'Model',
        hint: 'e.g. Galaxy A54, iPhone 13',
      ),
      _DetailField(
        key: 'ram',
        label: 'RAM',
        hint: 'Choose RAM',
        options: <String>[
          '2 GB',
          '4 GB',
          '6 GB',
          '8 GB',
          '12 GB',
          '16 GB',
        ],
      ),
      _DetailField(
        key: 'storage',
        label: 'Storage',
        hint: 'Choose storage',
        options: <String>[
          '32 GB',
          '64 GB',
          '128 GB',
          '256 GB',
          '512 GB',
          '1 TB',
        ],
      ),
      _DetailField(
        key: 'pta',
        label: 'PTA Status',
        hint: 'Choose PTA status',
        options: <String>['PTA Approved', 'Non-PTA'],
      ),
      _DetailField(
        key: 'battery',
        label: 'Battery (mAh)',
        hint: 'e.g. 5000',
        isNumber: true,
      ),
    ],
    'Property': <_DetailField>[
      _DetailField(
        key: 'propertyType',
        label: 'Property Type',
        hint: 'Choose property type',
        options: <String>[
          'House',
          'Flat / Apartment',
          'Plot',
          'Shop',
          'Office',
        ],
      ),
      _DetailField(
        key: 'area',
        label: 'Area',
        hint: 'e.g. 5 Marla, 1200 sq ft',
      ),
      _DetailField(
        key: 'bedrooms',
        label: 'Bedrooms',
        hint: 'e.g. 3',
        isNumber: true,
      ),
      _DetailField(
        key: 'bathrooms',
        label: 'Bathrooms',
        hint: 'e.g. 2',
        isNumber: true,
      ),
    ],
    'Electronics': <_DetailField>[
      _DetailField(
        key: 'brand',
        label: 'Brand',
        hint: 'e.g. Samsung, Haier, Dell',
      ),
      _DetailField(
        key: 'type',
        label: 'Type',
        hint: 'Choose type',
        options: <String>[
          'TV',
          'Laptop',
          'Fridge',
          'Washing Machine',
          'AC',
          'Camera',
          'Other',
        ],
      ),
      _DetailField(
        key: 'warranty',
        label: 'Warranty',
        hint: 'Choose warranty',
        options: <String>[
          'No Warranty',
          'Under Warranty',
          'Warranty Expired',
        ],
      ),
    ],
    'Fashion': <_DetailField>[
      _DetailField(
        key: 'gender',
        label: 'For',
        hint: 'Choose',
        options: <String>['Men', 'Women', 'Kids', 'Unisex'],
      ),
      _DetailField(
        key: 'size',
        label: 'Size',
        hint: 'Choose size',
        options: <String>['S', 'M', 'L', 'XL', 'XXL', 'Free Size'],
      ),
      _DetailField(
        key: 'brand',
        label: 'Brand',
        hint: 'e.g. Nike, Gul Ahmed',
      ),
    ],
    'Furniture': <_DetailField>[
      _DetailField(
        key: 'type',
        label: 'Type',
        hint: 'e.g. Sofa, Bed, Dining Table',
      ),
      _DetailField(
        key: 'material',
        label: 'Material',
        hint: 'Choose material',
        options: <String>['Wood', 'Metal', 'Plastic', 'Fabric', 'Other'],
      ),
    ],
    'Jobs': <_DetailField>[
      _DetailField(
        key: 'jobType',
        label: 'Job Type',
        hint: 'Choose job type',
        options: <String>[
          'Full Time',
          'Part Time',
          'Contract',
          'Internship',
        ],
      ),
      _DetailField(
        key: 'salary',
        label: 'Salary (Rs / month)',
        hint: 'e.g. 50000',
        isNumber: true,
      ),
      _DetailField(
        key: 'experience',
        label: 'Experience',
        hint: 'e.g. 2 years',
      ),
    ],
    'Animals': <_DetailField>[
      _DetailField(
        key: 'breed',
        label: 'Breed',
        hint: 'e.g. Persian, German Shepherd',
      ),
      _DetailField(
        key: 'age',
        label: 'Age',
        hint: 'e.g. 6 months',
      ),
      _DetailField(
        key: 'gender',
        label: 'Gender',
        hint: 'Choose gender',
        options: <String>['Male', 'Female'],
      ),
    ],
    'Services': <_DetailField>[
      _DetailField(
        key: 'serviceType',
        label: 'Service',
        hint: 'e.g. Plumbing, Home Tutor',
      ),
      _DetailField(
        key: 'experience',
        label: 'Experience',
        hint: 'e.g. 3 years',
      ),
    ],
  };

  static const List<Map<String, String>> categoryTiles =
      <Map<String, String>>[
    {'name': 'Mobiles', 'image': 'assets/icons/icon_mobiles.webp'},
    {'name': 'Vehicles', 'image': 'assets/icons/icon_vehicles.webp'},
    {'name': 'Property', 'image': 'assets/icons/icon_property.webp'},
    {'name': 'Electronics', 'image': 'assets/icons/icon_electronics.webp'},
    {'name': 'Fashion', 'image': 'assets/icons/icon_fashion.webp'},
    {'name': 'Furniture', 'image': 'assets/icons/icon_furniture.webp'},
    {'name': 'Jobs', 'image': 'assets/icons/icon_jobs.webp'},
    {'name': 'Animals', 'image': 'assets/icons/icon_animals.webp'},
    {'name': 'Services', 'image': 'assets/icons/icon_services.webp'},
  ];

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController =
      TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  String _category = '';
  String _condition = 'Used';
  String _city = 'Multan';
  Map<String, TextEditingController> _detailControllers =
      <String, TextEditingController>{};
  Map<String, String> _detailValues = <String, String>{};
  final List<File> _photos = <File>[];
  File? _videoFile;
  String _videoName = '';
  bool _isPosting = false;
  String _error = '';

  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    for (final TextEditingController c in _detailControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _cities {
    return LocationService.cities
        .where((String city) => city != 'All Pakistan')
        .toList();
  }

  void _onCategoryChanged(String category) {
    if (category == _category) {
      return;
    }
    final Map<String, TextEditingController> next =
        <String, TextEditingController>{};
    for (final _DetailField field
        in _categoryFields[category] ?? <_DetailField>[]) {
      if (field.options == null) {
        next[field.key] = TextEditingController();
      }
    }
    for (final TextEditingController c in _detailControllers.values) {
      c.dispose();
    }
    setState(() {
      _category = category;
      _detailControllers = next;
      _detailValues = <String, String>{};
    });
  }

  static const List<String> _ones = <String>[
    '',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen',
  ];
  static const List<String> _tens = <String>[
    '',
    '',
    'Twenty',
    'Thirty',
    'Forty',
    'Fifty',
    'Sixty',
    'Seventy',
    'Eighty',
    'Ninety',
  ];

  String _wordsBelow100(int n) {
    if (n < 20) {
      return _ones[n];
    }
    final String ten = _tens[n ~/ 10];
    final String one = n % 10 == 0 ? '' : ' ${_ones[n % 10]}';
    return '$ten$one';
  }

  String _wordsBelow1000(int n) {
    if (n < 100) {
      return _wordsBelow100(n);
    }
    final String hundred = '${_ones[n ~/ 100]} Hundred';
    final int rest = n % 100;
    return rest == 0 ? hundred : '$hundred ${_wordsBelow100(rest)}';
  }

  String _numberToWords(int n) {
    if (n == 0) {
      return 'Zero';
    }
    final List<String> parts = <String>[];
    final int crore = n ~/ 10000000;
    int rest = n % 10000000;
    if (crore > 0) {
      parts.add('${_wordsBelow1000(crore)} Crore');
    }
    final int lac = rest ~/ 100000;
    rest = rest % 100000;
    if (lac > 0) {
      parts.add('${_wordsBelow100(lac)} Lac');
    }
    final int thousand = rest ~/ 1000;
    rest = rest % 1000;
    if (thousand > 0) {
      parts.add('${_wordsBelow100(thousand)} Thousand');
    }
    if (rest > 0) {
      parts.add(_wordsBelow1000(rest));
    }
    return parts.join(' ');
  }

  String get _priceInWords {
    final double? price =
        double.tryParse(_priceController.text.trim());
    if (price == null || price <= 0) {
      return '';
    }
    return 'Rs ${_numberToWords(price.toInt())} Rupees Only';
  }

  Future<void> _pickPhotos() async {
    try {
      final List<XFile> picked = await _picker.pickMultiImage(
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (picked.isEmpty) {
        return;
      }
      final int roomLeft = 6 - _photos.length;
      if (roomLeft <= 0) {
        setState(() {
          _error = 'Max 6 photos. Remove one to add another.';
        });
        return;
      }
      final List<XFile> take = picked.take(roomLeft).toList();
      final List<File> croppedPhotos = <File>[];
      for (final XFile x in take) {
        final File? cropped = await _cropPhoto(File(x.path));
        croppedPhotos.add(cropped ?? File(x.path));
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _photos.addAll(croppedPhotos);
        _error = picked.length > roomLeft
            ? 'Max 6 photos. Only the first $roomLeft were added.'
            : '';
      });
    } catch (e) {
      setState(() {
        _error = 'Could not pick photos: $e';
      });
    }
  }

  Future<File?> _cropPhoto(File file) async {
    final CroppedFile? cropped = await ImageCropper().cropImage(
      sourcePath: file.path,
      aspectRatio: const CropAspectRatio(ratioX: 4, ratioY: 3),
      maxWidth: 1200,
      maxHeight: 900,
      compressQuality: 85,
      uiSettings: <PlatformUiSettings>[
        AndroidUiSettings(
          toolbarTitle: 'Crop photo',
          toolbarColor: AppTheme.primary,
          toolbarWidgetColor: Colors.white,
          lockAspectRatio: true,
        ),
        IOSUiSettings(
          title: 'Crop photo',
          aspectRatioLockEnabled: true,
        ),
      ],
    );
    if (cropped == null) {
      return null;
    }
    return File(cropped.path);
  }

  Future<void> _cropOnePhoto(int index) async {
    final File? cropped = await _cropPhoto(_photos[index]);
    if (cropped != null && mounted) {
      setState(() {
        _photos[index] = cropped;
      });
    }
  }

  void _showVideoSource() {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.videocam),
                title: const Text('Record a short video'),
                subtitle: const Text('Max 30 seconds'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickVideo(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.video_library),
                title: const Text('Choose a video from gallery'),
                subtitle: const Text('Max 30 seconds'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickVideo(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(seconds: 30),
      );
      if (picked == null) {
        return;
      }
      final File file = File(picked.path);
      final VideoPlayerController check =
          VideoPlayerController.file(file);
      try {
        await check.initialize();
      } catch (_) {
        await check.dispose();
        setState(() {
          _error = 'That video could not be read. Try another video.';
        });
        return;
      }
      final int seconds = check.value.duration.inSeconds;
      await check.dispose();
      if (seconds > 30) {
        setState(() {
          _error =
              'Video must be 30 seconds or less. This video is $seconds seconds. Pick a shorter clip.';
        });
        return;
      }
      setState(() {
        _videoFile = file;
        _videoName = picked.path.split('/').last;
        _error = '';
      });
    } catch (e) {
      setState(() {
        _error = 'Could not pick a video: $e';
      });
    }
  }

  Future<void> _postAd() async {
    final String title = _titleController.text.trim();
    final String description = _descriptionController.text.trim();
    final double? price =
        double.tryParse(_priceController.text.trim());
    if (_category.isEmpty) {
      setState(() {
        _error = 'Choose a category at the top first.';
      });
      return;
    }
    if (_photos.isEmpty) {
      setState(() {
        _error = 'Photos are required. Add at least 1 photo (max 6).';
      });
      return;
    }
    if (_videoFile == null) {
      setState(() {
        _error = 'Video is required. Add one short video (max 30 seconds).';
      });
      return;
    }
    if (title.isEmpty) {
      setState(() {
        _error = 'Title is required. Enter the product title.';
      });
      return;
    }
    if (description.isEmpty) {
      setState(() {
        _error = 'Description is required. Enter the product description.';
      });
      return;
    }
    if (price == null || price <= 0) {
      setState(() {
        _error = 'Price is required. Enter a valid price in Rs.';
      });
      return;
    }
    final Map<String, String> details = <String, String>{};
    for (final _DetailField field
        in _categoryFields[_category] ?? <_DetailField>[]) {
      final String value;
      if (field.options != null) {
        value = _detailValues[field.key] ?? '';
      } else {
        value = _detailControllers[field.key]?.text.trim() ?? '';
      }
      if (value.isEmpty) {
        setState(() {
          _error = '${field.label} is required for $_category.';
        });
        return;
      }
      details[field.key] = value;
    }
    if (_condition.isEmpty) {
      setState(() {
        _error = 'Condition is required. Choose one condition.';
      });
      return;
    }
    if (_city.isEmpty) {
      setState(() {
        _error = 'City is required. Choose your city.';
      });
      return;
    }
    final double limit = FilterSettings.maxPriceForCategory(_category);
    if (price > limit) {
      setState(() {
        _error =
            'Price is too high for $_category. Max is Rs ${limit.toStringAsFixed(0)}.';
      });
      return;
    }
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      setState(() {
        _error = 'Please login first.';
      });
      return;
    }
    setState(() {
      _isPosting = true;
      _error = '';
    });
    try {
      final AuthService auth =
          Provider.of<AuthService>(context, listen: false);
      final AdService adService =
          Provider.of<AdService>(context, listen: false);
      final userModel = await auth.getCurrentUserModel();
      final List<dynamic> uploaded = await Future.wait<dynamic>(<Future<dynamic>>[
        adService.uploadImages(userId: me.uid, files: _photos),
        adService.uploadVideo(userId: me.uid, file: _videoFile!),
      ]);
      final List<String> urls = uploaded[0] as List<String>;
      final String videoUrl = uploaded[1] as String;
      final AdModel ad = AdModel(
        id: '',
        title: title,
        description: description,
        price: price,
        category: _category,
        city: _city,
        condition: _condition,
        images: urls,
        videoUrl: videoUrl,
        userId: me.uid,
        userName: userModel?.name ?? me.displayName ?? 'OLX Lite User',
        createdAt: DateTime.now(),
        sellerIsBestSeller: userModel?.isBestSeller ?? false,
        details: details,
      );
      await adService.postAd(ad: ad);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ad posted! See it on Home.')),
      );
      for (final TextEditingController c in _detailControllers.values) {
        c.dispose();
      }
      setState(() {
        _titleController.clear();
        _descriptionController.clear();
        _priceController.clear();
        _category = '';
        _condition = 'Used';
        _city = 'Multan';
        _detailControllers = <String, TextEditingController>{};
        _detailValues = <String, String>{};
        _photos.clear();
        _videoFile = null;
        _videoName = '';
      });
    } catch (e) {
      setState(() {
        _error = 'Could not post the ad: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPosting = false;
        });
      }
    }
  }

  Widget _buildDetailFields() {
    final List<_DetailField> fields =
        _categoryFields[_category] ?? <_DetailField>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '${_category.toUpperCase()} DETAILS *',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 8),
        ...fields.map((_DetailField field) {
          if (field.options != null) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${field.label.toUpperCase()} *',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey<String>(
                      'detail_${_category}_${field.key}',
                    ),
                    initialValue: _detailValues[field.key],
                    decoration: InputDecoration(hintText: field.hint),
                    items: field.options!
                        .map(
                          (String option) => DropdownMenuItem<String>(
                            value: option,
                            child: Text(option),
                          ),
                        )
                        .toList(),
                    onChanged: (String? value) {
                      if (value != null) {
                        setState(() {
                          _detailValues[field.key] = value;
                        });
                      }
                    },
                  ),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${field.label.toUpperCase()} *',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _detailControllers[field.key],
                  keyboardType: field.isNumber
                      ? TextInputType.number
                      : TextInputType.text,
                  decoration: InputDecoration(hintText: field.hint),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Post an ad'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'CHOOSE CATEGORY *',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.7,
              ),
              itemCount: categoryTiles.length,
              itemBuilder: (BuildContext context, int index) {
                final Map<String, String> category = categoryTiles[index];
                final String name = category['name']!;
                final String image = category['image']!;
                final bool selected = _category == name;
                return InkWell(
                  onTap: () => _onCategoryChanged(name),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected ? AppTheme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: selected
                          ? null
                          : Border.all(color: AppTheme.borderGrey),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: <Widget>[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              image,
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              name,
                              textAlign: TextAlign.left,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: selected
                                    ? Colors.white
                                    : AppTheme.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            if (_category.isEmpty) ...<Widget>[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderGrey),
                ),
                child: const Text(
                  'Choose a category above. The form below will change for that category — a car will ask KM driven, fuel average, fuel type, transmission and more.',
                  style: TextStyle(color: AppTheme.textGrey),
                ),
              ),
              if (_error.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  _error,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ] else ...<Widget>[
              const Text(
                'PHOTOS * (MAX 6, PICK ALL AT ONCE)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ..._photos.asMap().entries.map((entry) {
                    final int index = entry.key;
                    final File photo = entry.value;
                    return Stack(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            photo,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          child: GestureDetector(
                            onTap: () => _cropOnePhoto(index),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: AppTheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.crop,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _photos.removeAt(index);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                  GestureDetector(
                    onTap: _pickPhotos,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderGrey),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.add_photo_alternate,
                            color: AppTheme.hintGrey,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Add photos',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.hintGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${_photos.length} of 6 photos. All cropped to 4:3. Tap the crop icon on a photo to crop it again.',
                style: const TextStyle(
                  color: AppTheme.textGrey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'VIDEO * (REQUIRED, MAX 30 SECONDS)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (_videoFile == null)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _showVideoSource,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      side: const BorderSide(color: AppTheme.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.videocam),
                    label: const Text('Add a short video'),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderGrey),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.play_circle_fill,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _videoName.isEmpty ? 'Video added' : _videoName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppTheme.ink),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () {
                          setState(() {
                            _videoFile = null;
                            _videoName = '';
                          });
                        },
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              const Text(
                'TITLE *',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  hintText: 'Product title',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'DESCRIPTION *',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Product description',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'PRICE (RS) *',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'e.g. 85000',
                ),
                onChanged: (_) {
                  setState(() {});
                },
              ),
              if (_priceInWords.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  _priceInWords,
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _buildDetailFields(),
              const SizedBox(height: 16),
              const Text(
                'CONDITION *',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _condition,
                decoration: const InputDecoration(
                  hintText: 'Choose condition',
                ),
                items: FilterSettings.conditions
                    .map(
                      (String condition) => DropdownMenuItem<String>(
                        value: condition,
                        child: Text(condition),
                      ),
                    )
                    .toList(),
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() {
                      _condition = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'CITY *',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _city,
                decoration: const InputDecoration(
                  hintText: 'Choose your city',
                ),
                items: _cities
                    .map(
                      (String city) => DropdownMenuItem<String>(
                        value: city,
                        child: Text(city),
                      ),
                    )
                    .toList(),
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() {
                      _city = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              if (_error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _error,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isPosting ? null : _postAd,
                  child: _isPosting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Post ad'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}