import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'add_food_item.dart';
import 'item_actions.dart';
import 'search_filter_sort.dart';

// StatefulWidget because the displayed information can change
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

  // Listen to Firebase changes and update Kitchen automatically
  // late final creates the stream once when first needed
  late final itemStream = items.snapshots();

  // Store the colors used several times in this page
  final Color forest = Color(0xff183E2F);
  final Color cream = Color(0xffF6F6EE);
  final Color muted = Color(0xff68766D);

  // NEW: Used to reset search and filters after adding food
  int resetNumber = 0;

  // Calculate the number of days remaining before expiry
  int calculateDays(DateTime expiryDate) {
    DateTime now = DateTime.now();

    // Compare dates without hours and minutes
    DateTime today = DateTime.utc(now.year, now.month, now.day);
    DateTime expiry = DateTime.utc(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
    );

    // Return the difference between the dates in days
    return expiry.difference(today).inDays;
  }

  // Return a suitable expiry message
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

  // Change the label color depending on the expiry date
  Color expiryColor(int days) {
    if (days <= 1) {
      return Color(0xffFEDACC); // Expired, today or tomorrow
    } else if (days <= 3) {
      return Color(0xffFDE8A9); // Expiring soon
    } else {
      return Color(0xffD7ECDB); // More than 3 days remaining
    }
  }

  // Give each food category a different background color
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

  // Display an error message if a Firebase operation fails
  void showError(String message) {
    // mounted checks that the page is still open
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Color(0xffA3382A),
      ),
    );
  }

  // CREATE: Open the Add Food Item page
  void addItem() async {
    // Wait until the user saves the new food item
    var result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFoodItemPage(),
      ),
    );

    // Stop if the user cancelled or left the page
    if (!mounted || result == null) return;

    try {
      // Add a document with an automatically generated ID
      await items.add({
        'name': result['name'],
        'nameLower': result['name'].toLowerCase(),
        'quantity': result['quantity'],
        'quantityText': result['quantityText'],
        'unit': result['unit'],
        'category': result['category'],

        // Convert the Dart date into a Firebase Timestamp
        'expiryDate': Timestamp.fromDate(result['expiryDate']),
        'lowLevel': result['lowLevel'],
        'status': 'available',

        // Use Firebase server time
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'statusChangedAt': null,
      });

      if (!mounted) return;

      // NEW: Reset Member 3's widget so the new item appears
      setState(() {
        resetNumber++;
      });
    } catch (e) {
      showError('Could not add the food item.');
    }
  }

  // UPDATE: Open the same form with existing food information
  void editItem(Map<String, dynamic> item) async {
    var result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFoodItemPage(item: item),
      ),
    );

    if (!mounted || result == null) return;

    try {
      // Update the selected food using its Firebase document ID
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
    } catch (e) {
      showError('Could not update the food item.');
    }
  }

  // DELETE: Ask the user before deleting a food item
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
              color: forest,
            ),
          ),
          content: Text(
            'Are you sure you want to delete ${item['name']}?',
            style: TextStyle(fontSize: 17),
          ),
          actions: [
            // Return false if the user cancels
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: Text('Cancel'),
            ),

            // Return true if the user confirms deletion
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

    // Delete the document only after confirmation
    if (confirm == true) {
      try {
        await items.doc(item['id']).delete();
      } catch (e) {
        showError('Could not delete the food item.');
      }
    }
  }

  // Change the food status to consumed or wasted
  void changeStatus(Map<String, dynamic> item, String status) async {
    try {
      // Keep the document so Home can calculate statistics
      await items.doc(item['id']).update({
        'status': status,
        'statusChangedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      showError('Could not change the item status.');
    }
  }

  // Decrease the food quantity by one
  void useOne(Map<String, dynamic> item) async {
    try {
      final document = items.doc(item['id']);

      // A transaction reads and updates the latest Firebase data
      // This prevents incorrect quantities during simultaneous updates
      await FirebaseFirestore.instance.runTransaction(
            (transaction) async {
          final snapshot = await transaction.get(document);

          // Check that the food document still exists
          if (!snapshot.exists) {
            throw Exception('Item does not exist');
          }

          final data = snapshot.data()!;

          // Only available food can be used
          if (data['status'] != 'available') return;

          // Decrease the current quantity by one
          num quantity = data['quantity'];
          quantity = quantity - 1;

          // Prevent negative quantities
          if (quantity < 0) {
            quantity = 0;
          }

          // Display whole numbers without unnecessary decimals
          String number = quantity.toString();

          if (quantity == quantity.toInt()) {
            number = quantity.toInt().toString();
          }

          // Prepare the fields that need to be updated
          Map<String, dynamic> changes = {
            'quantity': quantity,
            'quantityText': '$number ${data['unit']}'.trim(),
            'updatedAt': FieldValue.serverTimestamp(),
          };

          // Mark the food as consumed when nothing remains
          if (quantity == 0) {
            changes['status'] = 'consumed';
            changes['statusChangedAt'] =
                FieldValue.serverTimestamp();
          }

          // Save all changes together
          transaction.update(document, changes);
        },
      );
    } catch (e) {
      showError('Could not decrease the quantity.');
    }
  }

  // Open the Item Actions bottom sheet
  void openActions(Map<String, dynamic> item) async {
    int days = calculateDays(item['expiryDate']);

    // Wait for the user to select an action
    var result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      builder: (context) {
        // Send the selected food information to Item Actions
        return ItemActions(
          item: item,
          expiryText: expiryText(days),
          expiryColor: expiryColor(days),
        );
      },
    );

    if (!mounted) return;

    // Perform the action selected by the user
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

  // NEW: Convert Firebase documents into a normal list of maps
  List<Map<String, dynamic>> getFoodItems(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    List<Map<String, dynamic>> foodItems = [];

    // Read each food document
    for (int i = 0; i < documents.length; i++) {
      Map<String, dynamic> item = documents[i].data();

      // Store the document ID for editing and deleting
      item['id'] = documents[i].id;

      // Skip documents with invalid expiry dates
      if (item['expiryDate'] is! Timestamp) {
        continue;
      }

      // Convert Firebase Timestamp into DateTime
      item['expiryDate'] =
          (item['expiryDate'] as Timestamp).toDate();

      // Add the food information to the list
      foodItems.add(item);
    }

    return foodItems;
  }

  // Display one food item inside a card
  Widget foodCard(Map<String, dynamic> item) {
    // Calculate the remaining days
    int days = calculateDays(item['expiryDate']);

    String label = expiryText(days);
    Color labelColor = expiryColor(days);

    // Display status instead of expiry for completed items
    if (item['status'] == 'consumed') {
      label = 'Consumed';
      labelColor = Color(0xffECDFF9);
    } else if (item['status'] == 'wasted') {
      label = 'Wasted';
      labelColor = Color(0xffFEDACC);
    }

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
          // Display the first letter of the food name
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
                color: forest,
              ),
            ),
          ),
          SizedBox(width: 14),

          // Display the food information
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Food name
                Text(
                  item['name'],
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: forest,
                  ),
                ),
                SizedBox(height: 3),

                // Food quantity and category
                Text(
                  '${item['quantityText']} / ${item['category']}',
                  style: TextStyle(
                    fontSize: 15,
                    color: muted,
                  ),
                ),
                SizedBox(height: 7),

                // Expiry date or status label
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
                      color: forest,
                    ),
                  ),
                ),

                // Display Running low when the quantity
                // reaches the low level entered by the user
                if (item['lowLevel'] != null &&
                    item['quantity'] != null &&
                    item['quantity'] <= item['lowLevel'] &&
                    item['status'] == 'available')
                  Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Text(
                      'Running low',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xffA3382A),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Open the selected food item's actions
          IconButton(
            onPressed: () {
              openActions(item);
            },
            icon: Icon(
              Icons.more_vert,
              color: forest,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,

      // Pantrio header
      appBar: AppBar(
        backgroundColor: forest,
        toolbarHeight: 75,
        title: Row(
          children: [
            // Pantrio leaf logo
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
                color: forest,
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

      // READ: Listen to the food items stored in Firebase
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: itemStream,
        builder: (context, snapshot) {
          // Display an error if Firebase fails to load
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Could not load food items.',
                style: TextStyle(color: Color(0xffA3382A)),
              ),
            );
          }

          // Wait until Firebase sends the data
          if (!snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(color: forest),
            );
          }

          // Convert Firebase documents into food items
          List<Map<String, dynamic>> foodItems =
          getFoodItems(snapshot.data!.docs);

          // Allow the entire Kitchen page to scroll
          return ListView(
            padding: EdgeInsets.all(20),
            children: [
              // Kitchen title
              Text(
                'Your kitchen',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: forest,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Keep track of what you have.',
                style: TextStyle(
                  fontSize: 17,
                  color: muted,
                ),
              ),
              SizedBox(height: 20),

              // Open the Add Food Item page
              Row(
                children: [
                  ElevatedButton(
                    onPressed: addItem,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: forest,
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
                ],
              ),
              SizedBox(height: 20),

              // NEW: Display Member 3's widget inside Kitchen
              SearchFilterSort(
                // Changing the key resets the widget after adding food
                key: ValueKey(resetNumber),

                // Send the food list retrieved from Firebase
                items: foodItems,

                // Send the function that creates each food card
                foodCard: foodCard,
              ),
              SizedBox(height: 15),
            ],
          );
        },
      ),
    );
  }
}
