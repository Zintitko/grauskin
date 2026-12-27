import 'dart:async';

import 'package:flutter/material.dart';

import 'package:skins_pg2_flutter/data/services/ad_manager.dart';
import 'package:skins_pg2_flutter/domain/models/grau_config.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';
import '../view_models/search_view_model.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.appState,
    required this.viewModel,
    required this.adManager,
    required this.onOpenSkin,
    required this.onOpenModel,
    required this.onAreaChanged,
  });

  final AppStateViewModel appState;
  final SearchViewModel viewModel;
  final AdManager adManager;
  final ValueChanged<SkinItem> onOpenSkin;
  final ValueChanged<VehicleModel> onOpenModel;
  final ValueChanged<String> onAreaChanged;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      widget.viewModel.loadMore();
    }
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      widget.viewModel.search(value, area: widget.appState.activeArea);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.appState, widget.viewModel]),
      builder: (context, _) {
        final cfg = widget.appState.config;
        final activeArea = widget.appState.activeArea;
        final vm = widget.viewModel;
        final rootGroups = cfg?.rootGroupsForArea(activeArea) ?? const [];

        return CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Buscar',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (cfg != null && cfg.areas.length >= 2) ...[
                      AreaSelectorBar(
                        areas: cfg.areas,
                        activeAreaSlug: activeArea,
                        onSelectArea: (slug) {
                          widget.onAreaChanged(slug);
                          vm.setArea(slug);
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _controller,
                      onChanged: _onQueryChanged,
                      onSubmitted: (v) {
                        if (v.trim().isNotEmpty) {
                          widget.adManager
                              .trackActionAndMaybeShowInterstitial('busca');
                        }
                        vm.search(v, area: activeArea);
                      },
                      textInputAction: TextInputAction.search,
                      style: TextStyle(color: p.text),
                      decoration: InputDecoration(
                        hintText: 'Buscar skin, moto, carro ou roupa...',
                        hintStyle: TextStyle(color: p.muted),
                        prefixIcon: Icon(Icons.search_rounded, color: p.muted),
                        suffixIcon: _controller.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.close_rounded, color: p.muted),
                                onPressed: () {
                                  _controller.clear();
                                  vm.clear();
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: p.s1,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: p.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: p.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: p.accent, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Search results
            if (vm.query.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Resultados para "${vm.query}"',
                    style: TextStyle(
                      color: p.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              if (vm.isSearching)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                  ),
                )
              else if (vm.results.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.search_off_rounded, size: 42, color: p.muted),
                        const SizedBox(height: 8),
                        Text(
                          'Nada encontrado para "${vm.query}".',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: p.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tente outro nome ou escolha um modelo abaixo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final skin = vm.results[index];
                        return SkinCard(
                          skin: skin,
                          config: cfg,
                          isSaved: widget.appState.isSkinSaved(skin.id),
                          onTap: () => widget.onOpenSkin(skin),
                          onToggleSave: () =>
                              widget.appState.toggleSaveSkin(skin),
                        );
                      },
                      childCount: vm.results.length,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.82,
                    ),
                  ),
                ),
              if (vm.isLoadingMore)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],

            // Categorized Models directory
            for (final group in rootGroups) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        group.name,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onOpenModel(group),
                        child: Text(
                          '${group.allLabel} (${group.total})',
                          style: TextStyle(
                            color: p.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Builder(
                builder: (context) {
                  final children = cfg?.childrenOf(group.slug) ?? const [];
                  final items = children.isNotEmpty ? children : [group];
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final m = items[index];
                          return ModelTile(
                            model: m,
                            onTap: () => widget.onOpenModel(m),
                          );
                        },
                        childCount: items.length,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.88,
                      ),
                    ),
                  );
                },
              ),
            ],

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        );
      },
    );
  }
}
