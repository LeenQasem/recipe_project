import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'recipe_detail.dart';

class RecipeIdeasPage extends StatefulWidget {
  const RecipeIdeasPage({
    super.key,
    this.onTabSelected,
    this.onProfilePressed,
    this.previewIngredients,
  });

  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onProfilePressed;
  // Use sample kitchen items only when running the separate preview.
  final List<String>? previewIngredients;

  @override
  State<RecipeIdeasPage> createState() => _RecipeIdeasPageState();
}

class _RecipeIdeasPageState extends State<RecipeIdeasPage> {
  final Color forest = const Color(0xff183E2F);
  final Color cream = const Color(0xffF6F6EE);
  final Color lime = const Color(0xffCFE69E);
  Stream<QuerySnapshot<Map<String, dynamic>>>? itemStream;

  final List<Recipe> recipes = const [
    Recipe(
      title: 'Garden green bowls',
      detailTitle: 'Garden bowls',
      durationMinutes: 15,
      ingredients: ['Spinach', 'Avocado', 'Cherry tomatoes'],
      steps: [
        'Wash and chop vegetables.',
        'Slice avocado.',
        'Combine and serve.',
      ],
      imagePath: 'assets/garden_bowls.jpg',
    ),
    Recipe(
      title: 'Creamy lemon pasta',
      detailTitle: 'Creamy lemon pasta',
      durationMinutes: 25,
      ingredients: ['Pasta', 'Lemon', 'Greek yogurt', 'Garlic'],
      steps: [
        'Cook the pasta according to the package instructions.',
        'Mix lemon, Greek yogurt and minced garlic.',
        'Toss the cooked pasta with the sauce and serve.',
      ],
    ),
    Recipe(
      title: 'Spinach feta omelette',
      detailTitle: 'Spinach feta omelette',
      durationMinutes: 15,
      ingredients: ['Spinach', 'Eggs', 'Feta'],
      steps: [
        'Wash the spinach and beat the eggs.',
        'Cook the spinach, then add the eggs and feta.',
        'Cook until the eggs are fully set, fold and serve.',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.previewIngredients == null) {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        itemStream = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('items')
            .snapshots();
      }
    }
  }

  // Read only available food that has not expired.
  List<String> availableIngredients(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents) {
    List<String> names = [];
    DateTime now = DateTime.now();
    DateTime today = DateTime.utc(now.year, now.month, now.day);
    for (var document in documents) {
      Map<String, dynamic> item = document.data();
      if (item['status'] != 'available' || item['expiryDate'] is! Timestamp) {
        continue;
      }
      DateTime date = (item['expiryDate'] as Timestamp).toDate();
      DateTime expiry = DateTime.utc(date.year, date.month, date.day);
      if (expiry.isBefore(today)) continue;
      if (item['name'] is String) {
        names.add(item['name'] as String);
      }
    }
    return names;
  }

  // Compare normalized names, including a phrase such as "baby spinach".
  String normalize(String name) {
    return name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  List<String> findMissing(Recipe recipe, List<String> kitchenNames) {
    List<String> missing = [];
    for (String ingredient in recipe.ingredients) {
      bool found = false;
      for (String name in kitchenNames) {
        if ((' ${normalize(name)} ').contains(' ${normalize(ingredient)} ')) {
          found = true;
          break;
        }
      }
      if (!found) missing.add(ingredient);
    }
    return missing;
  }

  int matchPercent(Recipe recipe, List<String> missing) {
    if (recipe.ingredients.isEmpty) return 0;
    int matched = recipe.ingredients.length - missing.length;
    return (matched / recipe.ingredients.length * 100).round();
  }

  Widget recipeCard(Recipe recipe, List<String> kitchenNames) {
    List<String> missing = findMissing(recipe, kitchenNames);
    int percentage = matchPercent(recipe, missing);
    Color background;
    if (percentage == 100) {
      background = const Color(0xffD7ECDB);
    } else if (percentage >= 75) {
      background = const Color(0xffFDE8A9);
    } else {
      background = const Color(0xffECDFF9);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(recipe.title,
              style: TextStyle(
                color: forest, fontSize: 25, fontWeight: FontWeight.bold,
              )),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Text('$percentage% match',
                style: TextStyle(fontSize: 17, color: forest)),
          ),
          const SizedBox(height: 8),
          Text(
            missing.isEmpty
                ? 'All ingredients available'
                : 'Missing: ${missing.join(', ')}',
            style: const TextStyle(fontSize: 17, color: Color(0xff68766D)),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: forest,
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RecipeDetailPage(
                    recipe: recipe,
                    matchPercentage: percentage,
                    missingIngredients: missing,
                    onProfilePressed: widget.onProfilePressed,
                  ),
                ),
              );
            },
            child: const Text('View recipe  >',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget recipeList(List<String> kitchenNames) {
    List<Recipe> ranked = List<Recipe>.from(recipes);
    ranked.sort((a, b) {
      return matchPercent(b, findMissing(b, kitchenNames))
          .compareTo(matchPercent(a, findMissing(a, kitchenNames)));
    });

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Recipe ideas',
            style: TextStyle(
              fontSize: 34, fontWeight: FontWeight.bold, color: forest,
            )),
        const SizedBox(height: 5),
        const Text('Ranked by available ingredients.',
            style: TextStyle(fontSize: 17, color: Color(0xff68766D))),
        const SizedBox(height: 24),
        for (Recipe recipe in ranked) recipeCard(recipe, kitchenNames),
      ],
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
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: lime,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('P',
                  style: TextStyle(
                    fontSize: 29, fontWeight: FontWeight.bold, color: forest,
                  )),
            ),
            const SizedBox(width: 10),
            const Text('Pantrio',
                style: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white,
                )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: widget.onProfilePressed,
            child: const Text('Profile',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: widget.previewIngredients != null
          ? recipeList(widget.previewIngredients!)
          : itemStream == null
              ? const Center(child: Text('Please sign in to see recipe ideas.'))
              : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: itemStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(child: Text('Could not load kitchen items.'));
                    }
                    if (!snapshot.hasData) {
                      return Center(child: CircularProgressIndicator(color: forest));
                    }
                    return recipeList(availableIngredients(snapshot.data!.docs));
                  },
                ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              navigationItem('Home', 0),
              navigationItem('Kitchen', 1),
              navigationItem('Shopping', 2),
              navigationItem('Recipes', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget navigationItem(String label, int index) {
    return Expanded(
      child: TextButton(
        onPressed: index == 3 || widget.onTabSelected == null
            ? null
            : () => widget.onTabSelected!(index),
        style: TextButton.styleFrom(
          backgroundColor: index == 3 ? lime : Colors.transparent,
          foregroundColor: forest,
          disabledForegroundColor: forest,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
          shape: const StadiumBorder(),
        ),
        child: Text(label, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}
