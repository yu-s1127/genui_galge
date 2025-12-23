import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import '../constants.dart';

/// ダイアログボックス（セリフ表示）- 和モダンデザイン
/// 同じキャラの連続セリフは配列で受け取り、内部状態で進行管理
/// 選択肢もこのコンポーネント内で管理し、全テキスト表示後に表示
final dialogueBoxItem = CatalogItem(
  name: 'DialogueBox',
  dataSchema: S.object(
    description: 'セリフを表示。textsに配列でセリフを渡すと内部で順番に表示。タップで次へ進む。選択肢がある場合はchoicesに配列で渡すと、全テキスト表示後に選択肢を表示。',
    properties: {
      'speaker': S.string(description: '話者名'),
      'texts': S.list(
        description: 'セリフの配列。同じキャラの連続セリフをまとめて渡す',
        items: S.string(description: 'セリフ'),
      ),
      'text': S.string(description: 'セリフ（単一の場合。textsが優先）'),
      'isNarration': S.boolean(description: 'ナレーションか'),
      'choices': S.list(
        description: '選択肢の配列。全テキスト表示後に表示される',
        items: S.string(description: '選択肢テキスト'),
      ),
    },
  ),
  widgetBuilder: (context) {
    final json = context.data as Map<String, Object?>;
    final speaker = json['speaker'] as String?;
    final isNarration = json['isNarration'] as bool? ?? false;

    List<String> texts;
    if (json['texts'] != null && json['texts'] is List) {
      texts = (json['texts'] as List).map((e) => e.toString()).toList();
    } else {
      final text = json['text'] as String? ?? '';
      texts = text.isNotEmpty ? [text] : [''];
    }

    List<String> choices = [];
    if (json['choices'] != null && json['choices'] is List) {
      choices = (json['choices'] as List).map((e) => e.toString()).toList();
    }

    // 安定したキーを生成（内容ベース、参照ベースではなく）
    final textsKey = texts.join('|');
    final choicesKey = choices.join('|');

    return _DialogueBoxWidget(
      key: ValueKey('${context.id}_${textsKey}_$choicesKey'),
      speaker: speaker,
      texts: texts,
      isNarration: isNarration,
      choices: choices,
      onContinue: () {
        context.dispatchEvent(UserActionEvent(
          name: 'continue',
          sourceComponentId: context.id,
          context: {'action': 'next'},
        ));
      },
      onChoiceSelected: (index, text) {
        context.dispatchEvent(UserActionEvent(
          name: 'choice_selected',
          sourceComponentId: context.id,
          context: {'choiceIndex': index, 'text': text},
        ));
      },
    );
  },
);

class _DialogueBoxWidget extends StatefulWidget {
  final String? speaker;
  final List<String> texts;
  final bool isNarration;
  final List<String> choices;
  final VoidCallback onContinue;
  final void Function(int index, String text) onChoiceSelected;

  const _DialogueBoxWidget({
    super.key,
    this.speaker,
    required this.texts,
    required this.isNarration,
    required this.choices,
    required this.onContinue,
    required this.onChoiceSelected,
  });

  bool get hasChoices => choices.isNotEmpty;

  @override
  State<_DialogueBoxWidget> createState() => _DialogueBoxWidgetState();
}

class _DialogueBoxWidgetState extends State<_DialogueBoxWidget>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  AnimationController? _choiceAnimController;
  int _charIndex = 0;
  bool _typingDone = false;
  int _currentTextIndex = 0;
  bool _showChoices = false;

  String get _currentText =>
      _currentTextIndex < widget.texts.length ? widget.texts[_currentTextIndex] : '';

  bool get _isLastText => _currentTextIndex >= widget.texts.length - 1;

  @override
  void initState() {
    super.initState();
    _startTypingAnimation();
  }

  void _startTypingAnimation() {
    final ms = math.max(_currentText.length * 25, 300);
    _controller = AnimationController(
      duration: Duration(milliseconds: ms),
      vsync: this,
    );
    _controller.addListener(() {
      final idx = (_currentText.length * _controller.value).floor();
      if (idx != _charIndex) setState(() => _charIndex = idx);
    });
    _controller.addStatusListener((s) {
      if (s == AnimationStatus.completed) setState(() => _typingDone = true);
    });
    _controller.forward();
  }

  void _goToNextText() {
    _controller.dispose();
    setState(() {
      _currentTextIndex++;
      _charIndex = 0;
      _typingDone = false;
    });
    _startTypingAnimation();
  }

  @override
  void dispose() {
    _controller.dispose();
    _choiceAnimController?.dispose();
    super.dispose();
  }

  void _showChoicesWithAnimation() {
    if (!widget.hasChoices) return;
    _choiceAnimController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    setState(() => _showChoices = true);
    _choiceAnimController!.forward();
  }

  void _onTap() {
    if (!_typingDone) {
      _controller.stop();
      setState(() {
        _charIndex = _currentText.length;
        _typingDone = true;
      });
    } else if (!_isLastText) {
      _goToNextText();
    } else if (widget.hasChoices && !_showChoices) {
      // 選択肢がある場合は、全テキスト完了後に選択肢を表示
      _showChoicesWithAnimation();
    } else if (!widget.hasChoices) {
      widget.onContinue();
    }
  }

  @override
  Widget build(BuildContext context) {
    final characterColor = widget.speaker != null
        ? (characterColors[widget.speaker] ?? GalgeColors.roseGold)
        : GalgeColors.mutedSilk;

    final showProgress = widget.texts.length > 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ダイアログボックス
        GestureDetector(
          onTap: _onTap,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Stack(
              children: [
                // メインダイアログ
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                  decoration: BoxDecoration(
                    // 半透明の墨色背景（すりガラス風）
                    color: GalgeColors.dialogueBg,
                    borderRadius: BorderRadius.circular(4),
                    // 統一された境界線（borderRadiusと併用するため同色が必要）
                    border: Border.all(
                      color: GalgeColors.glassBorder,
                      width: 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // テキスト本文
                      Text(
                        _currentText.substring(0, _charIndex),
                        style: TextStyle(
                          color: GalgeColors.parchment.withValues(alpha: 0.95),
                          fontSize: 15,
                          height: 1.8,
                          letterSpacing: 0.5,
                          fontStyle: widget.isNarration ? FontStyle.italic : FontStyle.normal,
                        ),
                      ),

                      // カーソル / 続きインジケーター
                      if (!_typingDone)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: _BlinkingCursor(color: characterColor),
                        )
                      else if (!_isLastText)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Center(child: _NextTextIndicator(color: characterColor)),
                        )
                      else if (widget.hasChoices && !_showChoices)
                        // 選択肢がある場合、タップで選択肢を表示
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Center(child: _ShowChoicesIndicator(color: characterColor)),
                        )
                      else if (!widget.hasChoices)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Center(child: _ContinueIndicator(color: characterColor)),
                        ),
                    ],
                  ),
                ),

                // 上部の金箔風アクセントライン
                Positioned(
                  top: 0,
                  left: 4,
                  right: 4,
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          GalgeColors.goldLeaf.withValues(alpha: 0.0),
                          GalgeColors.goldLeaf.withValues(alpha: 0.4),
                          GalgeColors.goldLeaf.withValues(alpha: 0.4),
                          GalgeColors.goldLeaf.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.2, 0.8, 1.0],
                      ),
                    ),
                  ),
                ),

                // 話者名タグ（左上に配置）
                if (widget.speaker != null && !widget.isNarration)
                  Positioned(
                    top: -1,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: GalgeColors.inkBlack,
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(4),
                          bottomRight: Radius.circular(4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 左側のキャラカラーアクセント
                          Container(
                            width: 2,
                            height: 14,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: characterColor.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                          Text(
                            widget.speaker!,
                            style: TextStyle(
                              color: characterColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1,
                            ),
                          ),
                          if (showProgress) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: characterColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Text(
                                '${_currentTextIndex + 1}/${widget.texts.length}',
                                style: TextStyle(
                                  color: characterColor.withValues(alpha: 0.7),
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // 選択肢（全テキスト表示後にフェードイン）
        if (_showChoices && widget.hasChoices)
          FadeTransition(
            opacity: _choiceAnimController!,
            child: _ChoiceButtonsInline(
              choices: widget.choices,
              onChoiceSelected: widget.onChoiceSelected,
            ),
          ),
      ],
    );
  }
}

/// 選択肢ボタン（DialogueBox内で使用）
class _ChoiceButtonsInline extends StatelessWidget {
  final List<String> choices;
  final void Function(int index, String text) onChoiceSelected;

  const _ChoiceButtonsInline({
    required this.choices,
    required this.onChoiceSelected,
  });

  @override
  Widget build(BuildContext context) {
    const numberSymbols = ['壱', '弐', '参'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < choices.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _InlineChoiceBtn(
                text: choices[i],
                symbol: numberSymbols[i % numberSymbols.length],
                index: i,
                onTap: () => onChoiceSelected(i, choices[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _InlineChoiceBtn extends StatefulWidget {
  final String text;
  final String symbol;
  final int index;
  final VoidCallback onTap;

  const _InlineChoiceBtn({
    required this.text,
    required this.symbol,
    required this.index,
    required this.onTap,
  });

  @override
  State<_InlineChoiceBtn> createState() => _InlineChoiceBtnState();
}

class _InlineChoiceBtnState extends State<_InlineChoiceBtn> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isActive = _pressed || _hovered;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: Stack(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: isActive
                    ? GalgeColors.warmCharcoal.withValues(alpha: 0.95)
                    : GalgeColors.dialogueBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: GalgeColors.glassBorder,
                  width: 0.5,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: GalgeColors.goldLeaf.withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isActive
                          ? GalgeColors.goldLeaf.withValues(alpha: 0.2)
                          : GalgeColors.inkBlack.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isActive
                            ? GalgeColors.goldLeaf.withValues(alpha: 0.5)
                            : GalgeColors.glassBorder,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        widget.symbol,
                        style: TextStyle(
                          color: isActive
                              ? GalgeColors.goldLeaf
                              : GalgeColors.mutedSilk,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      widget.text,
                      style: TextStyle(
                        color: isActive
                            ? GalgeColors.parchment
                            : GalgeColors.softCream,
                        fontSize: 14,
                        height: 1.4,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: isActive ? 1.0 : 0.4,
                    child: Text(
                      '▶',
                      style: TextStyle(
                        color: GalgeColors.goldLeaf,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: isActive ? 3 : 2,
                decoration: BoxDecoration(
                  color: isActive
                      ? GalgeColors.goldLeaf
                      : GalgeColors.goldLeaf.withValues(alpha: 0.3),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextTextIndicator extends StatefulWidget {
  final Color color;
  const _NextTextIndicator({required this.color});

  @override
  State<_NextTextIndicator> createState() => _NextTextIndicatorState();
}

class _NextTextIndicatorState extends State<_NextTextIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Opacity(
        opacity: 0.4 + (_ctrl.value * 0.4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '▼',
              style: TextStyle(
                color: GalgeColors.goldLeaf,
                fontSize: 10,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '次へ',
              style: TextStyle(
                color: GalgeColors.softCream,
                fontSize: 11,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 「選択肢を表示」インジケーター
class _ShowChoicesIndicator extends StatefulWidget {
  final Color color;
  const _ShowChoicesIndicator({required this.color});

  @override
  State<_ShowChoicesIndicator> createState() => _ShowChoicesIndicatorState();
}

class _ShowChoicesIndicatorState extends State<_ShowChoicesIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Opacity(
        opacity: 0.4 + (_ctrl.value * 0.4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '選択肢を表示',
              style: TextStyle(
                color: GalgeColors.softCream,
                fontSize: 11,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '▼',
              style: TextStyle(
                color: GalgeColors.goldLeaf,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueIndicator extends StatefulWidget {
  final Color color;
  const _ContinueIndicator({required this.color});

  @override
  State<_ContinueIndicator> createState() => _ContinueIndicatorState();
}

class _ContinueIndicatorState extends State<_ContinueIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Opacity(
        opacity: 0.4 + (_ctrl.value * 0.4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '続ける',
              style: TextStyle(
                color: GalgeColors.softCream,
                fontSize: 11,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '▶',
              style: TextStyle(
                color: GalgeColors.goldLeaf,
                fontSize: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlinkingCursor extends StatefulWidget {
  final Color color;
  const _BlinkingCursor({required this.color});

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Container(
        width: 2,
        height: 16,
        decoration: BoxDecoration(
          color: GalgeColors.goldLeaf.withValues(alpha: _ctrl.value * 0.8),
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}
