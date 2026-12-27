import 'package:flutter/foundation.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/domain/models/grau_config.dart';
import 'package:skins_pg2_flutter/domain/models/sticker_item.dart';

class StickersViewModel extends ChangeNotifier {
  StickersViewModel({required this._repository});

  final GrauRepository _repository;

  StickersCatalog? _catalog;
  StickersCatalog? get catalog => _catalog;

  String _selectedCategory = '';
  String get selectedCategory => _selectedCategory;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  List<StickerItem> get filteredItems {
    final items = _catalog?.items ?? const [];
    if (_selectedCategory.isEmpty) return items;
    return items.where((i) => i.categorySlug == _selectedCategory).toList();
  }

  Future<void> load(GrauConfig config, {bool forceRefresh = false}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _catalog = await _repository.getStickers(
        config,
        forceRefresh: forceRefresh,
      );
    } catch (e) {
      _error = 'Não foi possível carregar os adesivos.';
      debugPrint('StickersViewModel.load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectCategory(String slug) {
    if (_selectedCategory == slug) return;
    _selectedCategory = slug;
    notifyListeners();
  }
}
