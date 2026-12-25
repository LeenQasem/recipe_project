import 'package:flutter/material.dart';
import 'expiry_picker.dart';

class AddFoodItemPage extends StatefulWidget {

  // null means adding a new item
  // An existing map means editing a food item
  final Map<String, dynamic>? item;

  const AddFoodItemPage({
    super.key,
    this.item,
  });

  @override
  State<AddFoodItemPage> createState() => _AddFoodItemPageState();
}

class _AddFoodItemPageState extends State<AddFoodItemPage> {

  // Controllers used to read and modify the text fields
  TextEditingController nameController = TextEditingController();
  TextEditingController quantityController = TextEditingController();
  TextEditingController dateController = TextEditingController();
  TextEditingController lowLevelController = TextEditingController();

  String selectedCategory = 'Produce';
  String selectedUnit = 'pieces';
  String errorMessage = '';

  DateTime? selectedDate;

  List<String> categories = [
    'Produce',
    'Dairy',
    'Protein',
    'Grains',
    'Pantry',
    'Frozen',
    'Drinks',
    'Other'
  ];

  // Available measurement units
  List<String> units = [
    'pieces',
    'g',
    'kg',
    'ml',
    'L',
    'bag',
    'bags',
    'bottle',
    'bottles',
    'box',
    'boxes',
    'pack',
    'packs',
    'can',
    'cans'
  ];

  // initState runs once when the page opens
  @override
  void initState() {
    super.initState();

    // Fill the existing information when editing
    if (widget.item != null) {
      nameController.text = widget.item!['name'];

      // Quantity and unit
      quantityController.text = widget.item!['quantity'].toString();
      selectedUnit = widget.item!['unit'] ?? 'pieces';
      selectedCategory = widget.item!['category'];

      // Include existing Firebase units even if missing from our list
      if (!units.contains(selectedUnit)) {
        units.add(selectedUnit);
      }

      // Include any existing category stored in Firebase
      if (!categories.contains(selectedCategory)) {
        categories.add(selectedCategory);
      }

      selectedDate = widget.item!['expiryDate'];
      dateController.text = formatDate(selectedDate!);

      // Only fill the reminder field if a value exists
      if (widget.item!['lowLevel'] != null) {
        lowLevelController.text = widget.item!['lowLevel'].toString();
      }
    }
  }

  // Release controllers when leaving the page
  @override
  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    dateController.dispose();
    lowLevelController.dispose();
    super.dispose();
  }

  // Open the calendar and receive the selected date
  void selectDate() async {
    DateTime? result = await pickExpiryDate(context, selectedDate);

    if (!mounted) return;

    if (result != null) {
      setState(() {
        selectedDate = result; // Actual date
        dateController.text = formatDate(result); // Displayed date
      });
    }
  }

  // Validate and save the entered information
  void saveItem() {
    String name = nameController.text.trim();
    String quantityInput = quantityController.text.trim();
    String lowText = lowLevelController.text.trim();

    // Check required fields
    if (name.isEmpty || quantityInput.isEmpty || selectedDate == null) {
      setState(() {
        errorMessage = 'Please complete all required fields.';
      });
      return;
    }

    // Convert the entered quantity into a number
    double? quantity = double.tryParse(quantityInput);

    // Prevent invalid, negative or zero quantities
    if (quantity == null || !quantity.isFinite || quantity <= 0) {
      setState(() {
        errorMessage = 'Please enter a valid positive quantity.';
      });
      return;
    }

    // The low quantity reminder is optional
    double? lowLevel;

    if (lowText.isNotEmpty) {
      lowLevel = double.tryParse(lowText);

      if (lowLevel == null || !lowLevel.isFinite || lowLevel < 0) {
        setState(() {
          errorMessage = 'Please enter a valid reminder quantity.';
        });
        return;
      }
    }

    // Combine quantity and unit for displaying on food cards
    // Example: 500 + g becomes 500 g
    String quantityText = '$quantityInput $selectedUnit'.trim();

    // Store the information using the existing Firebase field names
    Map<String, dynamic> newItem = {
      'name': name,
      'nameLower': name.toLowerCase(),
      'quantity': quantity,
      'quantityText': quantityText,
      'unit': selectedUnit,
      'category': selectedCategory,
      'expiryDate': selectedDate,
      'lowLevel': lowLevel,
      'status': widget.item == null
          ? 'available'
          : widget.item!['status'],
    };

    // Return the map to Kitchen to save in Firebase
    Navigator.pop(context, newItem);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xffF6F6EE),

      // Application header
      appBar: AppBar(
        backgroundColor: Color(0xff183E2F),
        toolbarHeight: 75,

        // Return without saving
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
                size: 29,
                color: Color(0xff183E2F),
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

      // Allow scrolling when the keyboard appears
      body: ListView(
        padding: EdgeInsets.all(22),
        children: [
          // Change the heading depending on adding or editing
          Text(
            widget.item == null ? 'Add food item' : 'Edit food item',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.bold,
              color: Color(0xff183E2F),
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Enter the item details.',
            style: TextStyle(
              fontSize: 17,
              color: Color(0xff68766D),
            ),
          ),
          SizedBox(height: 27),

          // Food name field
          Text(
            'Food name',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xff183E2F),
            ),
          ),
          SizedBox(height: 8),
          TextField(
            controller: nameController,
            style: TextStyle(fontSize: 17),
            decoration: InputDecoration(
              hintText: 'Baby spinach',
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Color(0xffE6E9DE)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Color(0xff183E2F)),
              ),
            ),
          ),
          SizedBox(height: 20),

          // Display quantity and unit beside each other
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quantity field
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quantity',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff183E2F),
                      ),
                    ),
                    SizedBox(height: 8),
                    TextField(
                      controller: quantityController,

                      // Allow numeric and decimal input
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: TextStyle(fontSize: 17),
                      decoration: InputDecoration(
                        hintText: '1',
                        filled: true,
                        fillColor: Colors.white,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(color: Color(0xffE6E9DE)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(color: Color(0xff183E2F)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 15),

              // Unit dropdown
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Unit',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff183E2F),
                      ),
                    ),
                    SizedBox(height: 8),
                    Container(
                      height: 58,
                      padding: EdgeInsets.symmetric(horizontal: 15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Color(0xffE6E9DE)),
                      ),
                      child: DropdownButton<String>(
                        value: selectedUnit,
                        isExpanded: true,
                        underline: SizedBox(),
                        icon: Icon(Icons.keyboard_arrow_down),
                        style: TextStyle(
                          fontFamily: 'Tinos',
                          fontSize: 17,
                          color: Color(0xff183E2F),
                        ),

                        // Create an option for each measurement unit
                        items: units.map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),

                        onChanged: (String? value) {
                          setState(() {
                            selectedUnit = value!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20),

          // Category dropdown
          Text(
            'Category',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xff183E2F),
            ),
          ),
          SizedBox(height: 8),
          Container(
            height: 58,
            padding: EdgeInsets.symmetric(horizontal: 15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Color(0xffE6E9DE)),
            ),
            child: DropdownButton<String>(
              value: selectedCategory,
              isExpanded: true,
              underline: SizedBox(),
              icon: Icon(Icons.keyboard_arrow_down),
              style: TextStyle(
                fontFamily: 'Tinos',
                fontSize: 17,
                color: Color(0xff183E2F),
              ),

              // Convert categories into dropdown options
              items: categories.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),

              onChanged: (String? value) {
                setState(() {
                  selectedCategory = value!;
                });
              },
            ),
          ),
          SizedBox(height: 20),

          // Expiration date field
          Text(
            'Expiration date',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xff183E2F),
            ),
          ),
          SizedBox(height: 8),
          TextField(
            controller: dateController,
            readOnly: true, // Prevent manually typing the date

            onTap: () {
              selectDate(); // Open the calendar
            },

            style: TextStyle(fontSize: 17),
            decoration: InputDecoration(
              hintText: 'Select expiration date',
              filled: true,
              fillColor: Colors.white,
              suffixIcon: Icon(
                Icons.calendar_month_outlined,
                color: Color(0xff183E2F),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Color(0xffE6E9DE)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Color(0xff183E2F)),
              ),
            ),
          ),
          SizedBox(height: 20),

          // Optional low quantity reminder
          Text(
            'Remind me when I have this much or less',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xff183E2F),
            ),
          ),
          SizedBox(height: 8),
          TextField(
            controller: lowLevelController,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(fontSize: 17),
            decoration: InputDecoration(
              hintText: 'Optional',
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Color(0xffE6E9DE)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Color(0xff183E2F)),
              ),
            ),
          ),
          SizedBox(height: 15),

          // Display validation errors
          Text(
            errorMessage,
            style: TextStyle(
              color: Color(0xffA3382A),
              fontSize: 16,
            ),
          ),
          SizedBox(height: 25),

          // Save button
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              onPressed: () {
                saveItem();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xff183E2F),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text(
                widget.item == null ? 'Save item' : 'Save changes',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(height: 13),

          // Cancel button
          SizedBox(
            width: double.infinity,
            height: 55,
            child: OutlinedButton(
              onPressed: () {
                Navigator.pop(context); // Return without saving
              },
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Color(0xff183E2F),
                side: BorderSide(color: Color(0xffD7DFD6)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(height: 20),
        ],
      ),
    );
  }
}