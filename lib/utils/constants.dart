import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Colors.orange;
  static const Color background = Colors.black;
  static const Color text = Colors.white;
  static const Color container = Color.fromRGBO(0, 0, 0, 0.7);
}

class AppTextStyles {
  static const TextStyle title = TextStyle(
    fontSize: 24,
    color: AppColors.primary,
    fontWeight: FontWeight.bold,
  );
  
  static const TextStyle body = TextStyle(
    fontSize: 16,
    color: AppColors.text,
  );
}