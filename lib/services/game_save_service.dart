import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// ゲームのセーブデータを管理するサービス
class GameSaveService {
  static const String _playerNameKey = 'player_name';
  static const String _saveDataKey = 'save_data';
  static const String _hasSaveKey = 'has_save';

  static GameSaveService? _instance;
  late SharedPreferences _prefs;

  GameSaveService._();

  static Future<GameSaveService> getInstance() async {
    if (_instance == null) {
      _instance = GameSaveService._();
      _instance!._prefs = await SharedPreferences.getInstance();
    }
    return _instance!;
  }

  /// プレイヤー名を保存
  Future<void> savePlayerName(String name) async {
    await _prefs.setString(_playerNameKey, name);
  }

  /// プレイヤー名を取得
  String? getPlayerName() {
    return _prefs.getString(_playerNameKey);
  }

  /// ゲームデータを保存
  Future<void> saveGame(GameSaveData data) async {
    final json = jsonEncode(data.toJson());
    await _prefs.setString(_saveDataKey, json);
    await _prefs.setBool(_hasSaveKey, true);
  }

  /// セーブデータが存在するか確認
  bool hasSaveData() {
    return _prefs.getBool(_hasSaveKey) ?? false;
  }

  /// ゲームデータを読み込み
  GameSaveData? loadGame() {
    final json = _prefs.getString(_saveDataKey);
    if (json == null) return null;

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return GameSaveData.fromJson(map);
    } catch (e) {
      return null;
    }
  }

  /// セーブデータを削除
  Future<void> deleteSave() async {
    await _prefs.remove(_saveDataKey);
    await _prefs.setBool(_hasSaveKey, false);
  }

  /// 全データをクリア
  Future<void> clearAll() async {
    await _prefs.clear();
  }
}

/// セーブデータのモデル
class GameSaveData {
  final String playerName;
  final String sceneDescription;
  final List<String> conversationHistory;
  final DateTime savedAt;

  GameSaveData({
    required this.playerName,
    required this.sceneDescription,
    required this.conversationHistory,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
    'playerName': playerName,
    'sceneDescription': sceneDescription,
    'conversationHistory': conversationHistory,
    'savedAt': savedAt.toIso8601String(),
  };

  factory GameSaveData.fromJson(Map<String, dynamic> json) => GameSaveData(
    playerName: json['playerName'] as String,
    sceneDescription: json['sceneDescription'] as String? ?? '',
    conversationHistory: (json['conversationHistory'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList() ?? [],
    savedAt: DateTime.parse(json['savedAt'] as String),
  );
}
