import 'package:flutter/material.dart';
import 'home.dart';
import 'kitchen.dart';
import 'shopping_list.dart';
import 'recipe_ideas.dart';

// StatefulWidget because the selected page changes
class NavigationPage extends StatefulWidget {
  const NavigationPage({super.key});

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> {
  // Start the application on the Home page
  int currentIndex = 0;

  // Store the four main pages in navigation order
  final List<Widget> pages = [
    HomePage(),          // Index 0 - Member 3
    KitchenPage(),       // Index 1 - Member 2
    ShoppingListPage(),  // Index 2 - Member 4
    RecipeIdeasPage(),   // Index 3 - Member 4
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Display the page matching the selected index
      body: pages[currentIndex],

      // One shared bottom navigation bar for all main pages
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,

        // Keep all four navigation items visible
        type: BottomNavigationBarType.fixed,

        // Same colors used throughout Pantrio
        backgroundColor: Colors.white,
        selectedItemColor: Color(0xff183E2F),
        unselectedItemColor: Color(0xff68766D),

        // Style of the selected page label
        selectedLabelStyle: TextStyle(
          fontFamily: 'Tinos',
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),

        // Style of the remaining page labels
        unselectedLabelStyle: TextStyle(
          fontFamily: 'Tinos',
          fontSize: 14,
        ),

        // Update the selected page when an icon is pressed
        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },

        // Navigation icons and labels
        items: [
          // Home page
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),

          // Kitchen inventory page
          BottomNavigationBarItem(
            icon: Icon(Icons.kitchen_outlined),
            activeIcon: Icon(Icons.kitchen),
            label: 'Kitchen',
          ),

          // Shopping list page
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            activeIcon: Icon(Icons.shopping_cart),
            label: 'Shopping',
          ),

          // Recipe ideas page
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_menu),
            activeIcon: Icon(Icons.restaurant),
            label: 'Recipes',
          ),
        ],
      ),
    );
  }
}
