import 'package:flutter/material.dart';

class GeebyCategory {
  const GeebyCategory({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.icon,
    required this.color,
    this.isExpense = true,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final IconData icon;
  final Color color;
  final bool isExpense;

  String label(bool isEnglish) => isEnglish ? nameEn : nameAr;
}

class CategoriesCatalog {
  CategoriesCatalog._();

  static const List<GeebyCategory> all = [
    GeebyCategory(
      id: 'food',
      nameAr: 'أكل وكافيهات',
      nameEn: 'Food & Cafes',
      icon: Icons.restaurant_rounded,
      color: Color(0xFFE07A5F),
    ),
    GeebyCategory(
      id: 'groceries',
      nameAr: 'سوبرماركت',
      nameEn: 'Groceries',
      icon: Icons.shopping_basket_rounded,
      color: Color(0xFF2A9D8F),
    ),
    GeebyCategory(
      id: 'transport',
      nameAr: 'مواصلات وبنزين',
      nameEn: 'Transport',
      icon: Icons.directions_car_rounded,
      color: Color(0xFF457B9D),
    ),
    GeebyCategory(
      id: 'bills',
      nameAr: 'فواتير وشحن',
      nameEn: 'Bills & Telecom',
      icon: Icons.receipt_long_rounded,
      color: Color(0xFFE9C46A),
    ),
    GeebyCategory(
      id: 'shopping',
      nameAr: 'تسوق وملابس',
      nameEn: 'Shopping',
      icon: Icons.shopping_bag_rounded,
      color: Color(0xFF9B5DE5),
    ),
    GeebyCategory(
      id: 'subscriptions',
      nameAr: 'اشتراكات',
      nameEn: 'Subscriptions',
      icon: Icons.autorenew_rounded,
      color: Color(0xFF3A86FF),
    ),
    GeebyCategory(
      id: 'health',
      nameAr: 'صحة وصيدلية',
      nameEn: 'Health',
      icon: Icons.medical_services_rounded,
      color: Color(0xFFEF476F),
    ),
    GeebyCategory(
      id: 'installments',
      nameAr: 'أقساط والتزامات',
      nameEn: 'Installments',
      icon: Icons.calendar_month_rounded,
      color: Color(0xFFF4A261),
    ),
    GeebyCategory(
      id: 'other',
      nameAr: 'أخرى',
      nameEn: 'Other',
      icon: Icons.category_rounded,
      color: Color(0xFF64748B),
    ),
    GeebyCategory(
      id: 'self_transfer',
      nameAr: 'تحويل داخلي',
      nameEn: 'Self Transfer',
      icon: Icons.swap_horiz_rounded,
      color: Color(0xFF3B82F6),
      isExpense: false,
    ),
    GeebyCategory(
      id: 'income',
      nameAr: 'دخل واسترداد',
      nameEn: 'Income & Refund',
      icon: Icons.south_west_rounded,
      color: Color(0xFF10B981),
      isExpense: false,
    ),
  ];

  static List<GeebyCategory> get expenseCategories =>
      all.where((c) => c.isExpense).toList();

  static GeebyCategory byId(String? id) {
    return all.firstWhere(
      (c) => c.id == id,
      orElse: () => all.firstWhere((c) => c.id == 'other'),
    );
  }
}
