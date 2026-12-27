import 'package:flutter/material.dart';

import 'package:skins_pg2_flutter/data/repositories/grau_repository.dart';
import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/domain/models/creator_profile.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/ad_widgets.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';

class CreatorProfileScreen extends StatefulWidget {
  const CreatorProfileScreen({
    super.key,
    required this.authorId,
    required this.authorName,
    required this.repository,
    required this.adManager,
    required this.appState,
    required this.onOpenSkin,
  });

  final int authorId;
  final String authorName;
  final GrauRepository repository;
  final AdManager adManager;
  final AppStateViewModel appState;
  final ValueChanged<SkinItem> onOpenSkin;

  @override
  State<CreatorProfileScreen> createState() => _CreatorProfileScreenState();
}

class _CreatorProfileScreenState extends State<CreatorProfileScreen> {
  final ScrollController _scrollController = ScrollController();

  CreatorProfile? _profile;
  List<SkinItem> _skins = [];
  int _page = 1;
  int _totalPages = 1;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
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
      final results = await Future.wait([
        widget.repository.getCreatorProfile(widget.authorId),
        widget.repository.getSkins(
          page: 1,
          perPage: 16,
          authorId: widget.authorId,
        ),
      ]);
      if (!mounted) return;
      final profile = results[0] as CreatorProfile;
      final paginated = results[1] as PaginatedSkins;
      setState(() {
        _profile = profile;
        _skins = paginated.items;
        _totalPages = paginated.totalPages;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível carregar o perfil do criador.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || _page >= _totalPages) return;
    setState(() => _isLoadingMore = true);
    try {
      final next = _page + 1;
      final paginated = await widget.repository.getSkins(
        page: next,
        perPage: 16,
        authorId: widget.authorId,
      );
      if (!mounted) return;
      setState(() {
        _page = next;
        _totalPages = paginated.totalPages;
        _skins = [..._skins, ...paginated.items];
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
    final medal = cfg?.medalForUser(widget.authorId);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '@${_profile?.name ?? widget.authorName}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: p.s1,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      CreatorAvatar(
                        name: _profile?.name ?? widget.authorName,
                        photoUrl: _profile?.photoUrl ?? '',
                        iconId: _profile?.iconId ?? '',
                        config: cfg,
                        size: 64,
                        medalRank: medal,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '@${_profile?.name ?? widget.authorName}',
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w800,
                                fontSize: 19,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_profile?.totalSkins ?? _skins.length} skins publicadas${_profile != null && _profile!.since.isNotEmpty ? ' · desde ${_profile!.since}' : ''}',
                              style: TextStyle(color: p.muted, fontSize: 13),
                            ),
                            if (medal != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: p.warnSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${medalEmoji(medal)} Top $medal Criador do Mês',
                                  style: TextStyle(
                                    color: p.warn,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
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
          screenName: 'autor',
        ),
      ),
    );
  }
}
