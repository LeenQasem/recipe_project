import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'recipe_detail.dart';

class RecipeIdeasPage extends StatefulWidget {
  const RecipeIdeasPage({super.key});

  @override
  State<RecipeIdeasPage> createState() => _RecipeIdeasPageState();
}

class _RecipeIdeasPageState extends State<RecipeIdeasPage> {

  // Read the same inventory used in Kitchen
  final itemStream = FirebaseFirestore.instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid)
      .collection('items')
      .snapshots();

  // Read recipes from the shared Firebase collection
  final recipeStream = FirebaseFirestore.instance
      .collection('recipes')
      .snapshots();

  // Get the names of available food items
  List<String> availableIngredients(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    List<String> names = [];

    DateTime now = DateTime.now();
    DateTime today = DateTime.utc(now.year, now.month, now.day);

    for (int i = 0; i < documents.length; i++) {
      Map<String, dynamic> item = documents[i].data();

      // Skip consumed, wasted and empty items
      if (item['status'] != 'available' ||
          item['quantity'] is! num ||
          item['quantity'] <= 0) {
        continue;
      }

      // Check the expiration date
      if (item['expiryDate'] is! Timestamp) {
        continue;
      }

      DateTime date = (item['expiryDate'] as Timestamp).toDate();

      DateTime expiry = DateTime.utc(
        date.year,
        date.month,
        date.day,
      );

      // Only include food that has not expired
      if (!expiry.isBefore(today)) {
        String name = item['nameLower'] ?? item['name'] ?? '';

        if (name.trim().isNotEmpty) {
          names.add(name.trim().toLowerCase());
        }
      }
    }

    return names;
  }

  // Compare recipe ingredients with Kitchen items
  List<String> findMissing(
      List ingredients,
      List<String> kitchenNames,
      ) {
    List<String> missing = [];

    for (int i = 0; i < ingredients.length; i++) {
      String name;
      String key;

      // Firebase may store an ingredient as a map
      // Example: {name: Spinach, key: spinach}
      if (ingredients[i] is Map) {
        name = ingredients[i]['name'] ?? '';
        key = ingredients[i]['key'] ?? name;
      } else {
        // Also support a normal ingredient name
        name = ingredients[i].toString();
        key = name;
      }

      key = key.trim().toLowerCase();

      bool found = false;

      // Search for the ingredient in Kitchen
      for (int j = 0; j < kitchenNames.length; j++) {

        // Example: Baby spinach matches Spinach
        if (key.isNotEmpty &&
            (' ${kitchenNames[j]} ').contains(' $key ')) {
          found = true;
          break;
        }
      }

      if (!found) {
        missing.add(name);
      }
    }

    return missing;
  }

  // Determine recipe card color
  Color recipeColor(int percentage) {
    if (percentage == 100) {
      return Color(0xffD7ECDB);
    } else if (percentage >= 75) {
      return Color(0xffFDE8A9);
    } else {
      return Color(0xffECDFF9);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xffF6F6EE),

      // Same Pantrio header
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

      // First retrieve  the user's Kitchen items
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: itemStream,
        builder: (context, itemSnapshot) {

          if (itemSnapshot.hasError) {
            return Center(
              child: Text('Could not load kitchen items.'),
            );
          }

          if (!itemSnapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(),
            );
          }

          // Get the available ingredient names
          List<String> kitchenNames =
          availableIngredients(itemSnapshot.data!.docs);

          // NEW: Second StreamBuilder retrieves Firebase recipes
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: recipeStream,
            builder: (context, recipeSnapshot) {

              if (recipeSnapshot.hasError) {
                return Center(
                  child: Text('Could not load recipes.'),
                );
              }

              if (!recipeSnapshot.hasData) {
                return Center(
                  child: CircularProgressIndicator(),
                );
              }

              var documents = recipeSnapshot.data!.docs;

              // Store recipes and their calculated results
              List<Map<String, dynamic>> recipes = [];

              for (int i = 0; i < documents.length; i++) {
                Map<String, dynamic> recipe = documents[i].data();

                // Skip incomplete recipes
                if (recipe['ingredients'] is! List ||
                    recipe['title'] is! String) {
                  continue;
                }

                List ingredients = recipe['ingredients'];

                // Prevent division by zero
                if (ingredients.isEmpty) {
                  continue;
                }

                // Find the missing ingredients
                List<String> missing =
                findMissing(ingredients, kitchenNames);

                // Calculate the matching percentage
                int available = ingredients.length - missing.length;

                int percentage =
                (available / ingredients.length * 100).round();

                // Store calculated values locally inside the map
                recipe['missing'] = missing;
                recipe['percentage'] = percentage;

                recipes.add(recipe);
              }

              // Sort recipes from highest percentage to lowest
              recipes.sort((a, b) {
                int first = a['percentage'];
                int second = b['percentage'];

                return second.compareTo(first);
              });

              return Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recipe ideas',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff183E2F),
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Ranked by available ingredients.',
                      style: TextStyle(
                        fontSize: 17,
                        color: Color(0xff68766D),
                      ),
                    ),
                    SizedBox(height: 20),

                    // Display one card for each recipe
                    Expanded(
                      child: recipes.isEmpty
                          ? Center(
                        child: Text('No recipes available.'),
                      )
                          : ListView.builder(
                        itemCount: recipes.length,
                        itemBuilder: (context, index) {

                          var recipe = recipes[index];

                          int percentage = recipe['percentage'];
                          List<String> missing = recipe['missing'];

                          // Determine the progress bar color
                          Color barColor = Color(0xff183E2F);

                          if (percentage < 75) {
                            barColor = Color(0xff694988);
                          } else if (percentage < 100) {
                            barColor = Color(0xff88690F);
                          }

                          return Container(
                            margin: EdgeInsets.only(bottom: 15),
                            padding: EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: recipeColor(percentage),
                              borderRadius: BorderRadius.circular(22),
                            ),

                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  recipe['title'],
                                  style: TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xff183E2F),
                                  ),
                                ),
                                SizedBox(height: 12),

                                // Display the matching percentage
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                    BorderRadius.circular(25),
                                  ),
                                  child: Text(
                                    '$percentage% match',
                                    style: TextStyle(
                                      fontSize: 17,
                                      color: Color(0xff183E2F),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 12),

                                // NEW: Convert 75% into 0.75
                                LinearProgressIndicator(
                                  value: percentage / 100,
                                  minHeight: 7,
                                  color: barColor,
                                  backgroundColor: Colors.white,
                                ),
                                SizedBox(height: 12),

                                // Show missing ingredient names
                                Text(
                                  missing.isEmpty
                                      ? 'All ingredients available'
                                      : 'Missing: ${missing.join(', ')}',
                                  style: TextStyle(
                                    fontSize: 17,
                                    color: Color(0xff68766D),
                                  ),
                                ),

                                TextButton(
                                  onPressed: () {
                                    // Send the selected recipe map
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            RecipeDetailPage(
                                              recipe: recipe,
                                            ),
                                      ),
                                    );
                                  },

                                  child: Text(
                                    'View recipe  >',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xff183E2F),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
