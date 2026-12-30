import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'add_food_item.dart';
import 'item_actions.dart';

// StatefulWidget because food items, search and filters can change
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

  //  Search, filter and sort variables
  String selectedCategory = 'All categories';
  String selectedStatus = 'Available';
  String selectedSort = 'Expiry date';
  String searchText = '';

  // Control the search field
  TextEditingController searchController = TextEditingController();

  // Filters are hidden when Kitchen opens
  bool showFilters = false;

  // Categories match the Add Food Item page
  List<String> categories = [
    'All categories',
    'Produce',
    'Dairy',
    'Protein',
    'Grains',
    'Pantry',
    'Frozen',
    'Drinks',
    'Other',
  ];

  // Available food statuses
  List<String> statuses = [
    'Available',
    'Consumed',
    'Wasted',
    'All',
  ];

  // Available sorting methods
  List<String> sortingOptions = [
    'Expiry date',
    'Name',
  ];

  @override
  void dispose() {
    // Release the search controller when leaving the page
    searchController.dispose();
    super.dispose();
  }

  // Calculate how many days remain before expiry
  int calculateDays(DateTime expiryDate) {
    DateTime now = DateTime.now();

    // Compare dates without hours and minutes
    DateTime today = DateTime.utc(now.year, now.month, now.day);
    DateTime expiry = DateTime.utc(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
    );

    // Return the difference between the two dates in days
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

  //  Open the Add Food Item page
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
      // Add a new document with an automatically generated ID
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

      // Reset search and filters so the new food appears
      clearFilters();
    } catch (e) {
      showError('Could not add the food item.');
    }
  }

  // Open the same form with existing food information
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

  //  Clear only the search when pressing X
  void clearSearch() {
    searchController.clear();

    setState(() {
      searchText = '';
    });
  }

  // Reset filters without changing the search
  void resetFilters() {
    setState(() {
      selectedCategory = 'All categories';
      selectedStatus = 'Available';
      selectedSort = 'Expiry date';
    });
  }

  // Reset everything after adding food or clearing all results
  void clearFilters() {
    searchController.clear();

    setState(() {
      selectedCategory = 'All categories';
      selectedStatus = 'Available';
      selectedSort = 'Expiry date';
      searchText = '';
      showFilters = false;
    });
  }

  // Reuse the same dropdown design three times
  // title is the label displayed above the dropdown
  // options contains the available choices
  // selectedValue is the currently selected option
  Widget filterDropdown(
      String title,
      List<String> options,
      String selectedValue,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            color: muted,
          ),
        ),
        SizedBox(height: 5),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: cream,
            borderRadius: BorderRadius.circular(15),
          ),
          child: DropdownButton<String>(
            value: selectedValue,
            isExpanded: true,
            underline: SizedBox(),
            icon: Icon(
              Icons.keyboard_arrow_down,
              color: forest,
            ),
            style: TextStyle(
              fontFamily: 'Tinos',
              fontSize: 16,
              color: forest,
            ),

            // Create a dropdown item for each option
            items: [
              for (String option in options)
                DropdownMenuItem<String>(
                  value: option,
                  child: Text(
                    option,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],

            // Update the correct variable depending on the dropdown
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  if (title == 'Category') {
                    selectedCategory = value;
                  } else if (title == 'Status') {
                    selectedStatus = value;
                  } else if (title == 'Sort by') {
                    selectedSort = value;
                  }
                });
              }
            },
          ),
        ),
      ],
    );
  }

  // Search, filter and sort inside Kitchen
  Widget searchAndFilter() {
    return Column(
      children: [
        Row(
          children: [
            // Search field takes the remaining width
            Expanded(
              child: TextField(
                controller: searchController,
                style: TextStyle(
                  fontSize: 17,
                  color: forest,
                ),
                decoration: InputDecoration(
                  hintText: 'Search food items...',
                  hintStyle: TextStyle(
                    fontSize: 16,
                    color: muted,
                  ),
                  filled: true,
                  fillColor: Colors.white,

                  // Search icon on the left
                  prefixIcon: Icon(
                    Icons.search,
                    color: forest,
                  ),

                  // Show X only when the search contains text
                  suffixIcon: searchText.isEmpty
                      ? null
                      : IconButton(
                    onPressed: clearSearch,
                    icon: Icon(
                      Icons.close,
                      color: forest,
                    ),
                  ),

                  // Normal search field border
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(
                      color: Color(0xffE6E9DE),
                    ),
                  ),

                  // Change the border color while typing
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(color: forest),
                  ),
                ),

                // Update the displayed food whenever the user types
                onChanged: (value) {
                  setState(() {
                    searchText = value;
                  });
                },
              ),
            ),
            SizedBox(width: 10),

            // Show or hide the filtering options
            ElevatedButton(
              onPressed: () {
                // Close the keyboard when pressing the filter button
                FocusScope.of(context).unfocus();

                setState(() {
                  // Reverse the boolean value
                  showFilters = !showFilters;
                });
              },
              style: ElevatedButton.styleFrom(
                // Change the button color when filters are visible
                backgroundColor: showFilters
                    ? Color(0xffCFE69E)
                    : forest,
                foregroundColor: showFilters
                    ? forest
                    : Colors.white,
                minimumSize: Size(55, 52),
                padding: EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: Icon(Icons.tune),
            ),
          ],
        ),
        SizedBox(height: 15),

        // Show the filter container only when requested
        if (showFilters)
          Container(
            margin: EdgeInsets.only(bottom: 15),
            padding: EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Color(0xffE6E9DE),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Filter title and Reset button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filter and sort',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: forest,
                      ),
                    ),
                    TextButton(
                      onPressed: resetFilters,
                      child: Text(
                        'Reset',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: forest,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 5),

                // Display Category and Status beside each other
                Row(
                  children: [
                    Expanded(
                      child: filterDropdown(
                        'Category',
                        categories,
                        selectedCategory,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: filterDropdown(
                        'Status',
                        statuses,
                        selectedStatus,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 15),

                // Display the sorting dropdown
                filterDropdown(
                  'Sort by',
                  sortingOptions,
                  selectedSort,
                ),
              ],
            ),
          ),
      ],
    );
  }

  //  Filter, search and sort the Firebase food items
  List<Map<String, dynamic>> filterItems(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    // Store the food items matching all conditions
    List<Map<String, dynamic>> filteredItems = [];

    // Check every food document
    for (int i = 0; i < documents.length; i++) {
      Map<String, dynamic> item = documents[i].data();

      // Keep the document ID for editing and deleting
      item['id'] = documents[i].id;

      // Skip items with an invalid expiry date
      if (item['expiryDate'] is! Timestamp) {
        continue;
      }

      // Convert Firebase Timestamp into DateTime
      item['expiryDate'] =
          (item['expiryDate'] as Timestamp).toDate();

      // Check whether the category matches
      bool categoryMatch =
          selectedCategory == 'All categories' ||
              item['category'] == selectedCategory;

      // Firebase stores the status in lowercase
      bool statusMatch =
          selectedStatus == 'All' ||
              item['status'] == selectedStatus.toLowerCase();

      // Convert the food name to lowercase
      String name = item['name'].toString().toLowerCase();

      // Check whether the food name contains the search text
      // An empty search matches every food name
      bool searchMatch =
      name.contains(searchText.trim().toLowerCase());

      // Add the food only if all three conditions are true
      if (categoryMatch && statusMatch && searchMatch) {
        filteredItems.add(item);
      }
    }

    // Sort according to the selected method
    if (selectedSort == 'Name') {
      // Sort alphabetically from A to Z
      filteredItems.sort((a, b) {
        String first = a['name'].toString().toLowerCase();
        String second = b['name'].toString().toLowerCase();

        // compareTo compares the two names
        return first.compareTo(second);
      });
    } else {
      // Sort the earliest expiry date first
      filteredItems.sort((a, b) {
        DateTime first = a['expiryDate'];
        DateTime second = b['expiryDate'];

        return first.compareTo(second);
      });
    }

    return filteredItems;
  }

  //  Display one food item inside a card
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
        border: Border.all(
          color: Color(0xffE6E9DE),
        ),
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

          // Display a loading circle until the data arrives
          if (!snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(color: forest),
            );
          }

          // Get all food documents from Firebase
          var documents = snapshot.data!.docs;

          // Apply search, filtering and sorting
          List<Map<String, dynamic>> filteredItems =
          filterItems(documents);

          // Allow the entire Kitchen page to scroll
          // This helps avoid overflow when filters or keyboard appear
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

              // Display search, filter and sort inside Kitchen
              searchAndFilter(),

              // Display a message if no food items match
              if (filteredItems.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 45),
                  child: Column(
                    children: [
                      Icon(
                        Icons.kitchen_outlined,
                        size: 65,
                        color: forest,
                      ),
                      SizedBox(height: 15),
                      Text(
                        'No items match',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: forest,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Try another search or filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: muted,
                        ),
                      ),

                      // Clear search and reset all filters
                      TextButton(
                        onPressed: clearFilters,
                        child: Text(
                          'Clear filters',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: forest,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Display a card for every matching food item
              for (int i = 0; i < filteredItems.length; i++)
                foodCard(filteredItems[i]),

              SizedBox(height: 15),
            ],
          );
        },
      ),
    );
  }
}
