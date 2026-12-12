import 'package:flutter/material.dart';

class HuntScreen extends StatelessWidget {
  const HuntScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hunt'),
      ),
      body: const Center(
        child: Text('Hunt Screen'),
      ),
    );
  }
}