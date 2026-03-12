import 'dart:async';

import 'package:expanse1/models/expense.dart';
import 'package:flutter/cupertino.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

class ExpenseDatabase extends ChangeNotifier {
  static late Isar isar;
  List<Expense> _allExpenses = [];
// Setup
// initialize db
  static Future<void> initialize() async {
    final dir = await getApplicationDocumentsDirectory();
    isar = await Isar.open([ExpenseSchema], directory: dir.path);
  }

// Getters
  List<Expense> get allExpenses => _allExpenses;

// Operations
// create-new exp
  Future<void> createNewExpense(Expense newExpense) async {
//   Add to db
    await isar.writeTxn(() => isar.expenses.put(newExpense));

// re read form db
    await readExpenses();
  }

// read-from db
  Future<void> readExpenses() async {
//   fetch all existing expenses
    List<Expense> fetchedExpenses = await isar.expenses.where().findAll();

//   give to local list
    _allExpenses.clear();
    _allExpenses.addAll(fetchedExpenses);

//   update UI
    notifyListeners();
  }

// update-edit exp
  Future<void> updateExpense(int id, Expense updatedExpense) async {
// make sure new exp has same id as existing one
    updatedExpense.id = id;

// update in db
    await isar.writeTxn(() => isar.expenses.put(updatedExpense));

// re read from db
    await readExpenses();
  }

// delete
  Future<void> deleteExpense(int id) async {
//     delete from db
    await isar.writeTxn(() => isar.expenses.delete(id));
// re read from db
    await readExpenses();
  }

// Helper

//calculate total expanses
  Future<Map<int, double>> calculateMonthlyTotals() async {
    //expanse read from db
    await readExpenses();
    //create map to track the total expense of month
    Map<int, double> monthlyTotals = {};
    //iterate overall expenses
    for (var expense in _allExpenses) {
      //extract the month form the date of the expense
      int month = expense.date.month;

      //if the month is not yet in map intilaize to 0
      if (!monthlyTotals.containsKey(month)) {
        monthlyTotals[month] = 0;
      }
      //add the expense amount to the total
      monthlyTotals[month] = monthlyTotals[month]! + expense.amount;
    }
    return monthlyTotals;
  }

  //calculate the current month total
  Future<double> calculateCurrentMonthTotal() async {
    //ensure expense read from database
    await readExpenses();

    //get current Month ,Year
    int currentMonth = DateTime.now().month;
    int currentYear = DateTime.now().year;

    // filter the expenses for this month,this year
    List<Expense> currentMonthExpenses = _allExpenses.where((expense) {
      return expense.date.month == currentMonth &&
          expense.date.year == currentYear;
    }).toList();

    //calculate the total amount of this Month,
    double total =
        currentMonthExpenses.fold(0, (sum, expense) => sum + expense.amount);
    return total;
  }

//get start month
  int getStartMonth() {
    if (_allExpenses.isEmpty) {
      return DateTime.now().month; //Default to current month if no
    }
    //sort date to find earlist
    _allExpenses.sort(
      (a, b) => a.date.compareTo(b.date),
    );
    return _allExpenses.first.date.month;
  }

//get start year
  int getStartyear() {
    if (_allExpenses.isEmpty) {
      return DateTime.now().year; //Default to current year if no
    }
    //sort date to find earlist
    _allExpenses.sort(
      (a, b) => a.date.compareTo(b.date),
    );
    return _allExpenses.first.date.year;
  }
}
