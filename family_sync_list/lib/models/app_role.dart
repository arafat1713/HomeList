import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppRole {
  home,
  outside;

  String get storageKey => name;

  String get label => switch (this) {
        AppRole.home => 'At Home',
        AppRole.outside => 'Outside',
      };

  String get shortSubtitle => switch (this) {
        AppRole.home => 'Add, edit & remove items',
        AppRole.outside => 'View live & tick bought items',
      };

  Color get accentColor => switch (this) {
        AppRole.home => AppColors.homeAccent,
        AppRole.outside => AppColors.outsideAccent,
      };

  Color get tintColor => switch (this) {
        AppRole.home => AppColors.homeTint,
        AppRole.outside => AppColors.outsideTint,
      };

  IconData get icon => switch (this) {
        AppRole.home => Icons.home_rounded,
        AppRole.outside => Icons.shopping_bag_rounded,
      };

  static AppRole? fromKey(String? key) {
    if (key == null) return null;
    for (final role in AppRole.values) {
      if (role.storageKey == key) return role;
    }
    return null;
  }
}
