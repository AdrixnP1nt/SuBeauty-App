import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/currency.dart';

enum MoneyVariant { income, expense, pending, neutral }

class MoneyText extends StatelessWidget {
  final int amountGs;
  final MoneyVariant variant;
  final double fontSize;
  final FontWeight fontWeight;

  const MoneyText(
    this.amountGs, {
    super.key,
    this.variant = MoneyVariant.neutral,
    this.fontSize = 14,
    this.fontWeight = FontWeight.w700,
  });

  Color get _color => switch (variant) {
        MoneyVariant.income => AppColors.income,
        MoneyVariant.expense => AppColors.expense,
        MoneyVariant.pending => AppColors.goldSoft,
        MoneyVariant.neutral => AppColors.ivory,
      };

  @override
  Widget build(BuildContext context) => Text(
        formatGs(amountGs),
        style: TextStyle(
          color: _color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
}
