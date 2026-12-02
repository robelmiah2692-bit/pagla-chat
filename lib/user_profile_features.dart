import 'package:flutter/material.dart';
import 'visitors_screen.dart';
import 'my_posts_screen.dart';
import 'vip_benefits_screen.dart';


class UserProfileFeatures {
  static void openVisitors(BuildContext context) {
    Navigator.push(context,
        MaterialPageRoute(builder: (context) => const VisitorsScreen()));
  }

  static void openMyPosts(BuildContext context) {
    Navigator.push(context,
        MaterialPageRoute(builder: (context) => const MyPostsScreen()));
  }

  static void openVIP(BuildContext context, Map<String, dynamic> userData) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VIPBenefitsScreen(userData: userData),
      ),
    );
  }
}
