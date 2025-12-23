import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import '../constants.dart';

/// ビジュアルノベル用シーンウィジェット
/// 固定レイアウト: 上部にシーン情報、中央にキャラクター、下部にテキスト
final sceneDisplayItem = CatalogItem(
  name: 'SceneDisplay',
  dataSchema: S.object(
    description: 'ビジュアルノベルのシーン。固定レイアウトで表示。',
    properties: {
      'backgroundType': S.string(
        description: '背景: classroom, hallway, rooftop, park, cafe, room, sunset, night, library, gym',
      ),
      'mood': S.string(
        description: '雰囲気: normal, romantic, tense, happy, sad, mysterious',
      ),
      'timeOfDay': S.string(
        description: '時間帯: morning, afternoon, evening, night',
      ),
      'location': S.string(description: '場所名（例: 教室、屋上）'),
      'time': S.string(description: '時間表示（例: 放課後、朝）'),
      'characterAreaChildId': S.string(description: 'キャラクター表示エリアの子要素ID（Row推奨）'),
      'textAreaChildId': S.string(description: 'テキストエリアの子要素ID（Column推奨）'),
    },
    required: ['backgroundType'],
  ),
  widgetBuilder: (context) {
    final json = context.data as Map<String, Object?>;
    final backgroundType = json['backgroundType'] as String? ?? 'classroom';
    final mood = json['mood'] as String? ?? 'normal';
    final timeOfDay = json['timeOfDay'] as String? ?? 'afternoon';
    final location = json['location'] as String?;
    final time = json['time'] as String?;
    final characterAreaChildId = json['characterAreaChildId'] as String?;
    final textAreaChildId = json['textAreaChildId'] as String?;

    return _SceneDisplayWidget(
      backgroundType: backgroundType,
      mood: mood,
      timeOfDay: timeOfDay,
      location: location,
      time: time,
      characterArea: characterAreaChildId != null
          ? context.buildChild(characterAreaChildId)
          : null,
      textArea: textAreaChildId != null
          ? context.buildChild(textAreaChildId)
          : null,
    );
  },
);

class _SceneDisplayWidget extends StatefulWidget {
  final String backgroundType;
  final String mood;
  final String timeOfDay;
  final String? location;
  final String? time;
  final Widget? characterArea;
  final Widget? textArea;

  const _SceneDisplayWidget({
    required this.backgroundType,
    required this.mood,
    required this.timeOfDay,
    this.location,
    this.time,
    this.characterArea,
    this.textArea,
  });

  @override
  State<_SceneDisplayWidget> createState() => _SceneDisplayWidgetState();
}

class _SceneDisplayWidgetState extends State<_SceneDisplayWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: getBackgroundGradient(
            widget.backgroundType,
            widget.mood,
            widget.timeOfDay,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 上部: シーン情報
              if (widget.location != null)
                Padding(
                  padding: const EdgeInsets.only(left: 50, top: 8, right: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _buildSceneInfo(),
                  ),
                ),

              // 中央: キャラクター表示エリア（Expanded）
              Expanded(
                flex: 3,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: widget.characterArea ?? const SizedBox.shrink(),
                  ),
                ),
              ),

              // 下部: テキスト＋選択肢エリア
              Container(
                constraints: const BoxConstraints(maxHeight: 280),
                child: SingleChildScrollView(
                  child: widget.textArea ?? const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSceneInfo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: GalgeColors.dialogueBg,
        borderRadius: BorderRadius.circular(4),
        border: Border(
          left: BorderSide(
            color: GalgeColors.goldLeaf.withValues(alpha: 0.5),
            width: 2,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '◆',
            style: TextStyle(
              color: GalgeColors.goldLeaf.withValues(alpha: 0.7),
              fontSize: 10,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            widget.location!,
            style: TextStyle(
              color: GalgeColors.parchment,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 1,
            ),
          ),
          if (widget.time != null) ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10),
              width: 1,
              height: 12,
              color: GalgeColors.glassBorder,
            ),
            Text(
              widget.time!,
              style: TextStyle(
                color: GalgeColors.softCream.withValues(alpha: 0.8),
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
