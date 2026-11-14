import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';

class FeedFilterBar extends StatelessWidget {
  final String? appliedFilter;
  final Color primaryColor;

  const FeedFilterBar({
    super.key,
    this.appliedFilter,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: (v) =>
                  context.read<FeedBloc>().add(FeedSearchRequested(v)),
              // ... styling
            ),
          ),
          const SizedBox(width: 10),
          // Dropdown Logic...
        ],
      ),
    );
  }
}
