//import 'dart:ffi';

import 'package:expanse1/bar%20graph/bar_graph.dart';
import 'package:expanse1/components/my_list_tile.dart';
import 'package:expanse1/database/expense_database.dart';
import 'package:expanse1/helper/helper_functions.dart';

import 'package:expanse1/models/expense.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../helper/helper_functions.dart ' as helper;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // text controllers
  TextEditingController nameController = TextEditingController();
  TextEditingController amountController = TextEditingController();

  //futures to load graph data
  Future<Map<int, double>>? _monthlyTotalsFuture;
  Future<double>? _calculateCurrentMonthTotal;

  @override
  void initState() {
    //read db on initial start up
    Provider.of<ExpenseDatabase>(context, listen: false).readExpenses();
//load futures
    refreshData();

    super.initState();
  }

  // refresh graph data
  void refreshData() {
    _monthlyTotalsFuture = Provider.of<ExpenseDatabase>(context, listen: false)
        .calculateMonthlyTotals();
    _calculateCurrentMonthTotal =
        Provider.of<ExpenseDatabase>(context, listen: false)
            .calculateCurrentMonthTotal();
  }

  // open new Expense box
  void openNewExpenseBox() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("New Expanses"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // expense name
            TextField(
              controller: nameController,
              decoration: const InputDecoration(hintText: "Expense Name"),
            ),

            // Expense amount
            TextField(
              controller: amountController,
              decoration: const InputDecoration(hintText: "Expense Amount"),
            ),
          ],
        ),
        actions: [
          //   cancel button
          _cancelButton(),
          //   save button
          _createNewExpenseButton()
        ],
      ),
    );
  }

  //open edit box
  void openEditBox(Expense expense) {
    //pre-fill the existing value into textfeilds
    String existingName = expense.name;
    String existingAmount = expense.amount.toString();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Expanses"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // expense name
            TextField(
              controller: nameController,
              decoration: InputDecoration(hintText: existingName),
            ),

            // Expense amount
            TextField(
              controller: amountController,
              decoration: InputDecoration(hintText: existingAmount),
            ),
          ],
        ),
        actions: [
          //   cancel button
          _cancelButton(),
          //   save button
          _editExpenseButton(expense),
        ],
      ),
    );
  }

  //open delete box
  void openDeleteBox(Expense expense) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Expanses?"),
        actions: [
          //   cancel button
          _cancelButton(),
          //   save button
          _deleteExpenseButton(expense.id),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ExpenseDatabase>(builder: (context, value, child) {
      //get dates
      int startMonth = value.getStartMonth();
      int startYear = value.getStartyear();
      int currentMonth = DateTime.now().month;
      int currentYear = DateTime.now().year;
      //calculate the number of months since from the first month
      int monthcount =
          calculateMonthCount(startYear, startMonth, currentYear, currentMonth);
      //only display the expenses for the current month
      List<Expense> currentMonthExpenses = value.allExpenses.where((expense) {
        return expense.date.year == currentYear &&
            expense.date.month == currentMonth;
      }).toList();

      return Scaffold(
          backgroundColor: Colors.pink.shade100,
          floatingActionButton: FloatingActionButton(
            onPressed: openNewExpenseBox,
            child: const Icon(Icons.add),
          ),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: FutureBuilder<double>(
              future: _calculateCurrentMonthTotal,
              builder: (context, snapshot) {
                //loaded
                if (snapshot.connectionState == ConnectionState.done) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      //amount total
                      Text(' \$${snapshot.data!.toStringAsFixed(2)}'),
                      // current month name
                      Text(getCurrentMonthName()),
                    ],
                  );
                }
                //loading
                else {
                  return const Text("loading...");
                }
              },
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                //GRAPH UI
                SizedBox(
                  height: 250,
                  child: FutureBuilder(
                    future: _monthlyTotalsFuture,
                    builder: (context, snapshot) {
                      //data is loaded

                      if (snapshot.connectionState == ConnectionState.done) {
                        final monthlyTotals = snapshot.data ?? {};

                        //create a list of month summery
                        List<double> monthlySummary = List.generate(
                            monthcount,
                            (index) =>
                                monthlyTotals[startMonth + index] ?? 0.0);
                        //calculate yearMonth cosidering startMonth &index
                        // int year =
                        //     startYear + (startMonth + index - 1) ~/ 12;
                        // int month = (startMonth + index - 1) % 12 + 1;
                        //create an yearmonth key
                        // String yearMonthKey = '$year-$month';
                        //return yearMonthTotal 0.0
                        // return monthlyTotals[yearMonthKey] ?? 0.0;

                        return MyBarGraph(
                            monthlySummary: monthlySummary,
                            startMonth: startMonth);
                      }
                      //loading
                      else {
                        return const Center(
                          child: Text("Loading.."),
                        );
                      }
                    },
                  ),
                ),

                const SizedBox(height: 25),

                //EXPANSE LIST UI
                Expanded(
                  child: ListView.builder(
                    itemCount: currentMonthExpenses.length,
                    itemBuilder: (context, index) {
                      //reverse the index to show latest
                      int reversedIndex =
                          currentMonthExpenses.length - 1 - index;

                      // get individual expense
                      Expense individualExpense =
                          currentMonthExpenses[reversedIndex];

                      // return list tile ui
                      return MyListTile(
                        title: individualExpense.name,
                        trailing: helper.formatAmount(individualExpense.amount),
                        onEditPressed: (context) =>
                            openEditBox(individualExpense),
                        onDeletPressed: (context) =>
                            openDeleteBox(individualExpense),
                      );
                    },
                  ),
                )
              ],
            ),
          ));
    });
  }

//   cancel button
  Widget _cancelButton() {
    return MaterialButton(
      onPressed: () {
        //   pop box
        Navigator.pop(context);

        //   clear controllers
        nameController.clear();
        amountController.clear();
      },
      child: const Text('Cancel'),
    );
  }

//   save button
  Widget _createNewExpenseButton() {
    return MaterialButton(
      onPressed: () async {
        //   only save
        if (nameController.text.isNotEmpty &&
            amountController.text.isNotEmpty) {
          //   pop box
          Navigator.pop(context);
          //   create new Expense

          Expense newExpense = Expense(
              name: nameController.text,
              amount: helper.covertStringToDouble(amountController.text),
              date: DateTime.now());

          //   save to db
          await context.read<ExpenseDatabase>().createNewExpense(newExpense);

          //refresh graph
          refreshData();

          //clear controllers
          nameController.clear();
          amountController.clear();
        }
      },
      child: const Text('Save'),
    );
  }

  //save Button-> Edit existing expenses
  Widget _editExpenseButton(Expense expense) {
    return MaterialButton(
      onPressed: () async {
        //save as long as at least one textfield has been chainged
        if (nameController.text.isNotEmpty ||
            amountController.text.isNotEmpty) {
          //pop the box
          Navigator.pop(context);
          //create a updated expenses
          Expense updatedExpense = Expense(
            name: nameController.text.isNotEmpty
                ? nameController.text
                : expense.name,
            amount: amountController.text.isNotEmpty
                ? helper.covertStringToDouble(amountController.text)
                : expense.amount,
            date: DateTime.now(),
          );
          //old expenses id
          int existingId = expense.id;
          // save to db
          await context
              .read<ExpenseDatabase>()
              .updateExpense(existingId, updatedExpense);
          //refresh graph
          refreshData();
        }
      },
      child: const Text("Save"),
    );
  }

  //delete Button
  Widget _deleteExpenseButton(int id) {
    return MaterialButton(
      onPressed: () async {
        //pop box
        Navigator.pop(context);
        //delete expense from db
        await context.read<ExpenseDatabase>().deleteExpense(id);

        //refresh graph
        refreshData();
      },
      child: const Text("Delete"),
    );
  }
}
