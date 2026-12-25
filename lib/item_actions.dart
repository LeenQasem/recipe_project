import 'package:flutter/material.dart';

// This page displays the selected item and returns an action
class ItemActions extends StatelessWidget {
  final Map<String, dynamic> item;
  final String expiryText;
  final Color expiryColor;

  const ItemActions({
    super.key,
    required this.item,
    required this.expiryText,
    required this.expiryColor,
  });

  @override
  Widget build(BuildContext context) {
    // Avoid overlapping the phone's system controls
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              SizedBox(height: 25),
              Text(
                'ITEM ACTIONS AND STATUS',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xff68766D),
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: 15),

              // Display the selected food information
              Container(
                padding: EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: Color(0xffD7ECDB),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    // First letter of the food name
                    Container(
                      width: 55,
                      height: 55,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text(
                        item['name'][0].toUpperCase(),
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff183E2F),
                        ),
                      ),
                    ),
                    SizedBox(width: 15),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['name'],
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Color(0xff183E2F),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '${item['quantityText']} / ${item['category']}',
                            style: TextStyle(
                              fontSize: 16,
                              color: Color(0xff68766D),
                            ),
                          ),
                          SizedBox(height: 7),

                          // Expiry information received from Kitchen
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: expiryColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              expiryText,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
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
              SizedBox(height: 20),

              // Available actions
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    // Edit the selected item
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(0xffD7ECDB),
                        child: Icon(
                          Icons.edit_outlined,
                          color: Color(0xff183E2F),
                        ),
                      ),
                      title: Text(
                        'Edit item',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff183E2F),
                        ),
                      ),
                      onTap: () {
                        // Return edit to openActions in Kitchen
                        Navigator.pop(context, 'edit');
                      },
                    ),

                    // These actions are only for available items
                    // NEW: ...[] groups multiple widgets under one condition
                    if (item['status'] == 'available') ...[
                      Divider(indent: 70),

                      // Decrease quantity by one
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(0xffD7ECDB),
                          child: Icon(
                            Icons.remove,
                            color: Color(0xff183E2F),
                          ),
                        ),
                        title: Text(
                          'Use one',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xff183E2F),
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context, 'use');
                        },
                      ),
                      Divider(indent: 70),

                      // Mark as consumed
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(0xffD7ECDB),
                          child: Icon(
                            Icons.check_circle_outline,
                            color: Color(0xff183E2F),
                          ),
                        ),
                        title: Text(
                          'Mark as consumed',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xff183E2F),
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context, 'consumed');
                        },
                      ),
                      Divider(indent: 70),

                      // Mark as wasted
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(0xffFEDACC),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xffA3382A),
                          ),
                        ),
                        title: Text(
                          'Mark as wasted',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xffA3382A),
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context, 'wasted');
                        },
                      ),
                    ],

                    Divider(indent: 70),

                    // Kitchen asks for confirmation before deleting
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(0xffFEDACC),
                        child: Icon(
                          Icons.delete_outline,
                          color: Color(0xffA3382A),
                        ),
                      ),
                      title: Text(
                        'Delete entry',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xffA3382A),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context, 'delete');
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}