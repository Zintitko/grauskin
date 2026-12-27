import 'package:flutter/foundation.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';

class SearchViewModel extends ChangeNotifier {
  SearchViewModel({required this._repository});

  final GrauRepository _repository;

  String _query = '';
  String get query => _query;

  String _area = 'veiculos';

  List<SkinItem> _results = [];
  List<SkinItem> get results => List.unmodifiable(_results);

  int _page = 1;
  int _totalPages = 1;
  bool get hasMore => _page < _totalPages;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  String? _error;
  String? get error => _error;

  void setArea(String area) {
    if (_area == area) return;
    _area = area;
    if (_query.isNotEmpty) {
      search(_query, area: area);
    } else {
      notifyListeners();
    }
  }

  Future<void> search(String rawQuery, {required String area}) async {
    final trimmed = rawQuery.trim();
    _query = trimmed;
    _area = area;
    _error = null;

    if (trimmed.isEmpty) {
      _results = [];
      _page = 1;
      _totalPages = 1;
      notifyListeners();
      return;
    }

    _isSearching = true;
    _page = 1;
    notifyListeners();

    try {
      final res = await _repository.getSkins(
        page: 1,
        perPage: 16,
        order: 'recentes',
        area: _area,
        query: trimmed,
      );
      _results = res.items;
      _totalPages = res.totalPages;
    } catch (e) {
      _error = 'Erro ao buscar skins.';
      debugPrint('SearchViewModel.search error: $e');
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || _isSearching || !hasMore || _query.isEmpty) return;
    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _page + 1;
      final res = await _repository.getSkins(
        page: nextPage,
        perPage: 16,
        order: 'recentes',
        area: _area,
        query: _query,
      );
      _page = nextPage;
      _totalPages = res.totalPages;
      _results = [..._results, ...res.items];
    } catch (_) {
      // ignore pagination error
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void clear() {
    _query = '';
    _results = [];
    _error = null;
    notifyListeners();
  }
}
