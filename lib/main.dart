import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform); // this is a class created in firebase_options and its method

  runApp(const MyApp());
}

class MyApp extends StatelessWidget { // statelesswidget meaning hindi nag babago once nagawa
  const MyApp({super.key}); // key na nag ppoint out dito sa widget na to

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: TodoScreen(), 
    );
  }
}


class TodoScreen extends StatefulWidget { // nag babago yung widget
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState(); // may ganto talaga pag statefulwidget, patten na niya to
}

class _TodoScreenState extends State<TodoScreen> {
  // 1. Your Firebase Pointer
  final CollectionReference _todosRef = FirebaseFirestore.instance.collection(
    'todos',
  );

  // 2. THE MISSING PIECE: The Controller to read the text box
  final TextEditingController _controller = TextEditingController();

  // ==========================================
  // MODULE 1: CREATE (Lesson 1.1)
  // ==========================================
  Future<void> _addTodo() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return; // Don't save empty tasks

    await _todosRef.add({
      'title': text,
      'isDone': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _controller.clear(); // Empties the text box after saving
  }

  // ==========================================
  // MODULE 3: UPDATE LOGIC (Lesson 3.1)
  // ==========================================

  // Flips a task between Done and Not Done
  Future<void> _toggleDone(String id, bool current) async {
    await _todosRef.doc(id).update({'isDone': !current});
  }

  // Opens a popup window to change the text of a task
  Future<void> _editTodo(String id, String currentTitle) async {
    final editController = TextEditingController(text: currentTitle);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Task'),
        content: TextField(
          controller: editController,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newTitle = editController.text.trim();
              if (newTitle.isNotEmpty) {
                // This targets the specific document ID and updates just the title
                await _todosRef.doc(id).update({'title': newTitle});
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MODULE 4: DELETE LOGIC (Lesson 4.1)
  // ==========================================
  // Permanently removes the document from Firestore
  Future<void> _deleteTodo(String id) async {
    await _todosRef.doc(id).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Todo App')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Add a new task...',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                    onSubmitted: (_) => _addTodo(), // Triggers on 'Enter'
                  ),
                ),
                
                const SizedBox(width: 8),
                
                ElevatedButton.icon(
                  onPressed: _addTodo, // Triggers on Button Click
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ==========================================
          // MODULE 2: READ (Lesson 2.1 & 2.3)
          // ==========================================
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _todosRef
                  .orderBy('createdAt', descending: true)
                  .snapshots(), // This is the "Live Feed"
              builder: (context, snapshot) {
                // 1. Loading State
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // 2. Error State
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                // 3. Empty State (No tasks yet)
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.checklist, size: 64, color: Colors.grey),
                        SizedBox(height: 12),
                        Text(
                          'No tasks yet!\nAdd one above.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                // 4. Success State (Show the list)
                final docs = snapshot.data!.docs;
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;

                    final title = data['title'] as String? ?? '';
                    final isDone =
                        data['isDone'] as bool? ?? false; // Lesson 2.3 logic

                    // ==========================================
                    // MODULE 3: UPDATE UI (Lesson 3.2)
                    // ==========================================
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      // The Checkbox on the left
                      leading: Checkbox(
                        value: isDone,
                        activeColor: Colors.deepPurple,
                        onChanged: (_) => _toggleDone(doc.id, isDone),
                      ),
                      title: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : null,
                          color: isDone ? Colors.grey : Colors.black87,
                        ),
                      ),
                      // The Edit button on the right
                      // ==========================================
                      // MODULE 4: DELETE UI (Lesson 4.2)
                      // ==========================================
                      trailing: Row(
                        mainAxisSize: MainAxisSize
                            .min, // Keeps the row tight on the right side
                        children: [
                          // The Edit Button (from Module 3)
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Colors.blue,
                            ),
                            tooltip: 'Edit',
                            onPressed: () => _editTodo(doc.id, title),
                          ),
                          // The New Delete Button
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            tooltip: 'Delete',
                            onPressed: () => _deleteTodo(doc.id),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
           
        ],
      ),
    );
  }
}
