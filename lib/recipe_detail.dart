import 'package:flutter/material.dart';

class Recipe {
  final String title;
  final String detailTitle;
  final int durationMinutes;
  final List<String> ingredients;
  final List<String> steps;
  final String? imagePath;

  const Recipe({
    required this.title,
    required this.detailTitle,
    required this.durationMinutes,
    required this.ingredients,
    required this.steps,
    this.imagePath,
  });
}

class RecipeDetailPage extends StatelessWidget {
  final Recipe recipe;
  final int matchPercentage;
  final List<String> missingIngredients;
  final VoidCallback? onProfilePressed;

  const RecipeDetailPage({
    super.key,
    required this.recipe,
    required this.matchPercentage,
    required this.missingIngredients,
    this.onProfilePressed,
  });

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xff183E2F);
    const cream = Color(0xffF6F6EE);
    const muted = Color(0xff68766D);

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
                color: const Color(0xffCFE69E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('P',
                  style: TextStyle(
                      color: forest, fontSize: 29, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 10),
            const Text('Pantrio',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: onProfilePressed,
            child: const Text('Profile',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            recipe.detailTitle,
            style: const TextStyle(
                fontSize: 34, fontWeight: FontWeight.bold, color: forest),
          ),
          const SizedBox(height: 5),
          Text(
            '${recipe.durationMinutes} min / $matchPercentage% ingredient match',
            style: const TextStyle(fontSize: 17, color: muted),
          ),
          if (recipe.imagePath != null) ...[
            const SizedBox(height: 24),
            Image.asset(
              recipe.imagePath!,
              height: 155,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox.shrink();
              },
            ),
          ],
          const SizedBox(height: 20),
          const Text('Ingredients',
              style: TextStyle(
                fontSize: 28, fontWeight: FontWeight.bold, color: forest,
              )),
          const SizedBox(height: 8),
          for (String ingredient in recipe.ingredients)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                '$ingredient - ${missingIngredients.contains(ingredient) ? 'missing' : 'available'}',
                style: TextStyle(
                  fontSize: 18,
                  color: missingIngredients.contains(ingredient)
                      ? const Color(0xffA3382A)
                      : muted,
                ),
              ),
            ),
          const SizedBox(height: 18),
          const Text('Preparation',
              style: TextStyle(
                fontSize: 28, fontWeight: FontWeight.bold, color: forest,
              )),
          const SizedBox(height: 8),
          for (int i = 0; i < recipe.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text('${i + 1}. ${recipe.steps[i]}',
                  style: const TextStyle(fontSize: 18, color: muted)),
            ),
          const SizedBox(height: 32),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: forest,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
              shape: const StadiumBorder(),
            ),
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Back to recipes', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}
