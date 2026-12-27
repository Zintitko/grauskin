import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:skins_pg2_flutter/domain/models/creator_profile.dart';
import 'package:skins_pg2_flutter/domain/models/grau_config.dart';
import 'package:skins_pg2_flutter/domain/models/notification_item.dart';
import 'package:skins_pg2_flutter/domain/models/ranking_item.dart';
import 'package:skins_pg2_flutter/domain/models/skin_item.dart';
import 'package:skins_pg2_flutter/domain/models/sticker_item.dart';

void main() {
  group('Domain model JSON parsing against real API payloads', () {
    test('parses bundled real GRAU_CONFIG fallback JSON', () {
      final raw = File('assets/data/grau_config_fallback.json').readAsStringSync();
      final cfg = GrauConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);

      expect(cfg.appName, 'Skins Projeto Grau 2');
      expect(cfg.areas.length, 2);
      expect(cfg.areas.map((a) => a.slug), containsAll(['veiculos', 'personagens']));
      expect(cfg.modelos.length, greaterThanOrEqualTo(30));

      final veiculosGroups = cfg.rootGroupsForArea('veiculos');
      expect(veiculosGroups.map((g) => g.slug), containsAll(['motos', 'carros']));

      final motos = cfg.childrenOf('motos');
      expect(motos, isNotEmpty);
      expect(cfg.findModel('rs1000')?.name, 'RS1000');
    });

    test('parses SkinItem & round-trips toJson', () {
      final payload = {
        'id': 1569,
        'titulo': 'YZ 250X Branco com Roxo',
        'descricao': 'By Zenx',
        'modelo': {'slug': 'tr250', 'nome': 'TR250'},
        'autor': {
          'id': 1,
          'nome': 'SkinsPG2',
          'icone': '4',
          'gorro': true,
          'foto': '',
        },
        'img': 'https://skinsprojetograu2.top/wp-content/uploads/grau-img/1569.webp',
        'img_p': 'https://skinsprojetograu2.top/wp-content/uploads/grau-img/1569-p.webp',
        'img_tipo': 'foto',
        'curtidas': 3,
        'downloads': 32,
        'views': 845,
        'curtiu': false,
        'status': 'publish',
        'data': '2026-12-26T18:22:17-03:00',
        'tamanho': 2859563,
        'url_download': 'https://skinsprojetograu2.top/?grau_download=1569',
        'arquivo_nome': 'yz-250x-branco-com-roxo.pg2moto',
        'ext': 'pg2moto',
        'link': 'https://skinsprojetograu2.top/app/#/skin/1569',
      };

      final skin = SkinItem.fromJson(payload);
      expect(skin.id, 1569);
      expect(skin.model?.slug, 'tr250');
      expect(skin.author.name, 'SkinsPG2');
      expect(skin.formattedSize, '2.73 MB');

      final roundTrip = SkinItem.fromJson(skin.toJson());
      expect(roundTrip.id, skin.id);
      expect(roundTrip.title, skin.title);
      expect(roundTrip.downloadUrl, skin.downloadUrl);
    });

    test('parses RankingResponse for criadores', () {
      final payload = {
        'tipo': 'criadores',
        'periodo': 'mes',
        'itens': [
          {
            'id': 471,
            'nome': 'biel_drak',
            'icone': '5',
            'gorro': true,
            'foto': 'https://skinsprojetograu2.top/wp-content/uploads/grau-perfis/471.jpg',
            'total': 8816,
            'skins': 37,
          },
        ],
      };

      final ranking = RankingResponse.fromJson(payload);
      expect(ranking.type, 'criadores');
      expect(ranking.creators.length, 1);
      expect(ranking.creators.first.totalDownloads, 8816);
      expect(ranking.creators.first.skinsCount, 37);
    });

    test('parses StickersCatalog and generates exact URLs', () {
      final payload = {
        'v': 319,
        'cats': [
          ['tanque', 'Tanque'],
          ['geral', 'Geral'],
        ],
        'itens': [
          [265, 'tanque', 2, 'q3ogwribys77', 1797805824],
        ],
      };

      final catalog = StickersCatalog.fromJson(payload);
      expect(catalog.categories.length, 2);
      final sticker = catalog.items.first;
      const base = 'https://skinsprojetograu2.top/wp-content/uploads/grau-adesivos/';
      expect(
        sticker.coverUrl(base),
        'https://skinsprojetograu2.top/wp-content/uploads/grau-adesivos/265-q3ogwribys77/capa.webp',
      );
      expect(
        sticker.partPreviewUrl(base, 2),
        'https://skinsprojetograu2.top/wp-content/uploads/grau-adesivos/265-q3ogwribys77/2.webp',
      );
      expect(
        sticker.partOriginalUrl(base, 1),
        'https://skinsprojetograu2.top/wp-content/uploads/grau-adesivos/265-q3ogwribys77/1.png',
      );
      expect(sticker.partFileName(2), 'adesivo-265-parte-2.png');
    });

    test('parses AppNotification and CreatorProfile', () {
      final notif = AppNotification.fromJson({
        'id': 13,
        'titulo': 'Saiu Skins para CRF250!',
        'texto': 'Baixe agora em nosso app',
        'link': '#/n/13/inicio',
        't': 1798211555,
      });
      expect(notif.id, 13);
      expect(notif.dateTime, isNotNull);

      final creator = CreatorProfile.fromJson({
        'id': 471,
        'nome': 'biel_drak',
        'icone': '5',
        'gorro': true,
        'foto': '',
        'total': 37,
        'desde': '2026',
        'bloqueado': false,
      });
      expect(creator.totalSkins, 37);
      expect(creator.since, '2026');
    });
  });
}
