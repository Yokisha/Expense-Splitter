import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'profile_page.dart';
import 'login.dart';

class MainPage extends StatefulWidget {
  final String username;

  const MainPage({super.key, required this.username});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  double _monthlyBudget = 0;
  double _yearlySavings = 0;
  Map<String, double> expenses = {};
  final user = Supabase.instance.client.auth.currentUser;

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  Future<void> _loadFromSupabase() async {
    if (user == null) return;

    final response = await Supabase.instance.client
        .from('expenses')
        .select()
        .eq('user_id', user!.id)
        .maybeSingle();

    if (response != null) {
      final exp = response['data'] as String?;
      final budget = response['monthly_budget'] as double?;
      final yearly = response['yearly_savings'] as double?;

      if (exp != null) {
        final decoded = jsonDecode(exp) as Map<String, dynamic>;
        setState(() {
          expenses = decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
        });
      }

      if (budget != null) {
        setState(() {
          _monthlyBudget = budget;
        });
      }

      if (yearly != null) {
        setState(() {
          _yearlySavings = yearly;
        });
      }
    }
  }

  Future<void> _saveToSupabase() async {
    if (user == null) return;

    await Supabase.instance.client.from('expenses').upsert({
      'user_id': user!.id,
      'data': jsonEncode(expenses),
      'monthly_budget': _monthlyBudget,
      'yearly_savings': _yearlySavings,
    });
  }

  double get totalExpenses => expenses.values.fold(0, (s, e) => s + e);
  double get monthlySavings => _monthlyBudget - totalExpenses;

  void _addExpense(String category, double amount) {
    setState(() {
      expenses[category] = (expenses[category] ?? 0) + amount;
    });
    _saveToSupabase();
  }

  void _openAddExpenseDialog() {
    String category = '';
    String amount = '';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Add Expense'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Category'),
              onChanged: (v) => category = v,
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Amount'),
              keyboardType: TextInputType.number,
              onChanged: (v) => amount = v,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (category.isNotEmpty && double.tryParse(amount) != null) {
                _addExpense(category, double.parse(amount));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Expense added successfully")),
                );
              }
            },
            child: const Text('Save'),
          )
        ],
      ),
    );
  }

  /// 🔹 Close month logic
  void _closeMonth() {
    final leftover = monthlySavings;

    showDialog(
      context: context,
      builder: (_) {
        String budgetInput = '';
        String savingsInput = '';

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Close Month'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "You have ₹${leftover.toStringAsFixed(0)} left.\n"
                "Would you like to carry forward or move to savings?",
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(labelText: 'New Monthly Budget'),
                keyboardType: TextInputType.number,
                onChanged: (v) => budgetInput = v,
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Add to Yearly Savings'),
                keyboardType: TextInputType.number,
                onChanged: (v) => savingsInput = v,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final newBudget = double.tryParse(budgetInput) ?? 0;
                final addToSavings = double.tryParse(savingsInput) ?? 0;

                setState(() {
                  if (addToSavings > 0) {
                    _yearlySavings += leftover + addToSavings;
                    _monthlyBudget = newBudget;
                  } else {
                    _monthlyBudget = newBudget + leftover;
                  }

                  expenses.clear(); // reset expenses
                });

                _saveToSupabase();
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Month closed successfully")),
                );
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  Color _getColor(String category) {
    switch (category) {
      case 'Food':
        return Colors.orange;
      case 'Rent':
        return Colors.blue;
      case 'Petrol':
        return Colors.green;
      case 'Misc':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          'Expense Manager',
          style: GoogleFonts.newsreader(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.black87,
        leading: IconButton(
          icon: const Icon(Icons.logout, color: Colors.white),
          onPressed: _logout,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfilePage(
                    username: widget.username,
                    onAddExpense: (String cat, double amt) =>
                        _addExpense(cat, amt),
                  ),
                ),
              );
              await _loadFromSupabase();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hi, ${widget.username}',
                style: GoogleFonts.newsreader(
                    fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("Monthly Budget: ₹${_monthlyBudget.toStringAsFixed(0)}",
                style: GoogleFonts.newsreader(fontSize: 16)),
            Text("Yearly Savings: ₹${_yearlySavings.toStringAsFixed(0)}",
                style: GoogleFonts.newsreader(fontSize: 16)),
            const SizedBox(height: 24),

            // Pie Chart
            Text("Expenses Breakdown",
                style: GoogleFonts.newsreader(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              child: expenses.isEmpty
                  ? const Center(child: Text("No expenses yet"))
                  : PieChart(
                      PieChartData(
                        sections: expenses.entries.map((e) {
                          return PieChartSectionData(
                            value: e.value,
                            title: '${e.key}\n₹${e.value.toStringAsFixed(0)}',
                            color: _getColor(e.key),
                            radius: 70,
                            titleStyle: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          );
                        }).toList(),
                      ),
                    ),
            ),
            const SizedBox(height: 24),

            // Bar Chart
            Text("Savings vs Expenses",
                style: GoogleFonts.newsreader(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: true)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, meta) {
                          switch (val.toInt()) {
                            case 0:
                              return const Text('Expenses');
                            case 1:
                              return const Text('Savings');
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    BarChartGroupData(x: 0, barRods: [
                      BarChartRodData(
                          toY: totalExpenses,
                          width: 40,
                          color: Colors.redAccent)
                    ]),
                    BarChartGroupData(x: 1, barRods: [
                      BarChartRodData(
                          toY: monthlySavings > 0 ? monthlySavings : 0,
                          width: 40,
                          color: Colors.greenAccent)
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'closeMonth',
            onPressed: _closeMonth,
            label: const Text("Close Month"),
            icon: const Icon(Icons.calendar_month),
            backgroundColor: Colors.deepPurple,
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'addExpense',
            onPressed: _openAddExpenseDialog,
            backgroundColor: Colors.black,
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
