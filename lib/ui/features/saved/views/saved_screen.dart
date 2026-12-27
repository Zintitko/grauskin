import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:skins_pg2_flutter/data/services/app_review_service.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/ui/core/state/app_state_view_model.dart';
import 'package:skins_pg2_flutter/ui/core/theme/grau_theme.dart';
import 'package:skins_pg2_flutter/ui/core/widgets/grau_widgets.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({
    super.key,
    required this.appState,
    required this.reviewService,
    required this.onOpenSkin,
  });

  final AppStateViewModel appState;
  final AppReviewService reviewService;
  final ValueChanged<SkinItem> onOpenSkin;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final saved = appState.savedSkins;
        final cfg = appState.config;

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Salvos',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      saved.isEmpty
                          ? 'Toque no coração em qualquer skin para guardar aqui.'
                          : '${saved.length} ${saved.length == 1 ? 'skin salva' : 'skins salvas'} no dispositivo',
                      style: TextStyle(color: p.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            if (saved.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: p.s1,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.favorite_border_rounded,
                          size: 42,
                          color: p.muted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Nenhuma skin salva ainda',
                          style: TextStyle(
                            color: p.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Explore as skins de motos, carros e personagens e salve suas favoritas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final skin = saved[index];
                      return SkinCard(
                        skin: skin,
                        config: cfg,
                        isSaved: true,
                        onTap: () => onOpenSkin(skin),
                        onToggleSave: () => appState.toggleSaveSkin(skin),
                      );
                    },
                    childCount: saved.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.82,
                  ),
                ),
              ),

            // Settings & App Info
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 36),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preferências do App',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Material(
                      color: p.s1,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: p.border),
                      ),
                      child: Column(
                        children: [
                          SwitchListTile(
                            value: appState.isDark,
                            onChanged: (_) => appState.toggleTheme(),
                            title: Text(
                              'Tema escuro',
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              appState.isDark ? 'Ativado (#0b0c10)' : 'Claro',
                              style: TextStyle(color: p.muted, fontSize: 12.5),
                            ),
                            secondary: Icon(
                              appState.isDark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              color: p.accent,
                            ),
                          ),
                          Divider(height: 1, color: p.border),
                          ListTile(
                            leading: Icon(
                              Icons.cleaning_services_rounded,
                              color: p.accent,
                            ),
                            title: Text(
                              'Limpar cache de imagens e dados',
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onTap: () {
                              appState.clearCache();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Cache limpo com sucesso!'),
                                ),
                              );
                            },
                          ),
                          Divider(height: 1, color: p.border),
                          ListTile(
                            leading: Icon(
                              Icons.cloud_done_rounded,
                              color: appState.isUsingLiveConfig
                                  ? p.ok
                                  : p.warn,
                            ),
                            title: Text(
                              appState.isUsingLiveConfig
                                  ? 'Conectado ao servidor ao vivo'
                                  : 'Usando configuração offline',
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${cfg?.modelos.length ?? 0} modelos · skinsprojetograu2.top',
                              style: TextStyle(color: p.muted, fontSize: 12.5),
                            ),
                            trailing: IconButton(
                              icon: Icon(Icons.refresh_rounded, color: p.muted),
                              onPressed: () async {
                                await appState.refreshLiveMetadata();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Dados atualizados!'),
                                  ),
                                );
                              },
                            ),
                          ),
                          Divider(height: 1, color: p.border),
                          ListTile(
                            leading: Icon(
                              Icons.star_rate_rounded,
                              color: p.warn,
                            ),
                            title: Text(
                              'Avaliar na App Store',
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              'Deixe sua avaliação para apoiar o app',
                              style: TextStyle(color: p.muted, fontSize: 12.5),
                            ),
                            onTap: () => reviewService.openStoreListing(),
                          ),
                          Divider(height: 1, color: p.border),
                          ListTile(
                            leading: Icon(
                              Icons.open_in_new_rounded,
                              color: p.accent,
                            ),
                            title: Text(
                              'Enviar skin / Abrir portal web',
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              'https://skinsprojetograu2.top/app/',
                              style: TextStyle(color: p.muted, fontSize: 12),
                            ),
                            onTap: () => launchUrl(
                              Uri.parse('https://skinsprojetograu2.top/app/'),
                              mode: LaunchMode.externalApplication,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
