import 'package:flutter/material.dart';



Future<DateTime?> pickExpiryDate(
    BuildContext context,
    DateTime? selectedDate,
    ) async {

  // Use the existing date when editing or today's date when adding
  DateTime initialDate = selectedDate ?? DateTime.now();

  // Define the allowed date range
  DateTime firstDate = DateTime(2000);
  DateTime lastDate = DateTime(2100, 12, 31);

  // Include an existing date if it is outside the normal range
  if (initialDate.isBefore(firstDate)) {
    firstDate = initialDate;
  }

  if (initialDate.isAfter(lastDate)) {
    lastDate = initialDate;
  }

  // NEW: Open Flutter's built-in calendar
  return await showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    helpText: 'Select expiry',
    confirmText: 'OK',
    cancelText: 'Cancel',
    initialEntryMode: DatePickerEntryMode.calendarOnly,
  );
}

// Convert the selected date into a readable format
// Example: 28 Dec 2026
String formatDate(DateTime date) {
  List<String> months = [
    'Jan', 'Feb', 'Mar', 'Apr',
    'May', 'Jun', 'Jul', 'Aug',
    'Sep', 'Oct', 'Nov', 'Dec'
  ];

  // Subtract 1 because list indexes start from zero
  String month = months[date.month - 1];

  return '${date.day} $month ${date.year}';
}