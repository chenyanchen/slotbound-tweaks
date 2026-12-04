-- 日本語。用語はゲームの日本語版に合わせる（レア度、シンボル、スロットマシン、刻印、コア……）。
-- 足りないキーは lang/en.lua にフォールバックする。
return {
  -- panel
  ["panel.hint"] = "Tab 切り替え   F8/Esc 閉じる",
  ["panel.tainted"] = "変更済み：再起動するまでランキングに送信されません。",
  ["panel.clean"] = "未変更：ランキングに送信されます。",

  -- shared
  ["on"] = "オン",
  ["off"] = "オフ",
  ["level"] = "Lv %d/%d",
  ["lock.battle"] = "戦闘中は変更できません。",
  ["lock.spinning"] = "スロットマシンが止まるまでお待ちください。",

  -- bar editor
  ["weights.loading"] = "ゲームの読み込みを待っています…",
  ["weights.help"] = "O これだけ   0 ゼロ   R リセット   E オン/オフ   白い目盛り：ゲームの初期値",

  -- slots + catalog
  ["picker.no_run"] = "ランを開始または再開すると編集できます。",
  ["picker.empty"] = "（空き）",
  ["picker.none"] = "（なし）",
  ["picker.all"] = "すべて",
  ["picker.hint"] = "金の角：所持中   緑の点：提示中",
  ["rarity.C"] = "ノーマル",
  ["rarity.U"] = "上級",
  ["rarity.R"] = "レア",
  ["rarity.L"] = "伝説",
  ["icon.gold"] = "ゴールド",
  ["icon.essence"] = "精髄",
  ["icon.joker"] = "ジョーカー",

  -- Symbol Weights
  ["tab.symbol_weights"] = "シンボルの重み",

  -- Unit Grades
  ["tab.unit_grades"] = "ユニットのレア度",
  ["unit_grades.note"] = "ゲームの確率と異なる間は天井が無効になります。",

  -- Items
  ["items.help"] = "枠、アイテムの順にクリック   Del 削除",
  ["items.slots"] = "アイテム枠  %d/%d",
  ["items.in_slot"] = "%s は既に %d 番目の枠にあります。",
  ["items.full"] = "アイテム枠がいっぱいです。",
  ["items.stage"] = "ステージ %d のアイテム",
  ["items.sold"] = "売り切れ",

  -- Cores
  ["cores.help"] = "枠、コアの順にクリック   Del 外す",
  ["cores.selection"] = "コア選択",
  ["cores.manual"] = "手動使用",
  ["cores.consumable"] = "消耗品",
  ["cores.active_slot"] = "%s は既に有効です（%d 番目の枠）。",
  ["cores.active"] = "%s は既に有効です。",
  ["cores.offered"] = "%s は既に提示されています。",
  ["cores.full"] = "コア枠がいっぱいです。",
  ["cores.add_failed"] = "%s を追加できませんでした。",
  ["cores.remove_failed"] = "%s を外せませんでした。",

  -- Imprints
  ["imprints.title"] = "刻印",
  ["imprints.modal"] = "先にゲームの刻印選択を済ませてください。",
  ["imprints.list"] = "ユニット %d の刻印枠  %d/%d",
  ["imprints.locked"] = "（ロック）",
  ["imprints.has"] = "このユニットは既に %s を持っています（%d 番目の枠）。",
  ["imprints.full"] = "このユニットの刻印枠がいっぱいです。",
  ["imprints.none"] = "刻印なし。",
  ["imprints.passes"] = "吸収されると渡す刻印：%s",

  -- Units (the tab: level and stars here, imprints above)
  ["units.help"] = "ユニット、枠、刻印の順にクリック   -/+ レベル   Del 外す",
  ["units.meta"] = "%s  ★%d/%d  Lv %d  刻印 %d/%d",
  ["units.lv"] = "Lv %d",
  ["units.next"] = "Lv %d で★%d（ゲームのクラス転職が開きます）",
  ["units.max_stars"] = "最大の★に到達しています。",
  ["units.promotion"] = "先にゲームのクラス転職を終えてください。",
  ["units.level_failed"] = "レベルを変更できませんでした。",

  -- Auto Battle
  ["tab.auto_battle"] = "自動戦闘",
  ["auto_battle.intro"] = "準備が整ったら自動で次の戦闘を開始します。",
  ["auto_battle.status_label"] = "状態",
  ["auto_battle.run_info"] = "ウェーブ %d   自動開始：%d",
  ["auto_battle.session_info"] = "今回の自動開始回数：%d",
  ["auto_battle.help"] = "E / Space オン/オフ",
  ["auto_battle.note"] = "選択画面、ショップ、運命石、吸収モード、このパネルが開いている間は自動で一時停止します。",
  ["auto_battle.status.off"] = "オフ。",
  ["auto_battle.status.unavailable"] = "ゲームの戦闘開始フックが見つかりません。",
  ["auto_battle.status.no_run"] = "ランの開始を待っています。",
  ["auto_battle.status.ended"] = "ラン終了。",
  ["auto_battle.status.battle"] = "戦闘中（ウェーブ %d）。",
  ["auto_battle.status.starting"] = "ウェーブ %d を開始中…",
  ["auto_battle.status.panel_open"] = "準備完了：パネルを閉じるとウェーブ %d を開始します。",
  ["auto_battle.status.tutorial"] = "チュートリアル中は一時停止。",
  ["auto_battle.status.paused"] = "一時停止中（メニューまたはオーバーレイ表示中）。",
  ["auto_battle.status.shop"] = "待機中：ショップが開いています。",
  ["auto_battle.status.stone"] = "待機中：運命石画面が開いています。",
  ["auto_battle.status.absorb"] = "待機中：吸収モードが有効です。",
  ["auto_battle.status.core"] = "待機中：コア選択が残っています。",
  ["auto_battle.status.promotion"] = "待機中：クラス転職が残っています。",
  ["auto_battle.status.imprint"] = "待機中：刻印選択が残っています。",
  ["auto_battle.status.awakening"] = "待機中：覚醒選択が残っています。",
  ["auto_battle.status.doors"] = "待機中：深淵の扉の選択が残っています。",
  ["auto_battle.status.targeting"] = "待機中：手動コアの対象選択中です。",
  ["auto_battle.status.spinning"] = "待機中：スロットマシンが回転中です。",
  ["auto_battle.status.busy"] = "演出の終了を待っています…",
}
