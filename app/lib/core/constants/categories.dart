import 'package:flutter/material.dart';

class ExpenseCategory {
  const ExpenseCategory({
    required this.name,
    required this.icon,
    required this.color,
  });

  final String name;
  final IconData icon;
  final Color color;
}

class ExpenseCategories {
  static const List<ExpenseCategory> all = [
    ExpenseCategory(
      name: 'Groceries',
      icon: Icons.shopping_basket_outlined,
      color: Color(0xFF2E7D32),
    ),
    ExpenseCategory(
      name: 'Vegetables/Fruits',
      icon: Icons.eco_outlined,
      color: Color(0xFF558B2F),
    ),
    ExpenseCategory(
      name: 'Dairy',
      icon: Icons.local_drink_outlined,
      color: Color(0xFF0288D1),
    ),
    ExpenseCategory(
      name: 'Utilities/Bills',
      icon: Icons.receipt_long_outlined,
      color: Color(0xFFEF6C00),
    ),
    ExpenseCategory(
      name: 'Medicines',
      icon: Icons.medication_outlined,
      color: Color(0xFFC62828),
    ),
    ExpenseCategory(
      name: 'Transport',
      icon: Icons.directions_bus_outlined,
      color: Color(0xFF5E35B1),
    ),
    ExpenseCategory(
      name: 'Household Supplies',
      icon: Icons.cleaning_services_outlined,
      color: Color(0xFF00838F),
    ),
    ExpenseCategory(
      name: 'Other',
      icon: Icons.category_outlined,
      color: Color(0xFF546E7A),
    ),
  ];

  static final Map<String, ExpenseCategory> _byName = {
    for (final c in all) c.name: c,
  };

  static ExpenseCategory byName(String name) => _byName[name] ?? all.last;
}
