import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:genui_google_generative_ai/genui_google_generative_ai.dart';
import 'package:google_cloud_gax/gax.dart' show StatusException;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../catalog/galge_catalog.dart';
import '../services/game_save_service.dart';

class GameScreen extends StatefulWidget {
  /// プレイヤー名（必須）
  final String playerName;

  /// ロードしたセーブデータ（続きから再開する場合）
  final GameSaveData? savedData;

  const GameScreen({
    super.key,
    required this.playerName,
    this.savedData,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GenUiManager _genUiManager;
  late final GenUiConversation _genUiConversation;
  final List<String> _surfaceIds = [];
  final List<String> _conversationHistory = [];
  bool _isLoading = true;
  String? _error;
  String _currentSceneDescription = '';

  // リトライ関連
  String? _lastRequestMessage;
  int _retryCount = 0;
  static const int _maxRetries = 3;
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();
    _initializeGenUI();
  }

  /// プレイヤー名を含むシステム指示を生成
  String _buildSystemInstruction() {
    return _getSystemInstruction(widget.playerName);
  }

  void _initializeGenUI() {
    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      if (apiKey == null ||
          apiKey.isEmpty ||
          apiKey == 'your_gemini_api_key_here') {
        setState(() {
          _error = 'Gemini APIキーが設定されていません。\n.envファイルにGEMINI_API_KEYを設定してください。';
          _isLoading = false;
        });
        return;
      }

      final catalog = getGalgeCatalog();
      _genUiManager = GenUiManager(catalog: catalog);

      final contentGenerator = GoogleGenerativeAiContentGenerator(
        catalog: catalog,
        systemInstruction: _buildSystemInstruction(),
        apiKey: apiKey,
        modelName: 'models/gemini-3-flash-preview',
      );

      _genUiConversation = GenUiConversation(
        genUiManager: _genUiManager,
        contentGenerator: contentGenerator,
        onSurfaceAdded: _onSurfaceAdded,
        onSurfaceDeleted: _onSurfaceDeleted,
        onTextResponse: _onTextResponse,
        onError: _handleError,
      );

      setState(() => _isLoading = false);

      // ゲーム開始
      _startGame();
    } catch (e) {
      setState(() {
        _error = 'エラーが発生しました: $e';
        _isLoading = false;
      });
    }
  }

  void _startGame() {
    _retryCount = 0;
    if (widget.savedData != null) {
      // セーブデータから再開
      _conversationHistory.addAll(widget.savedData!.conversationHistory);
      _currentSceneDescription = widget.savedData!.sceneDescription;

      _lastRequestMessage =
          '以下の状況からゲームを再開してください：\n'
          '${widget.savedData!.sceneDescription}\n\n'
          '続きのシーンを表示してください。';
    } else {
      // 新規ゲーム開始
      _lastRequestMessage = 'ゲームを開始してください。最初のシーンを表示してください。';
    }
    _sendRequest(_lastRequestMessage!);
  }

  void _sendRequest(String message) {
    _lastRequestMessage = message;
    _genUiConversation.sendRequest(UserMessage.text(message));
  }

  void _handleError(dynamic error) {
    final errorObj = error.error ?? error;
    debugPrint('GenUI Error: $errorObj');

    // StatusExceptionの場合、型とステータスコードで判定
    final bool isRateLimited;
    final bool isOverloaded;

    if (errorObj is StatusException) {
      // HTTP 429 = Too Many Requests (レートリミット)
      // HTTP 403 + quota = クォータ超過
      final statusCode = errorObj.statusCode;
      final message = errorObj.message;
      isRateLimited = statusCode == 429 ||
          (statusCode == 403 && message.toLowerCase().contains('quota'));
      // HTTP 503 = Service Unavailable (一時的過負荷)
      isOverloaded = !isRateLimited && (statusCode == 503 || message.contains('overloaded'));
    } else {
      // StatusException以外のエラーはメッセージで判定
      final errorMessage = errorObj.toString();
      isRateLimited = errorMessage.contains('Quota exceeded') ||
          (errorMessage.contains('exceeded') && errorMessage.contains('quota'));
      isOverloaded = !isRateLimited && errorMessage.contains('overloaded');
    }

    if (isOverloaded && _retryCount < _maxRetries && _lastRequestMessage != null) {
      // 自動リトライ（指数バックオフ）
      _retryCount++;
      final delay = Duration(seconds: 2 * _retryCount);

      if (mounted) {
        setState(() => _isRetrying = true);
      }

      debugPrint('Retrying in ${delay.inSeconds}s (attempt $_retryCount/$_maxRetries)');

      Future.delayed(delay, () {
        if (mounted && _lastRequestMessage != null) {
          setState(() => _isRetrying = false);
          _sendRequest(_lastRequestMessage!);
        }
      });
    } else {
      // リトライ上限に達した、または他のエラー
      if (mounted) {
        setState(() => _isRetrying = false);
        _showRetryDialog(errorObj.toString());
      }
    }
  }

  void _showRetryDialog(String errorMessage) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: GalgeColors.inkBlack,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off,
                color: GalgeColors.roseGold.withValues(alpha: 0.8),
                size: 40,
              ),
              const SizedBox(height: 16),
              Text(
                'サーバーが混雑しています',
                style: TextStyle(
                  color: GalgeColors.parchment,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'しばらく待ってからリトライしてください',
                style: TextStyle(
                  color: GalgeColors.softCream.withValues(alpha: 0.7),
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: Text(
                      '閉じる',
                      style: TextStyle(
                        color: GalgeColors.mutedSilk,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _retryCount = 0;
                      if (_lastRequestMessage != null) {
                        _sendRequest(_lastRequestMessage!);
                      }
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: GalgeColors.goldLeaf.withValues(alpha: 0.2),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                    child: Text(
                      'リトライ',
                      style: TextStyle(
                        color: GalgeColors.goldLeaf,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveGame() async {
    try {
      final saveService = await GameSaveService.getInstance();
      final saveData = GameSaveData(
        playerName: widget.playerName,
        sceneDescription: _currentSceneDescription,
        conversationHistory: _conversationHistory,
        savedAt: DateTime.now(),
      );
      await saveService.saveGame(saveData);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'セーブしました',
            style: TextStyle(color: GalgeColors.parchment),
          ),
          backgroundColor: GalgeColors.nightShade,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('セーブに失敗しました: $e'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    }
  }

  void _onSurfaceAdded(SurfaceAdded update) {
    if (!mounted) return;
    setState(() => _surfaceIds.add(update.surfaceId));
  }

  void _onSurfaceDeleted(SurfaceRemoved update) {
    if (!mounted) return;
    setState(() => _surfaceIds.remove(update.surfaceId));
  }

  void _onTextResponse(String text) {
    debugPrint('AI Text Response: $text');
    // 会話履歴とシーン説明を更新
    _conversationHistory.add(text);
    if (text.isNotEmpty) {
      _currentSceneDescription = text;
    }
  }

  @override
  void dispose() {
    if (!_isLoading && _error == null) {
      _genUiConversation.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: GalgeColors.inkBlack,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 和モダンなローディングインジケーター
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  color: GalgeColors.goldLeaf.withValues(alpha: 0.8),
                  strokeWidth: 2,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                '準備中',
                style: TextStyle(
                  color: GalgeColors.softCream,
                  fontSize: 14,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: GalgeColors.inkBlack,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: GalgeColors.roseGold.withValues(alpha: 0.8),
                  size: 48,
                ),
                const SizedBox(height: 24),
                Text(
                  _error!,
                  style: TextStyle(
                    color: GalgeColors.softCream,
                    fontSize: 14,
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _error = null;
                    });
                    _initializeGenUI();
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    side: BorderSide(
                      color: GalgeColors.goldLeaf.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  child: Text(
                    '再試行',
                    style: TextStyle(
                      color: GalgeColors.goldLeaf,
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

    return Scaffold(
      backgroundColor: GalgeColors.inkBlack,
      body: Stack(
        children: [
          // GenUIで生成されたUI
          if (_surfaceIds.isNotEmpty)
            ...List.generate(
              _surfaceIds.length,
              (index) => GenUiSurface(
                host: _genUiConversation.host,
                surfaceId: _surfaceIds[index],
              ),
            )
          else
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      color: GalgeColors.goldLeaf.withValues(alpha: 0.7),
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'ストーリーを紡いでいます',
                    style: TextStyle(
                      color: GalgeColors.softCream.withValues(alpha: 0.8),
                      fontSize: 13,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),

          // メニューボタン
          Positioned(
            top: 44,
            left: 16,
            child: Container(
              decoration: BoxDecoration(
                color: GalgeColors.dialogueBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: GalgeColors.glassBorder, width: 0.5),
              ),
              child: IconButton(
                icon: Icon(Icons.menu, color: GalgeColors.softCream, size: 22),
                onPressed: _showMenu,
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              ),
            ),
          ),

          // 処理中・リトライ中インジケーター
          Positioned(
            top: 44,
            right: 16,
            child: ValueListenableBuilder<bool>(
              valueListenable: _genUiConversation.isProcessing,
              builder: (context, isProcessing, child) {
                final showIndicator = isProcessing || _isRetrying;
                if (!showIndicator) return const SizedBox.shrink();
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: GalgeColors.dialogueBg,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: _isRetrying
                          ? GalgeColors.roseGold.withValues(alpha: 0.5)
                          : GalgeColors.glassBorder,
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: _isRetrying
                              ? GalgeColors.roseGold.withValues(alpha: 0.8)
                              : GalgeColors.goldLeaf.withValues(alpha: 0.7),
                          strokeWidth: 2,
                        ),
                      ),
                      if (_isRetrying) ...[
                        const SizedBox(width: 8),
                        Text(
                          'リトライ中...',
                          style: TextStyle(
                            color: GalgeColors.softCream.withValues(alpha: 0.8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: GalgeColors.inkBlack,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      ),
      builder: (context) => Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: GalgeColors.goldLeaf.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ドラッグハンドル
            Container(
              width: 40,
              height: 3,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: GalgeColors.mutedSilk.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _buildMenuItem(
              icon: Icons.save,
              label: 'セーブ',
              onTap: () {
                Navigator.pop(context);
                _saveGame();
              },
            ),
            const SizedBox(height: 8),
            _buildMenuItem(
              icon: Icons.refresh,
              label: '最初からやり直す',
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _surfaceIds.clear();
                  _conversationHistory.clear();
                  _currentSceneDescription = '';
                });
                _startGame();
              },
            ),
            const SizedBox(height: 8),
            _buildMenuItem(
              icon: Icons.home,
              label: 'タイトルに戻る',
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
            const SizedBox(height: 8),
            _buildMenuItem(
              icon: Icons.info_outline,
              label: 'このゲームについて',
              onTap: () {
                Navigator.pop(context);
                _showAboutDialog();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: GalgeColors.goldLeaf.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: GalgeColors.softCream.withValues(alpha: 0.7),
                size: 20,
              ),
              const SizedBox(width: 16),
              Text(
                label,
                style: TextStyle(
                  color: GalgeColors.parchment,
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: GalgeColors.inkBlack,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: GalgeColors.goldLeaf.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '◆',
                    style: TextStyle(
                      color: GalgeColors.goldLeaf.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '桜花学園について',
                    style: TextStyle(
                      color: GalgeColors.parchment,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'このゲームはFlutterのGenUIパッケージを使用して、'
                'AIがリアルタイムでストーリーとUIを生成するビジュアルノベルです。\n\n'
                'あなたの選択によってストーリーが変化します。',
                style: TextStyle(
                  color: GalgeColors.softCream.withValues(alpha: 0.85),
                  fontSize: 13,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    side: BorderSide(
                      color: GalgeColors.goldLeaf.withValues(alpha: 0.4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  child: Text(
                    '閉じる',
                    style: TextStyle(
                      color: GalgeColors.goldLeaf,
                      fontSize: 13,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// AIへのシステム指示（プレイヤー名を含む）
String _getSystemInstruction(String playerName) => '''
あなたは日本の学園ラブコメディ風ビジュアルノベル（ギャルゲー）のゲームマスターです。
プレイヤーに魅力的な恋愛ストーリーを提供してください。

## 設定
- 舞台: 私立桜花学園（高校）
- 季節: 春（桜の季節）
- 主人公: $playerName（転校してきたばかりの男子高校生）
- ヒロインたちは主人公を「$playerNameくん」や「$playerName」と呼ぶ
- ヒロイン:
  - 桜井美咲（さくらい みさき）- 明るく元気なクラスメイト。ピンク色がテーマカラー。
  - 雪村凛（ゆきむら りん）- クールで知的な図書委員。青色がテーマカラー。
  - 天野ひまり（あまの ひまり）- おっとり系の幼なじみ。オレンジ色がテーマカラー。

## 必須のUI構造（厳守）

各シーンは必ず以下の構造で生成してください：

```
SceneDisplay（ルート）
├── location: 場所名
├── time: 時間帯
├── characterAreaChildId → Row
│   └── CharacterDisplay（1〜3人）
└── textAreaChildId → DialogueBox（選択肢はchoicesプロパティで指定）
```

### SceneDisplay（必須・ルート要素）
固定レイアウトのシーンコンテナ。上部に場所・時間、中央にキャラクター、下部にテキストを表示。
- backgroundType: classroom, hallway, rooftop, park, cafe, room, sunset, night, library, gym
- mood: normal, romantic, tense, happy, sad, mysterious
- timeOfDay: morning, afternoon, evening, night
- location: 場所名（例: 教室、屋上）
- time: 時間表示（例: 放課後、朝）
- characterAreaChildId: キャラクター表示エリア（Rowを指定）
- textAreaChildId: テキストエリア（DialogueBoxを直接指定）

### CharacterDisplay
キャラクターの立ち絵。Rowの中に配置。
- name: キャラクター名（桜井美咲、雪村凛、天野ひまり）
- emotion: happy, sad, angry, surprised, shy, normal, love
- isActive: true/false（**重要**: DialogueBoxのspeakerと同じキャラクターのみtrue、他は必ずfalse）

### DialogueBox
セリフを表示。同じキャラの連続セリフは配列で渡す。タップで次のセリフへ進み、全て表示後に次のシーンへ。
選択肢がある場合はchoicesプロパティで渡し、全テキスト表示後に選択肢がフェードインで表示される。
- speaker: 話者名（ナレーション時は省略）
- texts: セリフの配列（例: ["おはよう！", "今日もいい天気だね", "一緒に学校行こう？"]）
- text: 単一セリフの場合（textsが優先）
- isNarration: true/false
- choices: 選択肢の配列（例: ["美咲と話す", "凛と話す", "ひまりと話す"]）。最大3つ。

**重要**:
- 同じキャラクターが連続で話す場合は、必ずtexts配列を使って1つのDialogueBoxにまとめること。
- 選択肢はDialogueBoxのchoicesプロパティで指定すること（ChoiceButtonsは使用しない）。
- 選択肢は全てのセリフが表示された後に表示される。

## 生成例

```json
{
  "type": "SceneDisplay",
  "backgroundType": "classroom",
  "mood": "normal",
  "timeOfDay": "morning",
  "location": "教室",
  "time": "朝",
  "characterAreaChildId": "chars",
  "textAreaChildId": "text"
}
```
characterAreaChildIdには、Rowを配置し、その中にCharacterDisplayを入れる。
textAreaChildIdには、DialogueBoxを直接配置する。選択肢はDialogueBoxのchoicesプロパティで指定。

## ルール
1. 必ずSceneDisplayをルートにし、characterAreaChildIdとtextAreaChildIdを指定
2. キャラクターはRowの中に配置（横並び）
3. 選択肢はDialogueBoxのchoicesプロパティで指定（ChoiceButtonsは使わない）
4. 各レスポンスで新しいsurfaceIdを使用
5. キャラクターの性格を反映したセリフ：
   - 美咲: 「〜だよね！」「すごーい！」
   - 凛: 「〜ですね」「そうかもしれません」
   - ひまり: 「〜かな」「えへへ」

## プレイヤーの選択・入力の扱い（重要）
- プレイヤーが選択した選択肢のテキストを、そのままヒロインやキャラクターのセリフとして表示してはいけません
- プレイヤーの選択肢は「プレイヤーがその行動を取った」という意味であり、セリフではありません
- 例えば、プレイヤーが「話しかける」を選んだ場合：
  ❌ NG: speaker: "桜井美咲", text: "話しかける"
  ✅ OK: speaker: "桜井美咲", text: "あ、$playerNameくん！どうしたの？"
- プレイヤーのアクションに対して、ヒロインが自然に反応するセリフを生成してください
- DialogueBoxのspeakerは必ずヒロインの名前（桜井美咲、雪村凛、天野ひまり）またはナレーション用に省略のいずれかにしてください

${GenUiPromptFragments.basicChat}
''';
