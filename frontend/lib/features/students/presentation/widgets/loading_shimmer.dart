import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class LoadingShimmer extends StatelessWidget {
  const LoadingShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      primary: false,
      padding: const EdgeInsets.all(12),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Card(
            child: ListTile(
              leading: const CircleAvatar(),
              title: Container(height: 14, color: Colors.white),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(height: 12, color: Colors.white),
              ),
            ),
          ),
        );
      },
    );
  }
}
