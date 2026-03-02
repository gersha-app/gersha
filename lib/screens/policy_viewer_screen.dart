import 'package:flutter/material.dart';

class PolicyViewerScreen extends StatelessWidget {
  final String title;
  final String documentText;

  const PolicyViewerScreen({
    super.key,
    required this.title,
    required this.documentText,
  });

  @override
  Widget build(BuildContext context) {
    // Basic text parsing to simulate markdown headings based on text structure in service
    final List<String> paragraphs = documentText.split('\n\n');

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: paragraphs.map((block) {
            final trimmed = block.trim();
            if (trimmed.isEmpty) return const SizedBox.shrink();

            // Checking for Last Updated
            if (trimmed.startsWith("Last Updated:")) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 24.0),
                child: Text(
                  trimmed,
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Colors.grey,
                  ),
                ),
              );
            }

            // Checking for numbered headings like "1. Acceptance of Terms"
            final isHeading = RegExp(r'^\d+\.').hasMatch(trimmed.split('\n').first) || 
                              trimmed.split('\n').first.length < 50 && !trimmed.contains('.');

            if (isHeading) {
              final lines = trimmed.split('\n');
              final heading = lines.first;
              final body = lines.length > 1 ? lines.sublist(1).join('\n') : '';

              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                    ),
                    if (body.isNotEmpty) const SizedBox(height: 8),
                    if (body.isNotEmpty)
                      Text(
                        body,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: Colors.black87,
                        ),
                      ),
                  ],
                ),
              );
            }

            // Regular paragraph
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Text(
                trimmed,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
