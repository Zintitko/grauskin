import 'package:flutter/material.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/domain/models/grau_config.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/ad_widgets.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';

class ModelDetailScreen extends StatefulWidget {
  const ModelDetailScreen({
    super.key,
    required this.model,
    required this.repository,
    required this.adManager,
    required this.appState,
    required this.onOpenSkin,
  });

  final VehicleModel model;
  final GrauRepository repository;
  final AdManager adManager;
  final AppStateViewModel appState;
  final ValueChanged<SkinItem> onOpenSkin;

  @override
  State<ModelDetailScreen> createState() => _ModelDetailScreenState();
}

class _ModelDetailScreenState extends State<ModelDetailScreen> {
  final ScrollController _scrollController = ScrollController();

  late VehicleModel _activeModel;
  String _order = 'recentes';
  List<SkinItem> _skins = [];
  int _page = 1;
  int _totalPages = 1;
  int _total = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _activeModel = widget.model;
    _scrollController.addListener(_onScroll);
    _load();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 320) {
      _loadMore();
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _page = 1;
    });
    try {
      final res = await widget.repository.getSkins(
        page: 1,
        perPage: 16,
        order: _order,
        modelSlug: _activeModel.slug,
      );
      if (!mounted) return;
      setState(() {
        _skins = res.items;
        _totalPages = res.totalPages;
        _total = res.total;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Falha ao carregar skins deste modelo.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || _page >= _totalPages) return;
    setState(() => _isLoadingMore = true);
    try {
      final next = _page + 1;
      final res = await widget.repository.getSkins(
        page: next,
        perPage: 16,
        order: _order,
        modelSlug: _activeModel.slug,
      );
      if (!mounted) return;
      setState(() {
        _page = next;
        _totalPages = res.totalPages;
        _skins = [..._skins, ...res.items];
      });
    } catch (_) {
      // ignore
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    final cfg = widget.appState.config;
    final subModels = cfg?.childrenOf(widget.model.slug) ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (_activeModel.imgSmall.isNotEmpty) ...[
              GrauNetworkImage(
                url: _activeModel.imgSmall,
                width: 30,
                height: 30,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _activeModel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$_total ${_total == 1 ? 'skin' : 'skins'} · .${_activeModel.ext}',
                    style: TextStyle(color: p.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: p.accent,
        onRefresh: _load,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subModels.isNotEmpty) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: Text('Todos (${widget.model.total})'),
                              selected: _activeModel.slug == widget.model.slug,
                              onSelected: (_) {
                                setState(() => _activeModel = widget.model);
                                _load();
                              },
                              showCheckmark: false,
                              backgroundColor: p.s1,
                              selectedColor: p.accentSoft,
                              labelStyle: TextStyle(
                                color: _activeModel.slug == widget.model.slug
                                    ? p.accentText
                                    : p.text,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            for (final child in subModels) ...[
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text('${child.name} (${child.total})'),
                                selected: _activeModel.slug == child.slug,
                                onSelected: (_) {
                                  setState(() => _activeModel = child);
                                  _load();
                                },
                                showCheckmark: false,
                                backgroundColor: p.s1,
                                selectedColor: p.accentSoft,
                                labelStyle: TextStyle(
                                  color: _activeModel.slug == child.slug
                                      ? p.accentText
                                      : p.text,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    SortChipsBar(
                      selected: _order,
                      options: const [
                        ('recentes', 'Novas'),
                        ('populares', 'Populares'),
                        ('baixadas', 'Mais baixadas'),
                      ],
                      onSelected: (o) {
                        setState(() => _order = o);
                        _load();
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: p.accent),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: TextStyle(color: p.text)),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _load,
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              )
            else if (_skins.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'Nenhuma skin cadastrada para ${_activeModel.name} ainda.',
                    style: TextStyle(color: p.muted),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: ListenableBuilder(
                  listenable: widget.appState,
                  builder: (context, _) {
                    return SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final skin = _skins[index];
                          return SkinCard(
                            skin: skin,
                            config: cfg,
                            isSaved: widget.appState.isSkinSaved(skin.id),
                            onTap: () => widget.onOpenSkin(skin),
                            onToggleSave: () =>
                                widget.appState.toggleSaveSkin(skin),
                          );
                        },
                        childCount: _skins.length,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.82,
                      ),
                    );
                  },
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: _isLoadingMore
                      ? CircularProgressIndicator(color: p.accent)
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: GrauBannerAdSlot(
          adManager: widget.adManager,
          screenName: 'modelo',
        ),
      ),
    );
  }
}
