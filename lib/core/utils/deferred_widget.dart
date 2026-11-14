import 'package:flutter/material.dart';
class DeferredWidget extends StatefulWidget {
  final Future<void> Function() loader;
  final Widget Function() builder;
  final Widget? placeholder;
  final Widget Function(Object error)? errorBuilder;

  const DeferredWidget({
    super.key,
    required this.loader,
    required this.builder,
    this.placeholder,
    this.errorBuilder,
  });

  @override
  State<DeferredWidget> createState() => _DeferredWidgetState();
}

class _DeferredWidgetState extends State<DeferredWidget> {
  bool _loaded = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    try {
      await widget.loader();
      if (mounted) {
        setState(() {
          _loaded = true;
        });
      }
    } catch (e) {
      debugPrint("Error loading deferred library: $e");
      if (mounted) {
        setState(() {
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      if (widget.errorBuilder != null) {
        return widget.errorBuilder!(_error!);
      }
      return const Scaffold(
        body: Center(
          child: Text(
            'Failed to load page module. Please check your connection and try again.',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    if (!_loaded) {
      if (widget.placeholder != null) {
        return widget.placeholder!;
      }
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xfff50083),
          ),
        ),
      );
    }

    return widget.builder();
  }
}
