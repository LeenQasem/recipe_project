import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'add_food_item.dart';
import 'item_actions.dart';
// Manages and displays the kitchen inventory.
class KitchenPage extends StatefulWidget {
  const KitchenPage({super.key});

  @override
  State<KitchenPage> createState() => _KitchenPageState();
}

class _KitchenPageState extends State<KitchenPage> {

  // Access the food items of the currently logged-in user
  final items = FirebaseFirestore.instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid)
      .collection('items');

  // Automatically listen for changes in Firebase
  late final itemStream = items.snapshots();

  // Default values of the dropdowns
  String selectedCategory = 'All categories';
  String selectedStatus = 'Available';

  List<String> categories = [
    'All categories',
    'Produce',
    'Dairy',
    'Protein',
    'Grains',
    'Pantry',
    'Frozen',
    'Drinks',
    'Other'
  ];

  List<String> statuses = [
    'Available',
    'Consumed',
    'Wasted',
    'All'
  ];

  // Calculate the remaining days until expiration
  int calculateDays(DateTime expiryDate) {
    DateTime now = DateTime.now();

    // Ignore hours and minutes when comparing dates
    DateTime today = DateTime.utc(now.year, now.month, now.day);
    DateTime expiry = DateTime.utc(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
    );

    return expiry.difference(today).inDays;
  }

  // Determine the expiration message
  String expiryText(int days) {
    if (days < 0) {
      return 'Expired';
    } else if (days == 0) {
      return 'Due today';
    } else if (days == 1) {
      return 'Due tomorrow';
    } else {
      return 'Due in $days days';
    }
  }

  // Change the expiry label color according to remaining days
  Color expiryColor(int days) {
    if (days <= 1) {
      return Color(0xffFEDACC); // Peach
    } else if (days <= 3) {
      return Color(0xffFDE8A9); // Yellow
    } else {
      return Color(0xffD7ECDB); // Green
    }
  }

  // Each category has a different background color
  Color categoryColor(String category) {
    if (category == 'Produce') {
      return Color(0xffD7ECDB);
    } else if (category == 'Dairy') {
      return Color(0xffFDE8A9);
    } else if (category == 'Protein') {
      return Color(0xffFEDACC);
    } else {
      return Color(0xffECDFF9);
    }
  }

  // Display an error if a Firebase operation fails
  void showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Color(0xffA3382A),
      ),
    );
  }

  // CREATE: Add a new food item
  void addItem() async {
    // Open the form and wait for the returned information
    var result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFoodItemPage(),
      ),
    );

    // Stop if the user cancelled
    if (!mounted || result == null) return;

    try {
      // Create a new Firebase document with an automatic ID
      await items.add({
        'name': result['name'],
        'nameLower': result['name'].toLowerCase(),
        'quantity': result['quantity'],
        'quantityText': result['quantityText'],
        'unit': result['unit'],
        'category': result['category'],

        // Convert the selected date into Firebase Timestamp
        'expiryDate': Timestamp.fromDate(result['expiryDate']),

        'lowLevel': result['lowLevel'],
        'status': 'available',

        // Store the current server time
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'statusChangedAt': null,
      });

      if (!mounted) return;

      // Reset filters to display the new item
      setState(() {
        selectedCategory = 'All categories';
        selectedStatus = 'Available';
      });
    } catch (e) {
      showError('Could not add the food item.');
    }
  }

  // Edit an existing food item
  void editItem(Map<String, dynamic> item) async {
    // Pass the selected item to fill its existing information
    var result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFoodItemPage(item: item),
      ),
    );

    if (!mounted || result == null) return;

    try {
      // Update the selected document using its ID
      await items.doc(item['id']).update({
        'name': result['name'],
        'nameLower': result['name'].toLowerCase(),
        'quantity': result['quantity'],
        'quantityText': result['quantityText'],
        'unit': result['unit'],
        'category': result['category'],
        'expiryDate': Timestamp.fromDate(result['expiryDate']),
        'lowLevel': result['lowLevel'],
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // The original creation date and status remain unchanged
    } catch (e) {
      showError('Could not update the food item.');
    }
  }

  // DELETE: Confirm before removing a food item
  void deleteItem(Map<String, dynamic> item) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            'Delete entry?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xff183E2F),
            ),
          ),
          content: Text(
            'Are you sure you want to delete ${item['name']}?',
            style: TextStyle(fontSize: 17),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: Text(
                'Delete',
                style: TextStyle(color: Color(0xffA3382A)),
              ),
            ),
          ],
        );
      },
    );

    // Delete only when the user confirms
    if (confirm == true) {
      try {
        await items.doc(item['id']).delete();
      } catch (e) {
        showError('Could not delete the food item.');
      }
    }
  }

  // Change the status to consumed or wasted
  void changeStatus(Map<String, dynamic> item, String status) async {
    try {
      // Keep the document for food waste statistics
      await items.doc(item['id']).update({
        'status': status,
        'statusChangedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      showError('Could not change the item status.');
    }
  }

  // Decrease the quantity by one
  void useOne(Map<String, dynamic> item) async {
    try {
      final document = items.doc(item['id']);

      // NEW: Transaction reads and updates the latest quantity together
      await FirebaseFirestore.instance.runTransaction(
            (transaction) async {
          final snapshot = await transaction.get(document);

          if (!snapshot.exists) {
            throw Exception('Item does not exist');
          }

          final data = snapshot.data()!;

          if (data['status'] != 'available') return;

          // Example: 6 eggs become 5 eggs
          num quantity = data['quantity'];
          quantity = quantity - 1;

          // Prevent negative quantities
          if (quantity < 0) {
            quantity = 0;
          }

          // Remove unnecessary decimal places
          String number = quantity.toString();

          if (quantity == quantity.toInt()) {
            number = quantity.toInt().toString();
          }

          // Update both the numeric and displayed quantity
          Map<String, dynamic> changes = {
            'quantity': quantity,
            'quantityText': '$number ${data['unit']}'.trim(),
            'updatedAt': FieldValue.serverTimestamp(),
          };

          // Automatically mark the item as consumed when empty
          if (quantity == 0) {
            changes['status'] = 'consumed';
            changes['statusChangedAt'] = FieldValue.serverTimestamp();
          }

          transaction.update(document, changes);
        },
      );
    } catch (e) {
      showError('Could not decrease the quantity.');
    }
  }

  // Open Item Actions when pressing the three dots
  void openActions(Map<String, dynamic> item) async {
    int days = calculateDays(item['expiryDate']);

    // NEW: Display a menu from the bottom of the screen
    var result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Color(0xffF6F6EE),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      builder: (context) {
        return ItemActions(
          item: item,
          expiryText: expiryText(days),
          expiryColor: expiryColor(days),
        );
      },
    );

    if (!mounted) return;

    // Call the function matching the selected action
    if (result == 'edit') {
      editItem(item);
    } else if (result == 'use') {
      useOne(item);
    } else if (result == 'consumed') {
      changeStatus(item, 'consumed');
    } else if (result == 'wasted') {
      changeStatus(item, 'wasted');
    } else if (result == 'delete') {
      deleteItem(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xffF6F6EE),

      // Pantrio header
      appBar: AppBar(
        backgroundColor: Color(0xff183E2F),
        toolbarHeight: 75,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Color(0xffCFE69E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.eco_rounded,
                size: 29,
                color: Color(0xff183E2F),
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Pantrio',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),

      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Page heading
            Text(
              'Your kitchen',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.bold,
                color: Color(0xff183E2F),
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Keep track of what you have.',
              style: TextStyle(
                fontSize: 17,
                color: Color(0xff68766D),
              ),
            ),
            SizedBox(height: 20),

            // Add item button
            ElevatedButton(
              onPressed: () {
                addItem();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xff183E2F),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add),
                  SizedBox(width: 7),
                  Text(
                    'Add item',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),

            // Category and status dropdowns
            Row(
              children: [
                // Expanded gives both dropdowns equal width
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 13),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: Color(0xffE6E9DE)),
                    ),
                    child: DropdownButton<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      underline: SizedBox(),
                      icon: Icon(Icons.keyboard_arrow_down),
                      style: TextStyle(
                        fontFamily: 'Tinos',
                        fontSize: 16,
                        color: Color(0xff183E2F),
                      ),

                      // Convert the category list into dropdown options
                      items: categories.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),

                      onChanged: (String? value) {
                        setState(() {
                          selectedCategory = value!;
                        });
                      },
                    ),
                  ),
                ),
                SizedBox(width: 12),

                // Status dropdown
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 13),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: Color(0xffE6E9DE)),
                    ),
                    child: DropdownButton<String>(
                      value: selectedStatus,
                      isExpanded: true,
                      underline: SizedBox(),
                      icon: Icon(Icons.keyboard_arrow_down),
                      style: TextStyle(
                        fontFamily: 'Tinos',
                        fontSize: 16,
                        color: Color(0xff183E2F),
                      ),
                      items: statuses.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),

                      onChanged: (String? value) {
                        setState(() {
                          selectedStatus = value!;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),

            // READ: Retrieve food items from Firebase
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: itemStream,
                builder: (context, snapshot) {

                  // Check if Firebase returned an error
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Could not load food items.',
                        style: TextStyle(color: Color(0xffA3382A)),
                      ),
                    );
                  }

                  // Display loading indicator until data arrives
                  if (!snapshot.hasData) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: Color(0xff183E2F),
                      ),
                    );
                  }

                  var documents = snapshot.data!.docs;

                  // Store only the items matching both filters
                  List<Map<String, dynamic>> filteredItems = [];

                  for (int i = 0; i < documents.length; i++) {
                    Map<String, dynamic> item = documents[i].data();

                    // Save the document ID for editing and deleting
                    item['id'] = documents[i].id;

                    // Skip invalid expiration dates
                    if (item['expiryDate'] is! Timestamp) {
                      continue;
                    }

                    // Convert Firebase Timestamp to DateTime
                    item['expiryDate'] =
                        (item['expiryDate'] as Timestamp).toDate();

                    bool categoryMatch =
                        selectedCategory == 'All categories' ||
                            item['category'] == selectedCategory;

                    bool statusMatch =
                        selectedStatus == 'All' ||
                            item['status'] == selectedStatus.toLowerCase();

                    // Both conditions must be true
                    if (categoryMatch && statusMatch) {
                      filteredItems.add(item);
                    }
                  }

                  // Sort food by nearest expiration date
                  filteredItems.sort((a, b) {
                    DateTime first = a['expiryDate'];
                    DateTime second = b['expiryDate'];
                    return first.compareTo(second);
                  });

                  // Display a message when no items match
                  if (filteredItems.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.kitchen_outlined,
                            size: 65,
                            color: Color(0xff183E2F),
                          ),
                          SizedBox(height: 15),
                          Text(
                            'No items match',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                              color: Color(0xff183E2F),
                            ),
                          ),
                          SizedBox(height: 8),
                          Text('Try another category or status.'),

                          // Reset filters
                          TextButton(
                            onPressed: () {
                              setState(() {
                                selectedCategory = 'All categories';
                                selectedStatus = 'Available';
                              });
                            },
                            child: Text('Clear filters'),
                          ),
                        ],
                      ),
                    );
                  }

                  // Create a scrollable list of food cards
                  return ListView.builder(
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      var item = filteredItems[index];

                      // Determine the expiration message and color
                      int days = calculateDays(item['expiryDate']);
                      String label = expiryText(days);
                      Color labelColor = expiryColor(days);

                      // Display status for consumed and wasted items
                      if (item['status'] == 'consumed') {
                        label = 'Consumed';
                        labelColor = Color(0xffECDFF9);
                      } else if (item['status'] == 'wasted') {
                        label = 'Wasted';
                        labelColor = Color(0xffFEDACC);
                      }

                      // Food card design
                      return Container(
                        margin: EdgeInsets.only(bottom: 15),
                        padding: EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Color(0xffE6E9DE)),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x10000000),
                              blurRadius: 6,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // Display the first letter of the food
                            Container(
                              width: 55,
                              height: 55,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: categoryColor(item['category']),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                item['name'][0].toUpperCase(),
                                style: TextStyle(
                                  fontSize: 27,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xff183E2F),
                                ),
                              ),
                            ),
                            SizedBox(width: 14),

                            // Food name, quantity and expiration
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['name'],
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xff183E2F),
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    '${item['quantityText']} / ${item['category']}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: Color(0xff68766D),
                                    ),
                                  ),
                                  SizedBox(height: 7),

                                  // Expiration or status label
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: labelColor,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xff183E2F),
                                      ),
                                    ),
                                  ),

                                  // Show warning when quantity reaches the limit
                                  if (item['lowLevel'] != null &&
                                      item['quantity'] != null &&
                                      item['quantity'] <= item['lowLevel'] &&
                                      item['status'] == 'available')
                                    Padding(
                                      padding: EdgeInsets.only(top: 5),
                                      child: Text(
                                        'Running low',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xffA3382A),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),

                            // Open actions for the selected food
                            IconButton(
                              onPressed: () {
                                openActions(item);
                              },
                              icon: Icon(
                                Icons.more_vert,
                                color: Color(0xff183E2F),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}