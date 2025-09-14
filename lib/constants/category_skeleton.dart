import 'package:flutter/material.dart';
import 'constants.dart';
import 'skeleton.dart';

class CategorySkelton extends StatelessWidget {
  const CategorySkelton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: defaultPadding),
      child: Column(
        children: [
          const CircleSkeleton(size: 50),
          const SizedBox(height: defaultPadding / 4),
          const Skeleton(width: 50, height: 12),
        ],
      ),
    );
  }
}

class BusinessCardSkelton extends StatelessWidget {
  const BusinessCardSkelton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: defaultPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Skeleton(height: 100, width: 150),
          const SizedBox(height: defaultPadding / 2),
          const Skeleton(width: 150, height: 16),
          const SizedBox(height: defaultPadding / 4),
          const Skeleton(width: 80, height: 12),
        ],
      ),
    );
  }
}

class SectionSkelton extends StatelessWidget {
  const SectionSkelton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(defaultPadding),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Skeleton(width: 100, height: 20),
              Skeleton(width: 60, height: 16),
            ],
          ),
          const SizedBox(height: defaultPadding / 2),
          const Skeleton(width: 200, height: 12),
          const SizedBox(height: defaultPadding),
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: defaultPadding),
              itemBuilder: (context, index) => const BusinessCardSkelton(),
            ),
          ),
        ],
      ),
    );
  }
}
