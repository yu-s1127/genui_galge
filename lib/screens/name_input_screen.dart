import 'package:flutter/material.dart';
import '../catalog/constants.dart';
import '../services/game_save_service.dart';
import 'game_screen.dart';

/// 主人公の名前入力画面
class NameInputScreen extends StatefulWidget {
  const NameInputScreen({super.key});

  @override
  State<NameInputScreen> createState() => _NameInputScreenState();
}

class _NameInputScreenState extends State<NameInputScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  late AnimationController _fadeController;
  late Animation<double> _fadeIn;
  bool _isValid = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeIn = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();

    _nameController.addListener(_validateName);
  }

  void _validateName() {
    final name = _nameController.text.trim();
    setState(() {
      _isValid = name.isNotEmpty && name.length <= 10;
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _startGame() async {
    if (!_isValid) return;

    final name = _nameController.text.trim();
    final saveService = await GameSaveService.getInstance();
    await saveService.savePlayerName(name);

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => GameScreen(playerName: name),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GalgeColors.inkBlack,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF2C2420),
              Color(0xFF1C1917),
              Color(0xFF141210),
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeIn,
            child: Column(
              children: [
                const Spacer(flex: 2),

                // タイトル
                Text(
                  '◆',
                  style: TextStyle(
                    color: GalgeColors.goldLeaf.withValues(alpha: 0.6),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'あなたの名前は？',
                  style: TextStyle(
                    color: GalgeColors.parchment,
                    fontSize: 22,
                    letterSpacing: 4,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '主人公の名前を入力してください',
                  style: TextStyle(
                    color: GalgeColors.softCream.withValues(alpha: 0.6),
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),

                const SizedBox(height: 48),

                // 名前入力フィールド
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: Container(
                    decoration: BoxDecoration(
                      color: GalgeColors.nightShade,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: _isValid
                            ? GalgeColors.goldLeaf.withValues(alpha: 0.5)
                            : GalgeColors.glassBorder,
                        width: 1,
                      ),
                    ),
                    child: TextField(
                      controller: _nameController,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: GalgeColors.parchment,
                        fontSize: 20,
                        letterSpacing: 2,
                      ),
                      maxLength: 10,
                      decoration: InputDecoration(
                        hintText: '名前を入力',
                        hintStyle: TextStyle(
                          color: GalgeColors.mutedSilk.withValues(alpha: 0.5),
                          fontSize: 18,
                          letterSpacing: 2,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        counterText: '',
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 文字数カウンター
                Text(
                  '${_nameController.text.length}/10',
                  style: TextStyle(
                    color: GalgeColors.mutedSilk.withValues(alpha: 0.5),
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 48),

                // 決定ボタン
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 80),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _isValid ? 1.0 : 0.4,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _isValid ? _startGame : null,
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: _isValid
                                  ? GalgeColors.goldLeaf.withValues(alpha: 0.6)
                                  : GalgeColors.glassBorder,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '決定',
                                style: TextStyle(
                                  color: _isValid
                                      ? GalgeColors.goldLeaf
                                      : GalgeColors.mutedSilk,
                                  fontSize: 15,
                                  letterSpacing: 4,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: _isValid
                                    ? GalgeColors.goldLeaf.withValues(alpha: 0.7)
                                    : GalgeColors.mutedSilk.withValues(alpha: 0.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                // 戻るボタン
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    '戻る',
                    style: TextStyle(
                      color: GalgeColors.mutedSilk.withValues(alpha: 0.6),
                      fontSize: 13,
                      letterSpacing: 1,
                    ),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
