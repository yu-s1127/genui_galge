import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import '../constants.dart';

/// キャラクター表示（ビジュアルノベル風）
final characterDisplayItem = CatalogItem(
  name: 'CharacterDisplay',
  dataSchema: S.object(
    description: 'キャラクターを表示。複数配置時はRowで横並びに。',
    properties: {
      'name': S.string(description: 'キャラクター名'),
      'isActive': S.boolean(description: '話し中ならtrue（ハイライト表示）'),
    },
    required: ['name'],
  ),
  widgetBuilder: (context) {
    final json = context.data as Map<String, Object?>;
    final name = json['name'] as String? ?? '';
    final isActive = json['isActive'] as bool? ?? true;

    return _CharacterDisplayWidget(name: name, isActive: isActive);
  },
);

class _CharacterDisplayWidget extends StatelessWidget {
  final String name;
  final bool isActive;

  const _CharacterDisplayWidget({required this.name, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final themeColor = characterColors[name] ?? GalgeColors.roseGold;
    final imagePath = getCharacterImagePath(name);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: isActive ? 1.0 : 0.5,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 300),
        scale: isActive ? 1.0 : 0.95,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // キャラクター画像エリア
              Stack(
                children: [
                  // メインコンテナ
                  Container(
                    width: 240,
                    height: 360,
                    decoration: BoxDecoration(
                      // 繊細なグラデーション
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          themeColor.withValues(alpha: isActive ? 0.15 : 0.05),
                          themeColor.withValues(alpha: isActive ? 0.08 : 0.02),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      // アクティブ時は繊細な光彩
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: themeColor.withValues(alpha: 0.25),
                                blurRadius: 32,
                                spreadRadius: -2,
                              ),
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: _buildCharacterVisual(imagePath),
                    ),
                  ),

                  // アクティブ時の光のアクセント
                  if (isActive)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              themeColor.withValues(alpha: 0.6),
                              Colors.transparent,
                            ],
                          ),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // 名前タグ（和モダンスタイル）
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? GalgeColors.inkBlack.withValues(alpha: 0.9)
                      : GalgeColors.inkBlack.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(4),
                  border: Border(
                    bottom: BorderSide(
                      color: isActive
                          ? themeColor.withValues(alpha: 0.8)
                          : themeColor.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  name,
                  style: TextStyle(
                    color: isActive
                        ? GalgeColors.parchment
                        : GalgeColors.softCream.withValues(alpha: 0.7),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCharacterVisual(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return const SizedBox.shrink();
    }

    return Image.asset(
      imagePath,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return const SizedBox.shrink();
      },
    );
  }
}
