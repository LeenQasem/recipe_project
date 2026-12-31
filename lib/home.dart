import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_food_item.dart';
import 'recipe_ideas.dart';

// StatefulWidget because the displayed information can change
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Access the currently logged-in user's document
  final user = FirebaseFirestore.instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid);

  // Listen to changes in the user information and kitchen items
  late final userStream = user.snapshots();
  late final itemsStream = user.collection('items').snapshots();

  // Store the colors used several times in this page
  final Color forest = Color(0xff183E2F);
  final Color cream = Color(0xffF6F6EE);
  final Color muted = Color(0xff68766D);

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

    return expiry.difference(today).inDays;
  }

  // Return a suitable expiry message
  String expiryMessage(int days) {
    if (days < 0) {
      return 'Expired';
    } else if (days == 0) {
      return 'Today';
    } else if (days == 1) {
      return 'Tomorrow';
    } else {
      return 'In $days days';
    }
  }
  // Open Add Food Item page
  void addItem() async {
    var result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFoodItemPage(),
      ),
    );

    // Stop if the user cancelled or left the page
    if (!mounted || result == null) return;

    try {
      // Save the food using the same Firebase fields as Kitchen
      await user.collection('items').add({
        'name': result['name'],
        'nameLower': result['name'].toLowerCase(),
        'quantity': result['quantity'],
        'quantityText': result['quantityText'],
        'unit': result['unit'],
        'category': result['category'],
        'expiryDate': Timestamp.fromDate(result['expiryDate']),
        'lowLevel': result['lowLevel'],
        'status': 'available',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'statusChangedAt': null,
      });

      if (!mounted) return;

      // Confirm that the food was added successfully
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Food item added successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not add the food item'),
        ),
      );
    }
  }

  // Reuse the same design for the four statistics cards
  // Display a statistics card with its number, title and icon
  Widget statisticsCard(String title, int number, Color color, IconData icon, Color iconColor,) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Display the number and icon beside each other
            Row(
              children: [
                // Display the number calculated from Firebase
                Expanded(
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: forest,
                    ),
                  ),
                ),

                // NEW: Display the icon inside a transparent white circle
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Color(0xB3FFFFFF),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 25,
                    color: iconColor,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),

            // Display the statistics card title
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: forest,
              ),
            ),
          ],
        ),
      ),
    );
  }
  // Display one food item that needs to be used soon
  Widget expiryCard(Map<String, dynamic> item) {
    int days = item['days'];
    String name = item['name'];

    return Container(
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Color(0xffE6E9DE)),
      ),
      child: Row(
        children: [
          // Display the first letter of the food name
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color(0xffD7ECDB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: forest,
              ),
            ),
          ),
          SizedBox(width: 12),

          // Expanded gives the food name the remaining space
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: forest,
              ),
            ),
          ),
          SizedBox(width: 8),

          // Display expired items in red
          Text(
            expiryMessage(days),
            style: TextStyle(
              fontSize: 16,
              color: days < 0
                  ? Color(0xffA3382A)
                  : Color(0xff946214),
            ),
          ),
        ],
      ),
    );
  }

  // NEW: Display the recipe suggestion with a photo beside the text
  Widget recipeSuggestion() {
    return Container(
      decoration: BoxDecoration(
        color: Color(0xffCFE69E),
        borderRadius: BorderRadius.circular(22),
      ),

      // Clip the image to match the rounded container corners
      clipBehavior: Clip.antiAlias,

      // IntrinsicHeight makes the image match the text section height
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left side contains the text and button
            Expanded(
              flex: 5,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'THE FRESH EDIT',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: forest,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Cook with what you have.',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: forest,
                      ),
                    ),
                    SizedBox(height: 15),

                    // Open Member 4's Recipe Ideas page
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RecipeIdeasPage(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: forest,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        'Explore recipes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // NEW: Right side displays the Home photo
            Expanded(
              flex: 3,
              child: Image.asset(
                'assets/images/home.jpg',

                // Fill the available space without stretching the image
                fit: BoxFit.cover,

                // Keep the avocado and vegetables visible
                alignment: Alignment.centerRight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        automaticallyImplyLeading: false,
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
                color: forest,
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

      // Listen to the food items stored in Firebase
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: itemsStream,
        builder: (context, snapshot) {
          // Display an error if Firebase fails to load
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load kitchen items'),
            );
          }

          // Display a loading circle until the data arrives
          if (!snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(color: forest),
            );
          }

          // Get all food documents
          var documents = snapshot.data!.docs;

          // Start each counter from zero
          int available = 0;
          int consumed = 0;
          int wasted = 0;

          // Store expired items and items due within 3 days
          List<Map<String, dynamic>> dueItems = [];

          // Check every food item
          for (int i = 0; i < documents.length; i++) {
            Map<String, dynamic> item = documents[i].data();

            if (item['status'] == 'available') {
              // Ignore empty food items
              if (item['quantity'] is! num ||
                  item['quantity'] <= 0) {
                continue;
              }

              available++;

              // Convert the Firebase Timestamp into DateTime
              if (item['expiryDate'] is Timestamp) {
                DateTime date = item['expiryDate'].toDate();
                int days = calculateDays(date);

                // Include expired items and items due within 3 days
                if (days <= 3) {
                  dueItems.add({
                    'name': item['name'] ?? 'Food item',
                    'days': days,
                  });
                }
              }
            } else if (item['status'] == 'consumed') {
              consumed++;
            } else if (item['status'] == 'wasted') {
              wasted++;
            }
          }

          // Sort the earliest expiry date first
          dueItems.sort((a, b) {
            int first = a['days'];
            int second = b['days'];

            return first.compareTo(second);
          });

          // Calculate the percentage of wasted food entries
          int total = consumed + wasted;
          int wastePercentage = 0;

          // Avoid division by zero
          if (total > 0) {
            wastePercentage = (wasted / total * 100).round();
          }

          return ListView(
            padding: EdgeInsets.all(20),
            children: [
              // Retrieve the user's name from Firebase
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: userStream,
                builder: (context, userSnapshot) {
                  String name = '';

                  if (userSnapshot.hasData) {
                    var data = userSnapshot.data!.data();

                    if (data != null &&
                        data['displayName'] is String) {
                      name = data['displayName'].trim();

                      // Display only the first name
                      name = name.split(' ').first;
                    }
                  }

                  return Text(
                    name.isEmpty ? 'Hello!' : 'Hello, $name',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: forest,
                    ),
                  );
                },
              ),
              SizedBox(height: 5),
              Text(
                'See what needs using next.',
                style: TextStyle(
                  fontSize: 17,
                  color: muted,
                ),
              ),
              SizedBox(height: 20),

              // Open the Add Food Item page
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: addItem,
                    icon: Icon(Icons.add),
                    label: Text(
                      'Add item',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: forest,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 13,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 22),

              // NEW: Recipe suggestion card with the Home photo
              recipeSuggestion(),
              SizedBox(height: 25),

              // Display the kitchen statistics
              Text(
                'Kitchen at a glance',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: forest,
                ),
              ),
              SizedBox(height: 15),

              // First row of statistics
              Row(
                children: [
                  // Available food items
                  statisticsCard(
                    'In kitchen',
                    available,
                    Color(0xffD7ECDB),
                    Icons.kitchen_outlined,
                    Color(0xff286044),
                  ),
                  SizedBox(width: 12),

                  // Expired food and food expiring soon
                  statisticsCard(
                    'Due / expired',
                    dueItems.length,
                    Color(0xffFDE8A9),
                    Icons.access_time_rounded,
                    Color(0xff946214),
                  ),
                ],
              ),
              SizedBox(height: 12),

            // Second row of statistics
              Row(
                children: [
                  // Food that has been consumed
                  statisticsCard(
                    'Consumed',
                    consumed,
                    Color(0xffECDFF9),
                    Icons.check_circle_outline_rounded,
                    Color(0xff76519B),
                  ),
                  SizedBox(width: 12),

                  // Food that has been wasted
                  statisticsCard(
                    'Wasted',
                    wasted,
                    Color(0xffFEDACC),
                    Icons.delete_outline_rounded,
                    Color(0xffB44C36),
                  ),
                ],
              ),
              SizedBox(height: 25),
              // Display the items that need to be used first
              Text(
                'Use these first',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: forest,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Due within 3 days or expired',
                style: TextStyle(
                  fontSize: 17,
                  color: muted,
                ),
              ),
              SizedBox(height: 15),

              // Display a message when there are no items due soon
              if (dueItems.isEmpty)
                Text(
                  'No items expiring soon.',
                  style: TextStyle(
                    fontSize: 17,
                    color: muted,
                  ),
                ),

              // Display each food item
              for (int i = 0; i < dueItems.length; i++)
                expiryCard(dueItems[i]),

              SizedBox(height: 25),

              // Display the waste percentage
              Container(
                padding: EdgeInsets.all(20),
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
                    Text(
                      'Waste snapshot',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: forest,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      '$wastePercentage% wasted',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: forest,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      '$consumed consumed / $wasted wasted',
                      style: TextStyle(
                        fontSize: 17,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}
