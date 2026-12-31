import 'package:flutter/material.dart';
// This widget is displayed inside the Kitchen page

class SearchFilterSort extends StatefulWidget {
  // Receive the food items from Kitchen
  final List<Map<String, dynamic>> items;

  // Receive the foodCard function from Kitchen
  // It takes a food item and returns a widget
  final Widget Function(Map<String, dynamic>) foodCard;

  const SearchFilterSort({
    super.key,
    required this.items,
    required this.foodCard,
  });

  @override
  State<SearchFilterSort> createState() => _SearchFilterSortState();
}

class _SearchFilterSortState extends State<SearchFilterSort> {
  // Store the colors used in this widget
  final Color forest = Color(0xff183E2F);
  final Color cream = Color(0xffF6F6EE);
  final Color muted = Color(0xff68766D);

  // Default filter and sorting selections
  String selectedCategory = 'All categories';
  String selectedStatus = 'Available';
  String selectedSort = 'Expiry date';

  // Store the text entered by the user
  String searchText = '';

  // Control the search field
  TextEditingController searchController = TextEditingController();

  // Hide filters when the Kitchen page opens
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
    // Release the controller when leaving the widget
    searchController.dispose();
    super.dispose();
  }

  // Clear only the search when pressing X
  void clearSearch() {
    searchController.clear();

    setState(() {
      searchText = '';
    });
  }
  // Reset filters without changing the search text
  void resetFilters() {
    setState(() {
      selectedCategory = 'All categories';
      selectedStatus = 'Available';
      selectedSort = 'Expiry date';
    });
  }
  // Clear the search and reset all filters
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

  // Reuse the same dropdown design for all three selections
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
        // Display the dropdown title
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            color: muted,
          ),
        ),
        SizedBox(height: 5),

        // Dropdown container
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

                    // Add dots if the text is too long
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],

            // Update the correct variable when an option is selected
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

  // Search, filter and sort the food items received from Kitchen
  List<Map<String, dynamic>> filterItems() {
    // Store the items matching all conditions
    List<Map<String, dynamic>> filteredItems = [];

    // Convert the search text once before checking the food items
    String search = searchText.trim().toLowerCase();

    // widget.items accesses the list received from Kitchen
    for (int i = 0; i < widget.items.length; i++) {
      Map<String, dynamic> item = widget.items[i];

      // Check whether the category matches
      // All categories accepts every food category
      bool categoryMatch =
          selectedCategory == 'All categories' ||
              item['category'] == selectedCategory;

      // Firebase stores statuses in lowercase
      bool statusMatch =
          selectedStatus == 'All' ||
              item['status'] == selectedStatus.toLowerCase();

      // Convert the food name to lowercase
      String name = item['name'].toString().toLowerCase();

      // Check whether the food name contains the entered text
      // An empty search matches every food name
      bool searchMatch = name.contains(search);

      // Add the food only when all three conditions are true
      if (categoryMatch && statusMatch && searchMatch) {
        filteredItems.add(item);
      }
    }

    // Sort according to the user's selection
    if (selectedSort == 'Name') {
      // Sort alphabetically from A to Z
      filteredItems.sort((a, b) {
        String first = a['name'].toString().toLowerCase();
        String second = b['name'].toString().toLowerCase();

        // compareTo compares the two food names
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

    // Return the final filtered and sorted food list
    return filteredItems;
  }

  // Display the search field and filter button
  Widget searchAndFilter() {
    return Column(
      children: [
        Row(
          children: [
            // The search field takes the remaining width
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

                  // Show X only when the user enters text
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

                // Update the displayed items whenever the user types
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

        // Display the filtering options only when requested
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

  @override
  Widget build(BuildContext context) {
    // Recalculate the results whenever search or filters change
    List<Map<String, dynamic>> filteredItems = filterItems();

    // Return a Column because this widget is part of Kitchen
    // We do not need another Scaffold or AppBar
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Display the search field and filtering options
        searchAndFilter(),

        // Display a message when no food items match
        if (filteredItems.isEmpty)
          Center(
            child: Padding(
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

                  // Reset the search and all filters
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
          ),

        // NEW: Use the foodCard function received from Kitchen
        // Display one food card for every matching item
        for (int i = 0; i < filteredItems.length; i++)
          widget.foodCard(filteredItems[i]),
      ],
    );
  }
}