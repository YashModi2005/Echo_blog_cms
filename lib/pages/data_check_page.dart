
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DataCheck extends StatelessWidget {
  const DataCheck({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Data Check Diagnostic")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('blogs').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text("NO BLOG DOCUMENTS FOUND IN FIRESTORE"));

          int missingStatus = 0;
          int missingCreatedAt = 0;
          int missingAuthor = 0;
          Set<String> authorTypes = {}; // To see if they are emails or UIDs

          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            if (data['status'] == null) missingStatus++;
            if (data['createdAt'] == null) missingCreatedAt++;
            final author = data['author'];
            if (author == null) {
              missingAuthor++;
            } else {
              if (author.toString().contains('@')) {
                authorTypes.add('email');
              } else {
                authorTypes.add('uid/unknown');
              }
            }
          }

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text("Total Blog Docs: ${docs.length}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
              const SizedBox(height: 16),
              Text("Missing 'status': $missingStatus"),
              Text("Missing 'createdAt': $missingCreatedAt"),
              Text("Missing 'author': $missingAuthor"),
              Text("Author field contains: ${authorTypes.join(', ')}"),
              const SizedBox(height: 32),
              const Text("First Document Sample:", style: TextStyle(fontWeight: FontWeight.bold)),
              Text(docs.first.data().toString()),
            ],
          );
        },
      ),
    );
  }
}
