import 'package:flutter/material.dart';

class AvatarOption {
  final String id;
  final String emoji;
  final int color;
  final String label;

  const AvatarOption({
    required this.id,
    required this.emoji,
    required this.color,
    required this.label,
  });
}

class Avatars {
  static const List<AvatarOption> male = <AvatarOption>[
    AvatarOption(id: 'male_1', emoji: '👨', color: 0xFF1976D2, label: 'Man 1'),
    AvatarOption(id: 'male_2', emoji: '👨‍🦱', color: 0xFF00897B, label: 'Man 2'),
    AvatarOption(id: 'male_3', emoji: '🧔', color: 0xFF5D4037, label: 'Man 3'),
    AvatarOption(id: 'male_4', emoji: '👨‍🦰', color: 0xFFBF360C, label: 'Man 4'),
    AvatarOption(id: 'male_5', emoji: '👱‍♂️', color: 0xFF1565C0, label: 'Man 5'),
    AvatarOption(id: 'male_6', emoji: '🧑‍🦱', color: 0xFF2E7D32, label: 'Man 6'),
  ];

  static const List<AvatarOption> female = <AvatarOption>[
    AvatarOption(id: 'female_1', emoji: '👩', color: 0xFFD81B60, label: 'Woman 1'),
    AvatarOption(id: 'female_2', emoji: '👩‍🦱', color: 0xFF7B1FA2, label: 'Woman 2'),
    AvatarOption(id: 'female_3', emoji: '👱‍♀️', color: 0xFF00838F, label: 'Woman 3'),
    AvatarOption(id: 'female_4', emoji: '👩‍🦰', color: 0xFFBF360C, label: 'Woman 4'),
    AvatarOption(id: 'female_5', emoji: '🧕', color: 0xFF6A1B9A, label: 'Woman 5'),
    AvatarOption(id: 'female_6', emoji: '👩‍🦳', color: 0xFF455A64, label: 'Woman 6'),
  ];

  static List<AvatarOption> get all => <AvatarOption>[...male, ...female];

  static AvatarOption? fromId(String? id) {
    if (id == null || id.isEmpty) {
      return null;
    }
    for (final AvatarOption option in all) {
      if (option.id == id) {
        return option;
      }
    }
    return null;
  }

  static Widget widget({
    required String? photoUrl,
    required String name,
    double radius = 32,
    double fontSize = 28,
  }) {
    final AvatarOption? avatar = fromId(photoUrl);
    if (avatar != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Color(avatar.color),
        child: Text(
          avatar.emoji,
          style: TextStyle(fontSize: fontSize),
        ),
      );
    }
    if (photoUrl != null &&
        photoUrl.isNotEmpty &&
        photoUrl.startsWith('http')) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: NetworkImage(photoUrl),
        backgroundColor: const Color(0xFF002F34),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF002F34),
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: fontSize,
        ),
      ),
    );
  }
}