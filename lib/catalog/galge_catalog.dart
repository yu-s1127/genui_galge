import 'package:genui/genui.dart';

import 'items/scene_display.dart';
import 'items/character_display.dart';
import 'items/dialogue_box.dart';

/// ギャルゲー用のカスタムCatalogItems
/// 本格的なビジュアルノベル風UIを生成

// 各アイテムを再エクスポート
export 'items/scene_display.dart';
export 'items/character_display.dart';
export 'items/dialogue_box.dart';
export 'constants.dart';

/// ギャルゲー用カタログを取得
Catalog getGalgeCatalog() {
  return CoreCatalogItems.asCatalog().copyWith([
    sceneDisplayItem,
    characterDisplayItem,
    dialogueBoxItem,
  ]);
}
