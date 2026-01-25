import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BudgetProvider extends ChangeNotifier {
  double _monthlyBudget = 0;
  double _monthlySavings = 0;
  double _yearlySavings = 0;
  Map<String, double> _expenses = {};

  double get monthlyBudget => _monthlyBudget;
  double get monthlySavings => _monthlySavings;
  double get yearlySavings => _yearlySavings;
  Map<String, double> get expenses => _expenses;

  double get totalExpenses =>
      _expenses.values.fold(0, (sum, item) => sum + item);

  double get remainingBudget =>
      _monthlyBudget - _monthlySavings - totalExpenses;

  /// 🔹 Load data from local storage
  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _monthlyBudget = prefs.getDouble("monthlyBudget") ?? 0;
    _monthlySavings = prefs.getDouble("monthlySavings") ?? 0;
    _yearlySavings = prefs.getDouble("yearlySavings") ?? 0;

    final expStr = prefs.getString("expenses");
    if (expStr != null) {
      final decoded = jsonDecode(expStr) as Map<String, dynamic>;
      _expenses =
          decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }

    notifyListeners();
  }

  /// 🔹 Save data
  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble("monthlyBudget", _monthlyBudget);
    await prefs.setDouble("monthlySavings", _monthlySavings);
    await prefs.setDouble("yearlySavings", _yearlySavings);
    await prefs.setString("expenses", jsonEncode(_expenses));
  }

  /// 🔹 Set monthly budget + savings
  void setBudgetAndSavings(double budget, double savings) {
    _monthlyBudget = budget;
    _monthlySavings = savings;
    _yearlySavings += savings;
    _saveData();
    notifyListeners();
  }

  /// 🔹 Add expense
  void addExpense(String category, double amount) {
    _expenses[category] = (_expenses[category] ?? 0) + amount;
    _saveData();
    notifyListeners();
  }

  /// 🔹 Close month
  void closeMonth({required bool addToSavings, required double newBudget, required double newSavings}) {
    if (addToSavings) {
      _yearlySavings += remainingBudget;
    } else {
      _monthlyBudget = newBudget + remainingBudget;
      _monthlySavings = newSavings;
      _yearlySavings += newSavings;
    }

    _expenses.clear();
    _saveData();
    notifyListeners();
  }
}
