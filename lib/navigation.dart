import 'package:flutter/material.dart';
import 'kitchen.dart';
import 'shopping_list.dart';
import 'recipe_ideas.dart';

class NavigationPage extends StatefulWidget {
  const NavigationPage({super.key});

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> {
  int currentIndex = 0;

  // Pages displayed in the bottom navigation
  List<Widget> pages = [
    KitchenPage(),
    ShoppingListPage(),
    RecipeIdeasPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      // Display the page corresponding to the selected index
      body: pages[currentIndex],

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        backgroundColor: Colors.white,
        selectedItemColor: Color(0xff183E2F),
        unselectedItemColor: Color(0xff68766D),
        type: BottomNavigationBarType.fixed,

        // Change the page when the user selects a tab
        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },

        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.kitchen_outlined),
            label: 'Kitchen',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            label: 'Shopping',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            label: 'Recipes',
          ),
        ],
      ),
    );
  }
}