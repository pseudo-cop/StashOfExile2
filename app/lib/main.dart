import 'package:flutter/material.dart';

/// App entry point.
void main() {
  runApp(const StashOfExileApp());
}

/// Root widget of the overlay app.
class StashOfExileApp extends StatelessWidget {
  /// Creates the root widget.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Stash of Exile 2',
      home: Scaffold(
        body: Center(child: Text('Stash of Exile 2')),
      ),
    );
  }
}
