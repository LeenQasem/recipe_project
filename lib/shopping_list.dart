import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({
    super.key,
    this.onTabSelected,
    this.onProfilePressed,
  });

  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onProfilePressed;

  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  final TextEditingController itemController = TextEditingController();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  late final CollectionReference<Map<String, dynamic>>? shoppingItems;
  Stream<QuerySnapshot<Map<String, dynamic>>>? shoppingStream;
  bool isAdding = false;

  final Color forest = const Color(0xff183E2F);
  final Color cream = const Color(0xffF6F6EE);
  final Color lime = const Color(0xffCFE69E);
  final Color itemColor = const Color(0xffFFF8E7);

  @override
  void initState() {
    super.initState();
    User? user = FirebaseAuth.instance.currentUser;
    shoppingItems = user == null
        ? null
        : FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('shoppingItems');
    shoppingStream = shoppingItems?.orderBy('createdAt').snapshots();
  }

  @override
  void dispose() {
    itemController.dispose();
    super.dispose();
  }

  void showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // CREATE: Save a new grocery item.
  Future<void> addItem() async {
    if (isAdding || shoppingItems == null) return;
    if (!formKey.currentState!.validate()) return;

    String name = itemController.text.trim();
    setState(() {
      isAdding = true;
    });
    try {
      await shoppingItems!.add({
        'name': name,
        'isPurchased': false,
        'createdAt': FieldValue.serverTimestamp(),
        'purchasedAt': null,
      });
      if (!mounted) return;
      itemController.clear();
    } catch (e) {
      showError('Could not add the grocery item.');
    } finally {
      if (mounted) {
        setState(() {
          isAdding = false;
        });
      }
    }
  }

  // UPDATE: Check or uncheck a grocery item.
  Future<void> updateItem(String id, bool purchased) async {
    try {
      await shoppingItems!.doc(id).update({
        'isPurchased': purchased,
        'purchasedAt': purchased ? FieldValue.serverTimestamp() : null,
      });
    } catch (e) {
      showError('Could not update the grocery item.');
    }
  }

  // DELETE: Remove the selected grocery item.
  Future<void> deleteItem(String id) async {
    try {
      await shoppingItems!.doc(id).delete();
    } catch (e) {
      showError('Could not delete the grocery item.');
    }
  }

  Widget shoppingRow(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    Map<String, dynamic> item = document.data();
    bool purchased = item['isPurchased'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: itemColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Checkbox(
            value: purchased,
            activeColor: forest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            onChanged: (value) {
              if (value != null) updateItem(document.id, value);
            },
          ),
          Expanded(
            child: Text(
              item['name'] as String? ?? '',
              style: TextStyle(fontSize: 20, color: forest),
            ),
          ),
          IconButton(
            tooltip: 'Delete item',
            icon: Icon(Icons.close, color: forest),
            onPressed: () {
              deleteItem(document.id);
            },
          ),
        ],
      ),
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
              child: Text(
                'P',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                  color: forest,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Pantrio',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: widget.onProfilePressed,
            child: const Text(
              'Profile',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: shoppingItems == null
          ? const Center(child: Text('Please sign in to see your shopping list.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: shoppingStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Could not load shopping items.'));
                }
                if (!snapshot.hasData) {
                  return Center(child: CircularProgressIndicator(color: forest));
                }

                // READ: Get all grocery items and count the purchased ones.
                var documents = snapshot.data!.docs;
                int purchasedCount = 0;
                for (int i = 0; i < documents.length; i++) {
                  if (documents[i].data()['isPurchased'] == true) {
                    purchasedCount++;
                  }
                }

                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shopping list',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: forest,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$purchasedCount of ${documents.length} purchased.',
                        style: const TextStyle(
                          fontSize: 17,
                          color: Color(0xff68766D),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Form(
                        key: formKey,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: itemController,
                                decoration: InputDecoration(
                                  hintText: 'Grocery item',
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Enter a grocery item';
                                  }
                                  return null;
                                },
                                onFieldSubmitted: (_) => addItem(),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: isAdding ? null : addItem,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: forest,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(80, 54),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text('Add', style: TextStyle(fontSize: 18)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: documents.isEmpty
                            ? const Center(child: Text('Your shopping list is empty.'))
                            : ListView.builder(
                                itemCount: documents.length,
                                itemBuilder: (context, index) {
                                  return shoppingRow(documents[index]);
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
      // The shared app supplies navigation callbacks during integration.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          color: Colors.white,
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
        onPressed: index == 2 || widget.onTabSelected == null
            ? null
            : () => widget.onTabSelected!(index),
        style: TextButton.styleFrom(
          backgroundColor: index == 2 ? lime : Colors.transparent,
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
