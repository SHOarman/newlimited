import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class GroupsListController extends GetxController {
  final TextEditingController searchController = TextEditingController();
  final void Function(String? search) onFetchGroups;

  Timer? _searchDebounce;

  GroupsListController({required this.onFetchGroups});

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onFetchGroups(null);
    });
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    searchController.dispose();
    super.onClose();
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      final q = value.trim();
      onFetchGroups(q.isEmpty ? null : q);
    });
  }

  void refreshGroups() {
    final q = searchController.text.trim();
    onFetchGroups(q.isEmpty ? null : q);
  }
}
