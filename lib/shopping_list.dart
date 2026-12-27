import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({super.key});
// The recipe is received as a map
  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {

  // Controller used to read the grocery name
  TextEditingController itemController = TextEditingController();

  // Access the currently logged-in user's document
  final user = FirebaseFirestore.instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid);

  late final shoppingItems = user.collection('shoppingItems');

  // NEW: Display items according to their creation date
  late final shoppingStream =
  shoppingItems.orderBy('createdAt').snapshots();

  String errorMessage = '';
  bool isAdding = false;

  @override
  void dispose() {
    itemController.dispose();
    super.dispose();
  }

  // Display an error when a Firebase operation fails
  void showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Color(0xffA3382A),
      ),
    );
  }

  // CREATE: Add a new grocery item
  void addItem() async {
    String name = itemController.text.trim();

    // Prevent adding empty items
    if (name.isEmpty) {
      setState(() {
        errorMessage = 'Please enter a grocery item.';
      });
      return;
    }

    // Prevent adding the same input twice while saving
    if (isAdding) return;

    setState(() {
      isAdding = true;
      errorMessage = '';
    });

    try {
      await shoppingItems.add({
        'name': name,
        'isPurchased': false,

        // NEW: Store the current Firebase server time
        'createdAt': FieldValue.serverTimestamp(),
        'purchasedAt': null,
      });

      if (!mounted) return;
      itemController.clear();

    } catch (e) {
      showError('Could not add the item.');
    } finally {
      if (mounted) {
        setState(() {
          isAdding = false;
        });
      }
    }
  }

  //  Change the checkbox status
  void updateItem(String id, String name, bool purchased) async {
    try {
      await shoppingItems.doc(id).update({
        'isPurchased': purchased,
        'purchasedAt': purchased
            ? FieldValue.serverTimestamp()
            : null,
      });
    } catch (e) {
      showError('Could not update the item.');
    }
  }

  // DELETE: Remove the selected grocery item
  void deleteItem(String id) async {
    try {
      await shoppingItems.doc(id).delete();
    } catch (e) {
      showError('Could not delete the item.');
    }
  }

  // Reuse the same design for purchased and unpurchased items
  Widget shoppingRow(Map<String, dynamic> item) {
    bool purchased = item['isPurchased'] == true;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: purchased ? Colors.white : Color(0xffFEF1CE),
        borderRadius: BorderRadius.circular(16),
      ),

      child: ListTile(
        // Check or uncheck the item
        leading: Checkbox(
          value: purchased,
          activeColor: Color(0xff183E2F),
          onChanged: (value) {
            updateItem(item['id'], item['name'], value!);
          },
        ),

        title: Text(
          item['name'],
          style: TextStyle(
            fontSize: 19,
            color: Color(0xff183E2F),

            // Cross out purchased items
            decoration: purchased
                ? TextDecoration.lineThrough
                : TextDecoration.none,
          ),
        ),

        // Remove the selected item
        trailing: IconButton(
          icon: Icon(Icons.close, color: Color(0xff183E2F)),
          onPressed: () {
            deleteItem(item['id']);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xffF6F6EE),

      // Same header as Kitchen
      appBar: AppBar(
        automaticallyImplyLeading: false,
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
                color: Color(0xff183E2F),
                size: 29,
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

      // READ: Automatically display shopping items from Firebase
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: shoppingStream,
        builder: (context, snapshot) {

          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load shopping items.'),
            );
          }

          if (!snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(),
            );
          }

          var documents = snapshot.data!.docs;

          // Separate purchased and unpurchased items
          List<Map<String, dynamic>> toBuy = [];
          List<Map<String, dynamic>> purchased = [];

          for (int i = 0; i < documents.length; i++) {
            Map<String, dynamic> item = documents[i].data();

            // Save the document ID for updating and deleting
            item['id'] = documents[i].id;

            if (item['isPurchased'] == true) {
              purchased.add(item);
            } else {
              toBuy.add(item);
            }
          }

          // Calculate the purchased fraction
          double progress = 0;

          if (documents.isNotEmpty) {
            progress = purchased.length / documents.length;
          }

          return ListView(
            padding: EdgeInsets.all(20),
            children: [
              Text(
                'Shopping list',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: Color(0xff183E2F),
                ),
              ),
              SizedBox(height: 5),

              Text(
                '${purchased.length} of ${documents.length} purchased.',
                style: TextStyle(
                  fontSize: 17,
                  color: Color(0xff68766D),
                ),
              ),
              SizedBox(height: 15),

              // NEW: Displays shopping progress from 0 to 1
              LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: Color(0xff183E2F),
                backgroundColor: Color(0xffE6E9DE),
              ),
              SizedBox(height: 25),

              // Grocery input and Add button
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: itemController,
                      enabled: !isAdding,
                      style: TextStyle(fontSize: 17),
                      decoration: InputDecoration(
                        hintText: 'Grocery item',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),

                  ElevatedButton(
                    onPressed: isAdding ? null : addItem,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xff183E2F),
                      foregroundColor: Colors.white,
                      minimumSize: Size(85, 55),
                    ),
                    child: Text(
                      '+ Add',
                      style: TextStyle(fontSize: 17),
                    ),
                  ),
                ],
              ),

              // Display an error for empty input
              Text(
                errorMessage,
                style: TextStyle(color: Color(0xffA3382A)),
              ),
              SizedBox(height: 15),

              if (documents.isEmpty)
                Center(
                  child: Text('Your shopping list is empty.'),
                ),

              // Display items still needed
              if (toBuy.isNotEmpty)
                Text(
                  'TO BUY',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff183E2F),
                  ),
                ),

              SizedBox(height: 10),

              for (var item in toBuy)
                shoppingRow(item),

              SizedBox(height: 15),

              // Display purchased items
              if (purchased.isNotEmpty)
                Text(
                  'PURCHASED',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff183E2F),
                  ),
                ),

              SizedBox(height: 10),

              for (var item in purchased)
                shoppingRow(item),
            ],
          );
        },
      ),
    );
  }
}
