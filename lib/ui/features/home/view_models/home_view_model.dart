import 'package:flutter/foundation.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required this._repository});

  final GrauRepository _repository;

  List<SkinItem> _featured = [];
  List<SkinItem> get featured => List.unmodifiable(_featured);

  List<SkinItem> _feed = [];
  List<SkinItem> get feed => List.unmodifiable(_feed);

  String _order = 'recentes';
  String get order => _order;

  String _area = 'veiculos';
  String get area => _area;

  int _page = 1;
  int _totalPages = 1;
  int _totalCount = 0;
  int get totalCount => _totalCount;
  bool get hasMore => _page < _totalPages;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  String? _error;
  String? get error => _error;

  Future<void> load({
    required String area,
    String? order,
  }) async {
    _area = area;
    if (order != null) _order = order;
    _page = 1;
    _error = null;
    _isLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getFeatured(area: _area),
        _repository.getSkins(
          page: 1,
          perPage: 12,
          order: _order,
          area: _area,
        ),
      ]);
      _featured = results[0] as List<SkinItem>;
      final paginated = results[1] as PaginatedSkins;
      _feed = paginated.items;
      _totalPages = paginated.totalPages;
      _totalCount = paginated.total;
    } catch (e) {
      _error = 'Não foi possível carregar as skins. Verifique sua conexão.';
      debugPrint('HomeViewModel.load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setOrder(String newOrder) async {
    if (_order == newOrder) return;
    _order = newOrder;
    _page = 1;
    _error = null;
    _isLoading = true;
    notifyListeners();

    try {
      final paginated = await _repository.getSkins(
        page: 1,
        perPage: 12,
        order: _order,
        area: _area,
      );
      _feed = paginated.items;
      _totalPages = paginated.totalPages;
      _totalCount = paginated.total;
    } catch (e) {
      _error = 'Erro ao atualizar ordenação.';
      debugPrint('HomeViewModel.setOrder error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || _isLoading || !hasMore) return;
    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _page + 1;
      final paginated = await _repository.getSkins(
        page: nextPage,
        perPage: 12,
        order: _order,
        area: _area,
      );
      _page = nextPage;
      _totalPages = paginated.totalPages;
      _feed = [..._feed, ...paginated.items];
    } catch (e) {
      debugPrint('HomeViewModel.loadMore error: $e');
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }
}
