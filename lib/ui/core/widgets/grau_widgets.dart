import 'package:flutter/material.dart';

import '../../../domain/models/grau_config.dart';
import '../../../domain/models/skin_item.dart';
import '../theme/grau_theme.dart';

String formatCompactNumber(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
  return '$n';
}

String medalEmoji(int? rank) {
  switch (rank) {
    case 1:
      return '🥇';
    case 2:
      return '🥈';
    case 3:
      return '🥉';
    default:
      return '';
  }
}

class GrauNetworkImage extends StatelessWidget {
  const GrauNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.placeholderIcon = Icons.two_wheeler_rounded,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    Widget child;

    if (url.isEmpty) {
      child = Container(
        width: width,
        height: height,
        color: p.imgBg,
        alignment: Alignment.center,
        child: Icon(placeholderIcon, color: p.muted.withValues(alpha: 0.5), size: 28),
      );
    } else {
      child = Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        headers: const {'User-Agent': 'SkinsHubApp/1.0.2'},
        frameBuilder: (context, image, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) return image;
          return Container(
            width: width,
            height: height,
            color: p.imgBg,
            alignment: Alignment.center,
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: p.muted.withValues(alpha: 0.5),
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height,
          color: p.imgBg,
          alignment: Alignment.center,
          child: Icon(placeholderIcon, color: p.muted.withValues(alpha: 0.5), size: 28),
        ),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }
}

class CreatorAvatar extends StatelessWidget {
  const CreatorAvatar({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.iconId,
    required this.config,
    this.size = 28,
    this.medalRank,
  });

  final String name;
  final String photoUrl;
  final String iconId;
  final GrauConfig? config;
  final double size;
  final int? medalRank;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    final resolvedUrl = photoUrl.isNotEmpty
        ? photoUrl
        : (config?.avatarIconUrl(iconId) ?? '');

    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.accentSoft,
            border: Border.all(color: p.border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          child: resolvedUrl.isNotEmpty
              ? Image.network(
                  resolvedUrl,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  headers: const {'User-Agent': 'SkinsHubApp/1.0.2'},
                  errorBuilder: (_, _, _) => Text(
                    initial,
                    style: TextStyle(
                      color: p.accentText,
                      fontWeight: FontWeight.w800,
                      fontSize: size * 0.44,
                    ),
                  ),
                )
              : Text(
                  initial,
                  style: TextStyle(
                    color: p.accentText,
                    fontWeight: FontWeight.w800,
                    fontSize: size * 0.44,
                  ),
                ),
        ),
        if (medalRank != null && medalRank! >= 1 && medalRank! <= 3)
          Positioned(
            right: -4,
            bottom: -3,
            child: Text(
              medalEmoji(medalRank),
              style: TextStyle(fontSize: size * 0.45),
            ),
          ),
      ],
    );
  }
}

class AreaSelectorBar extends StatelessWidget {
  const AreaSelectorBar({
    super.key,
    required this.areas,
    required this.activeAreaSlug,
    required this.onSelectArea,
    this.onOpenStickers,
    this.stickersActive = false,
  });

  final List<AreaInfo> areas;
  final String activeAreaSlug;
  final ValueChanged<String> onSelectArea;
  final VoidCallback? onOpenStickers;
  final bool stickersActive;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    if (areas.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.s1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          for (int i = 0; i < areas.length; i++) ...[
            if (i == 1 && onOpenStickers != null) ...[
              const SizedBox(width: 4),
              Expanded(
                flex: 2,
                child: _AreaPill(
                  label: 'Adesivos',
                  subtitle: 'PNG',
                  iconUrl: '',
                  fallbackIcon: Icons.sticky_note_2_rounded,
                  active: stickersActive,
                  accentColor: p.warn,
                  onTap: onOpenStickers!,
                ),
              ),
              const SizedBox(width: 4),
            ] else if (i > 0)
              const SizedBox(width: 4),
            Expanded(
              flex: 3,
              child: _AreaPill(
                label: areas[i].name,
                subtitle: areas[i].subtitle,
                iconUrl: areas[i].iconUrl,
                fallbackIcon: areas[i].slug == 'personagens'
                    ? Icons.checkroom_rounded
                    : Icons.two_wheeler_rounded,
                active: !stickersActive && activeAreaSlug == areas[i].slug,
                accentColor: areas[i].slug == 'personagens'
                    ? const Color(0xFFFF4A4A)
                    : const Color(0xFF005FDB),
                onTap: () => onSelectArea(areas[i].slug),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AreaPill extends StatelessWidget {
  const _AreaPill({
    required this.label,
    required this.subtitle,
    required this.iconUrl,
    required this.fallbackIcon,
    required this.active,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final String iconUrl;
  final IconData fallbackIcon;
  final bool active;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    return Material(
      color: active ? accentColor : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconUrl.isNotEmpty)
                Image.network(
                  iconUrl,
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                  headers: const {'User-Agent': 'SkinsHubApp/1.0.2'},
                  errorBuilder: (_, _, _) => Icon(
                    fallbackIcon,
                    size: 18,
                    color: active ? Colors.white : p.muted,
                  ),
                )
              else
                Icon(
                  fallbackIcon,
                  size: 18,
                  color: active ? Colors.black : p.muted,
                ),
              const SizedBox(width: 6),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: active
                            ? (iconUrl.isEmpty ? Colors.black : Colors.white)
                            : p.text,
                      ),
                    ),
                    if (subtitle.isNotEmpty && iconUrl.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: active
                              ? Colors.white.withValues(alpha: 0.85)
                              : p.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SortChipsBar extends StatelessWidget {
  const SortChipsBar({
    super.key,
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  final String selected;
  final List<(String key, String label)> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              label: Text(options[i].$2),
              selected: selected == options[i].$1,
              onSelected: (_) => onSelected(options[i].$1),
              showCheckmark: false,
              backgroundColor: p.s1,
              selectedColor: p.accent,
              side: BorderSide(
                color: selected == options[i].$1 ? p.accent : p.border,
              ),
              labelStyle: TextStyle(
                color: selected == options[i].$1 ? Colors.white : p.text,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ModelTile extends StatelessWidget {
  const ModelTile({
    super.key,
    required this.model,
    required this.onTap,
    this.compact = false,
  });

  final VehicleModel model;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    return Material(
      color: p.s1,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: compact ? 112 : null,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: GrauNetworkImage(
                  url: model.imgSmall,
                  fit: BoxFit.contain,
                  placeholderIcon: Icons.two_wheeler_rounded,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                model.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              Text(
                '${model.total} ${model.total == 1 ? 'skin' : 'skins'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SkinCard extends StatelessWidget {
  const SkinCard({
    super.key,
    required this.skin,
    required this.config,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSave,
  });

  final SkinItem skin;
  final GrauConfig? config;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    final p = GrauPalette.of(context);
    final medal = config?.medalForUser(skin.author.id);

    return Material(
      color: p.s1,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GrauNetworkImage(
                      url: skin.previewImage,
                      fit: BoxFit.cover,
                    ),
                    if (skin.model != null && skin.model!.name.isNotEmpty)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            skin.model!.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.58),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onToggleSave,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              isSaved
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 16,
                              color: isSaved ? p.danger : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skin.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${medal != null ? '${medalEmoji(medal)} ' : ''}@${skin.author.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.muted, fontSize: 11.5),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.download_rounded, size: 12, color: p.muted),
                        const SizedBox(width: 2),
                        Text(
                          formatCompactNumber(skin.downloads),
                          style: TextStyle(
                            color: p.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
