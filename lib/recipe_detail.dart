import 'package:flutter/material.dart';

// StatelessWidget because this page only displays recipe information
class RecipeDetailPage extends StatelessWidget {
  // Receive the selected recipe from Recipe Ideas
  final Map<String, dynamic> recipe;

  const RecipeDetailPage({
    super.key,
    required this.recipe,
  });

  @override
  Widget build(BuildContext context) {
    // Retrieve the recipe information from the map
    List ingredients = recipe['ingredients'];
    List steps = recipe['steps'] is List ? recipe['steps'] : [];
    List<String> missing = recipe['missing'];

    int percentage = recipe['percentage'];
    String title = recipe['detailTitle'] ?? recipe['title'];

    // NEW: Receive the photo selected in Recipe Ideas
    String imagePath = recipe['imagePath'] ??
        'assets/images/other.jpg';

    // Store the ingredient names in a list
    List<String> ingredientNames = [];

    for (int i = 0; i < ingredients.length; i++) {
      // Get the name if Firebase stores ingredients as maps
      if (ingredients[i] is Map) {
        ingredientNames.add(ingredients[i]['name'] ?? '');
      } else {
        // Also support ingredients stored as normal strings
        ingredientNames.add(ingredients[i].toString());
      }
    }

    return Scaffold(
      backgroundColor: Color(0xffF6F6EE),

      // Pantrio header with a back button
      appBar: AppBar(
        backgroundColor: Color(0xff183E2F),
        toolbarHeight: 75,

        // Return to Recipe Ideas
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 22,
          ),
        ),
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

      // Allow scrolling through the recipe information
      body: ListView(
        padding: EdgeInsets.all(20),
        children: [
          // Recipe title
          Text(
            title,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.bold,
              color: Color(0xff183E2F),
            ),
          ),
          SizedBox(height: 5),

          // Display the cooking time and ingredient match
          Text(
            '${recipe['durationMinutes']} min / $percentage% ingredient match',
            style: TextStyle(
              fontSize: 17,
              color: Color(0xff68766D),
            ),
          ),
          SizedBox(height: 20),

          // NEW: Display the selected recipe photo
          // ClipRRect gives the image rounded corners
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              imagePath,
              height: 220,
              width: double.infinity,

              // Fill the available area without stretching the image
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(height: 25),

          // Ingredients card
          Container(
            padding: EdgeInsets.all(18),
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
                  'Ingredients',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff183E2F),
                  ),
                ),
                SizedBox(height: 15),

                // Display each ingredient and its availability
                for (String name in ingredientNames)
                  Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        // Display the ingredient name
                        Expanded(
                          child: Text(
                            name,
                            style: TextStyle(
                              fontSize: 18,
                              color: Color(0xff183E2F),
                            ),
                          ),
                        ),

                        // Change the label color depending on availability
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: missing.contains(name)
                                ? Color(0xffFEDACC)
                                : Color(0xffD7ECDB),
                            borderRadius: BorderRadius.circular(20),
                          ),

                          // Check whether the ingredient is missing
                          child: Text(
                            missing.contains(name)
                                ? 'Missing'
                                : 'Available',
                            style: TextStyle(
                              fontSize: 15,
                              color: Color(0xff183E2F),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 25),

          // Preparation section
          Text(
            'Preparation',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xff183E2F),
            ),
          ),
          SizedBox(height: 15),

          // Display the preparation steps in order
          for (int i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Start numbering from 1 instead of 0
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Color(0xffCFE69E),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xff183E2F),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),

                  // Display the current preparation step
                  Expanded(
                    child: Text(
                      steps[i].toString(),
                      style: TextStyle(
                        fontSize: 18,
                        color: Color(0xff68766D),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Display a message if no preparation steps exist
          if (steps.isEmpty)
            Text(
              'No preparation steps available.',
              style: TextStyle(
                fontSize: 17,
                color: Color(0xff68766D),
              ),
            ),
          SizedBox(height: 25),

          // Return to Recipe Ideas
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xff183E2F),
              foregroundColor: Colors.white,
              minimumSize: Size(double.infinity, 55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: Text(
              'Back to recipes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(height: 20),
        ],
      ),
    );
  }
}
