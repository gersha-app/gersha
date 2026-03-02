import 'package:flutter/material.dart';

enum DemoItemCategory {
  vehicles,
  electronics,
  furniture,
  sports,
  stationery,
  clothing,
}

class DemoItem {
  final String id;
  final String title;
  final String imageUrl;
  final bool isRental; // true = rent, false = donate
  final DemoItemCategory category;
  final double? price;
  final String location;
  final String description;
  final String ownerName;
  final String ownerAvatarUrl;

  const DemoItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.isRental,
    required this.category,
    this.price,
    required this.location,
    required this.description,
    required this.ownerName,
    required this.ownerAvatarUrl,
  });
}

// Global Demo Data
final List<DemoItem> kDemoItems = [
  // RENTALS
  const DemoItem(
    id: 'r1',
    title: 'Honda Activa 6G',
    imageUrl: 'https://images.unsplash.com/photo-1596707323136-235b2e666a16?auto=format&fit=crop&q=80',
    isRental: true,
    category: DemoItemCategory.vehicles,
    price: 499.0,
    location: 'Attingal, Kerala',
    description: 'Well maintained Honda Activa available for rent. Perfect for city commutes.',
    ownerName: 'Rahul M.',
    ownerAvatarUrl: 'https://images.unsplash.com/photo-1599566150163-29194dcaad36?auto=format&fit=crop&w=100',
  ),
  const DemoItem(
    id: 'r2',
    title: 'Sony A7III DSLR Camera',
    imageUrl: 'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?auto=format&fit=crop&q=80',
    isRental: true,
    category: DemoItemCategory.electronics,
    price: 850.0,
    location: 'Kallambalam, Kerala',
    description: 'Professional DSLR camera with 28-70mm lens. Great for weddings and events.',
    ownerName: 'Priya K.',
    ownerAvatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=100',
  ),
  const DemoItem(
    id: 'r3',
    title: 'MacBook Pro M1 16GB',
    imageUrl: 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?auto=format&fit=crop&q=80',
    isRental: true,
    category: DemoItemCategory.electronics,
    price: 1200.0,
    location: 'Kazhakoottam, Kerala',
    description: 'Powerful Apple Silicon laptop for editing or heavy dev workloads.',
    ownerName: 'Sanjay V.',
    ownerAvatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=100',
  ),
  const DemoItem(
    id: 'r4',
    title: 'Wooden Study Table',
    imageUrl: 'https://images.unsplash.com/photo-1518455027359-f3f8164ba6bd?auto=format&fit=crop&q=80',
    isRental: true,
    category: DemoItemCategory.furniture,
    price: 150.0,
    location: 'Vakkom, Kerala',
    description: 'Ergonomic wooden study table with a small drawer.',
    ownerName: 'Amit S.',
    ownerAvatarUrl: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=100',
  ),
  
  // DONATIONS (Free)
  const DemoItem(
    id: 'd1',
    title: 'Puma Football Size 5',
    imageUrl: 'https://images.unsplash.com/photo-1614632537190-23e4146777db?auto=format&fit=crop&q=80',
    isRental: false,
    category: DemoItemCategory.sports,
    price: 0.0,
    location: 'Attingal, Kerala',
    description: 'Used football in good condition. Donating since I don\'t play anymore.',
    ownerName: 'Vikram R.',
    ownerAvatarUrl: 'https://images.unsplash.com/photo-1527980965255-d3b416303d12?auto=format&fit=crop&w=100',
  ),
  const DemoItem(
    id: 'd2',
    title: 'Assorted Colored Pencils',
    imageUrl: 'https://images.unsplash.com/photo-1513364776144-60967b0f800f?auto=format&fit=crop&q=80',
    isRental: false,
    category: DemoItemCategory.stationery,
    price: 0.0,
    location: 'Kallambalam, Kerala',
    description: 'Full set of 24 colors. Lightly used. Great for kids.',
    ownerName: 'Neha A.',
    ownerAvatarUrl: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?auto=format&fit=crop&w=100',
  ),
  const DemoItem(
    id: 'd3',
    title: 'Wildcraft Trekking Bag',
    imageUrl: 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?auto=format&fit=crop&q=80',
    isRental: false,
    category: DemoItemCategory.sports,
    price: 0.0,
    location: 'Kazhakoottam, Kerala',
    description: 'Old but sturdy backpack roughly 45L. Free to a good home.',
    ownerName: 'Farhan S.',
    ownerAvatarUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=100',
  ),
  const DemoItem(
    id: 'd4',
    title: 'University Textbook Set',
    imageUrl: 'https://images.unsplash.com/photo-1497633762265-9d179a990aa6?auto=format&fit=crop&q=80',
    isRental: false,
    category: DemoItemCategory.stationery,
    price: 0.0,
    location: 'Vakkom, Kerala',
    description: 'Engineering mathematics and physics textbooks.',
    ownerName: 'Anjali D.',
    ownerAvatarUrl: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=100',
  ),
];
