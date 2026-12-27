import 'package:flutter/foundation.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/domain/models/ranking_item.dart';

class RankingViewModel extends ChangeNotifier {
  RankingViewModel({required this._repository});

  final GrauRepository _repository;

  String _type = 'criadores';
  String get type => _type;

  String _period = 'mes';
  String get period => _period;

  RankingResponse? _response;
  RankingResponse? get response => _response;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  Future<void> load({String? type, String? period}) async {
    if (type != null) _type = type;
    if (period != null) _period = period;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _response = await _repository.getRanking(
        type: _type,
        period: _period,
      );
    } catch (e) {
      _error = 'Não foi possível carregar o ranking.';
      debugPrint('RankingViewModel.load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
