import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 和モダン × 少女漫画 カラーパレット
// 桜の季節をモチーフにした繊細で上品な配色
// ═══════════════════════════════════════════════════════════════════════════

/// ベースカラー（墨色系）
class GalgeColors {
  // 背景・ベース
  static const Color inkBlack = Color(0xFF1C1917);        // 墨色（最も暗い）
  static const Color nightShade = Color(0xFF292524);      // 夜の影
  static const Color warmCharcoal = Color(0xFF3C3836);    // 温かみのある炭色

  // テキスト
  static const Color parchment = Color(0xFFFAF7F2);       // 羊皮紙色（メインテキスト）
  static const Color softCream = Color(0xFFE7E0D8);       // 柔らかいクリーム
  static const Color mutedSilk = Color(0xFFA8A29E);       // 絹の灰色

  // アクセント
  static const Color goldLeaf = Color(0xFFD4A574);        // 金箔
  static const Color roseGold = Color(0xFFE8B4A8);        // ローズゴールド

  // UIエレメント
  static const Color dialogueBg = Color(0xE6201A17);      // ダイアログ背景
  static const Color glassBorder = Color(0x40FAF7F2);     // ガラス風ボーダー
}

/// キャラクターごとのテーマカラー（和の色名）
const Map<String, Color> characterColors = {
  '桜井美咲': Color(0xFFE8A0B0),  // 桜鼠（さくらねず）- 落ち着いた桜色
  '雪村凛': Color(0xFF9EB4D0),    // 薄縹（うすはなだ）- 淡い青
  '天野ひまり': Color(0xFFE8C49A), // 淡香（うすこう）- 温かみのある黄
};

/// キャラクターごとの画像パス（ローカルアセット）
const Map<String, String> characterImagePaths = {
  '桜井美咲': 'assets/characters/misaki.png',
  '雪村凛': 'assets/characters/rin.png',
  '天野ひまり': 'assets/characters/himari.png',
};

/// キャラクター画像のパスを取得
String? getCharacterImagePath(String name) {
  return characterImagePaths[name];
}

/// 背景グラデーションを取得（水彩画風）
LinearGradient getBackgroundGradient(String bg, String mood, String time) {
  // 時間帯による明度調整（より繊細に）
  final (double brightnessTop, double brightnessBottom) = switch (time) {
    'morning' => (1.0, 0.95),
    'afternoon' => (0.95, 0.85),
    'evening' => (0.6, 0.45),
    'night' => (0.25, 0.15),
    _ => (0.95, 0.85),
  };

  // 水彩画風の繊細なグラデーション（3色構成）
  final bgColors = <String, List<Color>>{
    'classroom': [
      const Color(0xFFF5EDE4),  // 温かい白
      const Color(0xFFE8DFD4),  // ベージュ
      const Color(0xFFD4C8BA),  // 淡い茶
    ],
    'hallway': [
      const Color(0xFFE8E4E0),  // 淡いグレー
      const Color(0xFFD8D2CC),  // 灰白
      const Color(0xFFC4BCB4),  // 温かいグレー
    ],
    'rooftop': [
      const Color(0xFFD4E4F0),  // 淡い空色
      const Color(0xFFC0D8E8),  // 水色
      const Color(0xFFA8C8DC),  // 空の青
    ],
    'park': [
      const Color(0xFFE4ECD8),  // 若葉色
      const Color(0xFFD0E0C4),  // 淡い緑
      const Color(0xFFB8D0A8),  // 柔らかい緑
    ],
    'cafe': [
      const Color(0xFFE4D8CC),  // コーヒークリーム
      const Color(0xFFD4C4B4),  // カフェオレ
      const Color(0xFFC0AE9C),  // モカ
    ],
    'room': [
      const Color(0xFFF0E8E4),  // 淡いピンクベージュ
      const Color(0xFFE4D8D4),  // 桜鼠
      const Color(0xFFD4C4C0),  // 薄桜
    ],
    'sunset': [
      const Color(0xFFF0D4C4),  // 夕焼け淡
      const Color(0xFFE8B8A0),  // 茜色淡
      const Color(0xFFD89878),  // 夕映え
    ],
    'night': [
      const Color(0xFF2C3040),  // 宵闇
      const Color(0xFF1E2430),  // 深夜
      const Color(0xFF141820),  // 漆黒
    ],
    'library': [
      const Color(0xFFE0D4C8),  // 古書色
      const Color(0xFFD0C0B0),  // 羊皮紙
      const Color(0xFFB8A894),  // アンティーク
    ],
    'gym': [
      const Color(0xFFF0E8D8),  // 体育館床
      const Color(0xFFE4D8C4),  // 淡い木目
      const Color(0xFFD4C4A8),  // 温かいベージュ
    ],
  };

  // ムードによる色調変化（水彩風に溶け込む）
  final moodColors = <String, List<Color>>{
    'romantic': [
      const Color(0xFFF4E0E4),  // 淡い桜
      const Color(0xFFE8D0D8),  // 薄紅
      const Color(0xFFDCC0CC),  // 桃花
    ],
    'tense': [
      const Color(0xFFD4D8DC),  // 鉛色
      const Color(0xFFC0C4C8),  // 曇天
      const Color(0xFFA8ACB4),  // 重い空
    ],
    'sad': [
      const Color(0xFFDCE0E4),  // 雨雲
      const Color(0xFFC8D0D8),  // 灰青
      const Color(0xFFB4BCC8),  // 憂鬱
    ],
    'mysterious': [
      const Color(0xFFD8D4E8),  // 藤紫淡
      const Color(0xFFC4C0DC),  // 薄藤
      const Color(0xFFACA8C8),  // 紫苑
    ],
  };

  var colors = moodColors[mood] ?? bgColors[bg] ?? bgColors['classroom']!;

  // 時間帯による明度調整
  colors = [
    Color.lerp(colors[0], GalgeColors.inkBlack, 1 - brightnessTop) ?? colors[0],
    Color.lerp(colors[1], GalgeColors.inkBlack, 1 - ((brightnessTop + brightnessBottom) / 2)) ?? colors[1],
    Color.lerp(colors[2], GalgeColors.inkBlack, 1 - brightnessBottom) ?? colors[2],
  ];

  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: colors,
    stops: const [0.0, 0.5, 1.0],
  );
}
