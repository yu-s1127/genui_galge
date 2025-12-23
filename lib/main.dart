import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/game_screen.dart';
import 'screens/name_input_screen.dart';
import 'services/game_save_service.dart';
import 'catalog/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  runApp(const GalgeApp());
}

class GalgeApp extends StatelessWidget {
  const GalgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '桜花学園',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE8A0B0),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'NotoSerifJP',
      ),
      home: const TitleScreen(),
    );
  }
}

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _petalController;
  late Animation<double> _fadeIn;
  late Animation<double> _titleSlide;
  GameSaveData? _saveData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _petalController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _fadeIn = CurvedAnimation(
      parent: _fadeController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    _titleSlide = CurvedAnimation(
      parent: _fadeController,
      curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic),
    );

    _fadeController.forward();
    _loadSaveData();
  }

  Future<void> _loadSaveData() async {
    final saveService = await GameSaveService.getInstance();
    if (saveService.hasSaveData()) {
      _saveData = saveService.loadGame();
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _petalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GalgeColors.inkBlack,
      body: Stack(
        children: [
          // 背景グラデーション（水彩風）
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF8F0E8), // 和紙の白
                  Color(0xFFF4E8E0), // 淡い桜
                  Color(0xFFE8D8D0), // 薄紅
                  Color(0xFFD8C8C0), // 桜鼠
                ],
                stops: [0.0, 0.3, 0.7, 1.0],
              ),
            ),
          ),

          // 和紙テクスチャ風オーバーレイ（シンプルなドットパターン）
          Positioned.fill(
            child: CustomPaint(
              painter: _WashiTexturePainter(),
            ),
          ),

          // 桜の花びらアニメーション
          ...List.generate(
            12,
            (i) => _SakuraPetal(controller: _petalController, index: i),
          ),

          // メインコンテンツ
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),

                // タイトルエリア
                AnimatedBuilder(
                  animation: _fadeController,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, 30 * (1 - _titleSlide.value)),
                    child: Opacity(opacity: _fadeIn.value, child: child),
                  ),
                  child: Column(
                    children: [
                      // 装飾ライン
                      _buildDecoLine(),
                      const SizedBox(height: 24),

                      // メインタイトル
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            Color(0xFF3C3836),
                            Color(0xFF5C4A44),
                            Color(0xFF3C3836),
                          ],
                        ).createShader(bounds),
                        child: const Text(
                          '桜花学園',
                          style: TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                            letterSpacing: 12,
                            height: 1.2,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // サブタイトル
                      Text(
                        '〜 恋する季節 〜',
                        style: TextStyle(
                          fontSize: 18,
                          color: GalgeColors.warmCharcoal.withValues(
                            alpha: 0.7,
                          ),
                          letterSpacing: 6,
                          fontStyle: FontStyle.italic,
                        ),
                      ),

                      const SizedBox(height: 32),
                      _buildDecoLine(),
                    ],
                  ),
                ),

                const Spacer(flex: 2),

                // ボタンエリア
                AnimatedBuilder(
                  animation: _fadeController,
                  builder: (context, child) =>
                      Opacity(opacity: _fadeIn.value, child: child),
                  child: Column(
                    children: [
                      // 続きからボタン（セーブデータがある場合のみ表示）
                      if (!_isLoading && _saveData != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _buildContinueButton(context),
                        ),
                      // はじめるボタン
                      _buildStartButton(context),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // フッター
                AnimatedBuilder(
                  animation: _fadeController,
                  builder: (context, child) =>
                      Opacity(opacity: _fadeIn.value * 0.6, child: child),
                  child: Text(
                    'Powered by GenUI & Gemini AI',
                    style: TextStyle(
                      fontSize: 11,
                      color: GalgeColors.warmCharcoal.withValues(alpha: 0.4),
                      letterSpacing: 1,
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDecoLine() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                GalgeColors.warmCharcoal.withValues(alpha: 0.3),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Icon(
          Icons.local_florist,
          size: 16,
          color: const Color(0xFFE8A0B0).withValues(alpha: 0.6),
        ),
        const SizedBox(width: 12),
        Container(
          width: 40,
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                GalgeColors.warmCharcoal.withValues(alpha: 0.3),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStartButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 60),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => const NameInputScreen(),
                transitionsBuilder: (_, animation, __, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
                transitionDuration: const Duration(milliseconds: 800),
              ),
            );
          },
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 48),
            decoration: BoxDecoration(
              border: Border.all(
                color: GalgeColors.warmCharcoal.withValues(alpha: 0.4),
                width: 1,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'はじめる',
                  style: TextStyle(
                    fontSize: 16,
                    color: GalgeColors.warmCharcoal,
                    letterSpacing: 8,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward,
                  size: 16,
                  color: GalgeColors.warmCharcoal.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContinueButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 60),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => GameScreen(
                  playerName: _saveData!.playerName,
                  savedData: _saveData,
                ),
                transitionsBuilder: (_, animation, __, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
                transitionDuration: const Duration(milliseconds: 800),
              ),
            );
          },
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 40),
            decoration: BoxDecoration(
              color: GalgeColors.warmCharcoal.withValues(alpha: 0.08),
              border: Border.all(
                color: GalgeColors.warmCharcoal.withValues(alpha: 0.3),
                width: 1,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.play_arrow,
                  size: 18,
                  color: GalgeColors.warmCharcoal.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 8),
                Text(
                  '続きから',
                  style: TextStyle(
                    fontSize: 14,
                    color: GalgeColors.warmCharcoal.withValues(alpha: 0.8),
                    letterSpacing: 4,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 和紙テクスチャ風ペインター
class _WashiTexturePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final paint = Paint()
      ..color = const Color(0xFF3C3836).withValues(alpha: 0.015)
      ..strokeWidth = 0.5;

    // 小さなドットを散りばめて和紙の質感を表現
    for (var i = 0; i < 500; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = 0.3 + random.nextDouble() * 0.7;
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// 桜の花びらウィジェット
class _SakuraPetal extends StatelessWidget {
  final AnimationController controller;
  final int index;

  const _SakuraPetal({required this.controller, required this.index});

  @override
  Widget build(BuildContext context) {
    final random = math.Random(index);
    final startX = random.nextDouble();
    final size = 8.0 + random.nextDouble() * 12;
    final duration = 0.6 + random.nextDouble() * 0.4;
    final delay = random.nextDouble();

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final t = ((controller.value + delay) % 1.0) / duration;
        if (t > 1.0) return const SizedBox();

        final screenSize = MediaQuery.of(context).size;
        final x = screenSize.width * (startX + math.sin(t * math.pi * 2) * 0.1);
        final y = screenSize.height * t * 1.2 - size;
        final rotation = t * math.pi * 2 + index;
        final opacity = t < 0.1 ? t * 10 : (t > 0.8 ? (1 - t) * 5 : 1.0);

        return Positioned(
          left: x,
          top: y,
          child: Transform.rotate(
            angle: rotation,
            child: Opacity(
              opacity: opacity.clamp(0.0, 0.4),
              child: Icon(
                Icons.spa,
                size: size,
                color: const Color(0xFFE8A0B0),
              ),
            ),
          ),
        );
      },
    );
  }
}
