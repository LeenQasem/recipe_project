import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'recipe_detail.dart';

// StatefulWidget because recipe matches depend on Firebase data
class RecipeIdeasPage extends StatefulWidget {
  const RecipeIdeasPage({super.key});

  @override
  State<RecipeIdeasPage> createState() => _RecipeIdeasPageState();
}

class _RecipeIdeasPageState extends State<RecipeIdeasPage> {
  // Listen to the currently logged-in user's kitchen items
  final itemStream = FirebaseFirestore.instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid)
      .collection('items')
      .snapshots();

  // Listen to the recipes stored in Firebase
  final recipeStream = FirebaseFirestore.instance
      .collection('recipes')
      .snapshots();

  final Color forest = Color(0xff183E2F);
  final Color cream = Color(0xffF6F6EE);
  final Color muted = Color(0xff68766D);

  // NEW: Return the correct photo according to the recipe name
  String recipeImage(String title) {
    // Ignore uppercase, lowercase and unnecessary spaces
    String name = title.trim().toLowerCase();

    if (name == 'garden green bowls' ||
        name == 'garden bowls') {
      return 'assets/images/garden.jpg';
    } else if (name == 'creamy lemon pasta') {
      return 'assets/images/pasta.jpg';
    } else if (name == 'spinach feta omelette' ||
        name == 'spinach feta omelet') {
      return 'assets/images/omelette.jpg';
    } else {
      // Default photo for any additional recipes
      return 'assets/images/other.jpg';
    }
  }

  // Get food names that can be used in recipes
  List<String> availableIngredients(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    List<String> names = [];

    // Get today's date without hours and minutes
    DateTime now = DateTime.now();
    DateTime today = DateTime.utc(now.year, now.month, now.day);

    // Check every food item in the kitchen
    for (int i = 0; i < documents.length; i++) {
      Map<String, dynamic> item = documents[i].data();

      // Ignore consumed, wasted and empty items
      if (item['status'] != 'available' ||
          item['quantity'] is! num ||
          item['quantity'] <= 0) {
        continue;
      }

      // Ignore invalid expiry dates
      if (item['expiryDate'] is! Timestamp) {
        continue;
      }

      // Convert Firebase Timestamp into a Dart date
      DateTime date = (item['expiryDate'] as Timestamp).toDate();

      DateTime expiry = DateTime.utc(
        date.year,
        date.month,
        date.day,
      );

      // Include food that expires today or later
      if (!expiry.isBefore(today)) {
        // Use nameLower if available, otherwise use name
        String name = item['nameLower'] ?? item['name'] ?? '';

        if (name.trim().isNotEmpty) {
          names.add(name.trim().toLowerCase());
        }
      }
    }

    return names;
  }

  // Compare recipe ingredients with available kitchen items
  List<String> findMissing(
      List ingredients,
      List<String> kitchenNames,
      ) {
    List<String> missing = [];

    // Check every ingredient required by the recipe
    for (int i = 0; i < ingredients.length; i++) {
      String name;
      String key;

      // Firebase may store ingredients as maps
      // Example: {name: Spinach, key: spinach}
      if (ingredients[i] is Map) {
        name = ingredients[i]['name'] ?? '';
        key = ingredients[i]['key'] ?? name;
      } else {
        // Also support ingredients stored as normal strings
        name = ingredients[i].toString();
        key = name;
      }

      key = key.trim().toLowerCase();

      bool found = false;

      // Search for the ingredient in the kitchen
      for (int j = 0; j < kitchenNames.length; j++) {
        // Example: Baby spinach matches Spinach
        if (key.isNotEmpty &&
            (' ${kitchenNames[j]} ').contains(' $key ')) {
          found = true;

          // Stop searching when the ingredient is found
          break;
        }
      }

      // Add the ingredient if it was not found
      if (!found) {
        missing.add(name);
      }
    }

    return missing;
  }

  // Choose the recipe color according to the match percentage
  Color recipeColor(int percentage) {
    if (percentage == 100) {
      return Color(0xffD7ECDB); // All ingredients available
    } else if (percentage >= 75) {
      return Color(0xffFDE8A9); // Most ingredients available
    } else {
      return Color(0xffECDFF9); // Several ingredients missing
    }
  }

  // Display one recipe card
  Widget recipeCard(Map<String, dynamic> recipe) {
    // Retrieve the calculated recipe information
    int percentage = recipe['percentage'];
    List<String> missing = recipe['missing'];

    return Container(
      margin: EdgeInsets.only(bottom: 18),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: recipeColor(percentage),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // NEW: Display the recipe image with rounded corners
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              recipe['imagePath'],
              width: double.infinity,
              height: 165,

              // Fill the image area without stretching the photo
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(height: 15),

          // Recipe title
          Text(
            recipe['title'],
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: forest,
            ),
          ),
          SizedBox(height: 12),

          // Display the ingredient match percentage
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Text(
              '$percentage% match',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: forest,
              ),
            ),
          ),
          SizedBox(height: 15),

          // Display the match percentage visually
          // The progress bar accepts values between 0 and 1
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: Colors.white,
            color: forest,
            minHeight: 7,
          ),
          SizedBox(height: 15),

          // Display missing ingredients separated by commas
          Text(
            missing.isEmpty
                ? 'All ingredients available'
                : 'Missing: ${missing.join(', ')}',
            style: TextStyle(
              fontSize: 17,
              color: Color(0xff43584C),
            ),
          ),
          SizedBox(height: 8),

          // Open the selected Recipe Detail page
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  // Send the recipe information including its photo
                  builder: (context) => RecipeDetailPage(
                    recipe: recipe,
                  ),
                ),
              );
            },
            style: TextButton.styleFrom(
              foregroundColor: forest,
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
            child: Text(
              'View recipe  >',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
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
        // Show a back button when opened from Home
        automaticallyImplyLeading: true,
        iconTheme: IconThemeData(color: Colors.white),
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

      // First StreamBuilder listens to the kitchen items
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: itemStream,
        builder: (context, itemSnapshot) {
          if (itemSnapshot.hasError) {
            return Center(
              child: Text('Could not load kitchen items.'),
            );
          }

          // Wait for the kitchen data
          if (!itemSnapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(color: forest),
            );
          }

          // Get available and unexpired food names
          List<String> kitchenNames =
          availableIngredients(itemSnapshot.data!.docs);

          // Second StreamBuilder listens to the recipes
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: recipeStream,
            builder: (context, recipeSnapshot) {
              if (recipeSnapshot.hasError) {
                return Center(
                  child: Text('Could not load recipes.'),
                );
              }

              // Wait for the recipe data
              if (!recipeSnapshot.hasData) {
                return Center(
                  child: CircularProgressIndicator(color: forest),
                );
              }

              // Get the recipe documents from Firebase
              var documents = recipeSnapshot.data!.docs;

              List<Map<String, dynamic>> recipes = [];

              // Check each recipe
              for (int i = 0; i < documents.length; i++) {
                Map<String, dynamic> recipe = documents[i].data();

                // Skip incomplete recipes
                if (recipe['ingredients'] is! List ||
                    recipe['title'] is! String) {
                  continue;
                }

                List ingredients = recipe['ingredients'];

                // Avoid division by zero
                if (ingredients.isEmpty) {
                  continue;
                }

                // Find the missing ingredients
                List<String> missing =
                findMissing(ingredients, kitchenNames);

                // Calculate the number of available ingredients
                int available = ingredients.length - missing.length;

                // Calculate the match percentage
                int percentage =
                (available / ingredients.length * 100).round();

                // Store the calculated information locally
                recipe['missing'] = missing;
                recipe['percentage'] = percentage;

                // NEW: Select the photo according to the recipe name
                // This does not modify the Firebase document
                recipe['imagePath'] = recipeImage(recipe['title']);

                // Add the complete recipe to the list
                recipes.add(recipe);
              }

              // Sort recipes from highest to lowest match
              recipes.sort((a, b) {
                int first = a['percentage'];
                int second = b['percentage'];

                return second.compareTo(first);
              });

              return ListView(
                padding: EdgeInsets.all(20),
                children: [
                  Text(
                    'Recipe ideas',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: forest,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Ranked by available ingredients.',
                    style: TextStyle(
                      fontSize: 17,
                      color: muted,
                    ),
                  ),
                  SizedBox(height: 24),

                  // Display a message if there are no recipes
                  if (recipes.isEmpty)
                    Center(
                      child: Text(
                        'No recipes available.',
                        style: TextStyle(
                          fontSize: 18,
                          color: muted,
                        ),
                      ),
                    ),

                  // Display each recipe with its matching photo
                  for (int i = 0; i < recipes.length; i++)
                    recipeCard(recipes[i]),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
