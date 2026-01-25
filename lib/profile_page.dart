import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePage extends StatefulWidget {
  final String username;
  final Function(String, double) onAddExpense;

  const ProfilePage({
    super.key,
    required this.username,
    required this.onAddExpense,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, double> _localExpenses = {};
  double? _monthlyBudget;
  double _monthlySavings = 0;
  double _yearlySavings = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// 🔹 Load data from SharedPreferences
  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final expensesStr = prefs.getString("expenses");
    if (expensesStr != null) {
      final decoded = jsonDecode(expensesStr) as Map<String, dynamic>;
      _localExpenses =
          decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }

    setState(() {
      _monthlyBudget = prefs.getDouble("monthlyBudget");
      _monthlySavings = prefs.getDouble("monthlySavings") ?? 0;
      _yearlySavings = prefs.getDouble("yearlySavings") ?? 0;
    });
  }

  /// 🔹 Save state to SharedPreferences
  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("expenses", jsonEncode(_localExpenses));
    if (_monthlyBudget != null) {
      await prefs.setDouble("monthlyBudget", _monthlyBudget!);
    }
    await prefs.setDouble("monthlySavings", _monthlySavings);
    await prefs.setDouble("yearlySavings", _yearlySavings);
  }

  double get totalExpenses =>
      _localExpenses.values.fold(0, (sum, item) => sum + item);

  double get remainingBudget {
    if (_monthlyBudget == null) return 0;
    return _monthlyBudget! - _monthlySavings - totalExpenses;
  }

  /// 🔹 Add new expense
  void _addExpense() {
    String category = "";
    String amountStr = "";

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white.withOpacity(0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Add Expense",
            style: GoogleFonts.newsreader(
                fontWeight: FontWeight.bold, fontSize: 22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(labelText: "Category"),
              onChanged: (val) => category = val,
            ),
            TextField(
              decoration: const InputDecoration(labelText: "Amount"),
              keyboardType: TextInputType.number,
              onChanged: (val) => amountStr = val,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              if (category.isNotEmpty && double.tryParse(amountStr) != null) {
                double value = double.parse(amountStr);

                setState(() {
                  _localExpenses[category] =
                      (_localExpenses[category] ?? 0) + value;
                });

                await _saveData();
                widget.onAddExpense(category, value);

                if (_monthlyBudget != null &&
                    totalExpenses > (_monthlyBudget! - _monthlySavings)) {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text("Budget Exceeded",
                          style: GoogleFonts.newsreader(
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent)),
                      content: Text("You have exceeded your budget this month.",
                          style: GoogleFonts.newsreader(fontSize: 16)),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text("OK"),
                        ),
                      ],
                    ),
                  );
                }
              }
              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  /// 🔹 Set monthly budget and savings
  void _setBudgetAndSavings() {
    String budgetStr = "";
    String savingsStr = "";

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white.withOpacity(0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Set Monthly Budget & Savings",
            style: GoogleFonts.newsreader(
                fontWeight: FontWeight.bold, fontSize: 22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(labelText: "Monthly Budget"),
              keyboardType: TextInputType.number,
              onChanged: (val) => budgetStr = val,
            ),
            TextField(
              decoration: const InputDecoration(labelText: "Monthly Savings"),
              keyboardType: TextInputType.number,
              onChanged: (val) => savingsStr = val,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              double parsedBudget =
                  double.tryParse(budgetStr.isEmpty ? "0" : budgetStr) ?? 0;
              double parsedSavings =
                  double.tryParse(savingsStr.isEmpty ? "0" : savingsStr) ?? 0;

              setState(() {
                _monthlyBudget = parsedBudget;
                _monthlySavings = parsedSavings;
                _yearlySavings += parsedSavings; // auto reflect in yearly
              });

              await _saveData();
              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  /// 🔹 Reset all monthly data
  Future<void> _resetAll() async {
    setState(() {
      _localExpenses.clear();
      _monthlyBudget = 0;
      _monthlySavings = 0;
    });
    await _saveData();
  }

  /// 🔹 End of month logic
  void _showEndOfMonthChoiceDialog() {
    if (remainingBudget <= 0) {
      _resetAll();
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("End of Month Balance",
            style: GoogleFonts.newsreader(fontWeight: FontWeight.bold)),
        content: Text(
          "You have ${remainingBudget.toStringAsFixed(2)} remaining. "
          "Would you like to add it to savings or carry it forward?",
          style: GoogleFonts.newsreader(fontSize: 16),
        ),
        actions: [
          /// 🔹 Add to savings
          TextButton(
            onPressed: () async {
              setState(() {
                _yearlySavings += remainingBudget;
              });
              await _resetAll();
              Navigator.pop(ctx);
            },
            child: const Text("Add to Savings"),
          ),

          /// 🔹 Carry forward with new budget + new savings
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);

              String budgetStr = "";
              String savingsStr = "";

              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text("Set New Budget & Savings"),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        decoration: const InputDecoration(
                            labelText: "Enter new monthly budget"),
                        keyboardType: TextInputType.number,
                        onChanged: (val) => budgetStr = val,
                      ),
                      TextField(
                        decoration: const InputDecoration(
                            labelText: "Enter new monthly savings"),
                        keyboardType: TextInputType.number,
                        onChanged: (val) => savingsStr = val,
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () async {
                        double newBudget =
                            double.tryParse(budgetStr.isEmpty ? "0" : budgetStr) ??
                                0;
                        double newSavings =
                            double.tryParse(savingsStr.isEmpty ? "0" : savingsStr) ??
                                0;

                        setState(() {
                          _monthlyBudget = newBudget + remainingBudget;
                          _monthlySavings = newSavings;
                          _yearlySavings += newSavings; // add immediately
                          _localExpenses.clear(); // reset expenses
                        });

                        await _saveData();
                        Navigator.pop(context);
                      },
                      child: const Text("Save"),
                    ),
                  ],
                ),
              );
            },
            child: const Text("Carry Forward"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = GoogleFonts.newsreader(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: const Color.fromARGB(255, 66, 66, 66),
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            "assets/profileimage.jpg",
            fit: BoxFit.cover,
            errorBuilder: (ctx, _, __) =>
                Container(color: Colors.white), // fallback
          ),
          Container(color: Colors.black.withOpacity(0.05)),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 60),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back,
                      color: Color.fromARGB(255, 125, 123, 123)),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(height: 1),

                Center(
                  child: Text("Profile Page",
                      style: GoogleFonts.newsreader(
                          fontSize: 50,
                          fontWeight: FontWeight.bold,
                          color: const Color.fromARGB(255, 66, 66, 66))),
                ),
                const SizedBox(height: 5),

                Center(
                  child: Text("Welcome Back ${widget.username}",
                      style: textStyle),
                ),
                const SizedBox(height: 15),

                GestureDetector(
                  onTap: _setBudgetAndSavings,
                  child: Center(
                    child: Text(
                      _monthlyBudget == null || _monthlyBudget == 0
                          ? "Tap to set your Monthly Budget and Savings"
                          : "Monthly Budget: ${_monthlyBudget!.toStringAsFixed(2)}",
                      style: textStyle,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                Center(
                  child: Text("Savings: ${_monthlySavings.toStringAsFixed(2)}",
                      style: textStyle),
                ),
                const SizedBox(height: 10),

                Expanded(
                  child: ListView(
                    children: [
                      ..._localExpenses.entries.map((entry) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(entry.key, style: textStyle),
                                Text(entry.value.toStringAsFixed(2),
                                    style: textStyle),
                              ],
                            ),
                          )),
                      const SizedBox(height: 12),

                      GestureDetector(
                        onTap: _addExpense,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("Add your other expenses", style: textStyle),
                            const SizedBox(width: 6),
                            const Icon(Icons.add, color: Colors.black),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(thickness: 0.5, color: Colors.grey),

                Center(
                  child: Column(
                    children: [
                      Text("Your expenses this month: ${totalExpenses.toStringAsFixed(2)}",
                          style: textStyle),
                      Text("Remaining budget: ${remainingBudget.toStringAsFixed(2)}",
                          style: textStyle),
                      Text("Yearly savings total: ${_yearlySavings.toStringAsFixed(2)}",
                          style: textStyle),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _showEndOfMonthChoiceDialog,
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.transparent,
                        ),
                        child: Text("Close this Month", style: textStyle),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
