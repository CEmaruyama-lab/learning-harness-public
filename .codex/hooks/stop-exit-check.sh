#!/bin/sh
# 学習設計ハーネス — Codex CLI Stop hook（非侵襲・出口チェック）
#
# 毎ターン発火するが、通常ターンでは即 exit 0 して一切 nag しない。
# 「先生モードの修了チェックリスト見出し(■ 本日の達成)が assistant の最終発話に出ているのに、
#  出口記録の見出し(### 統合フェーズ)がまだ無い」ときだけ、
#  exit-hook の実行を促して停止をブロックする（Codex は reason を継続プロンプト化）。
#
# 重要: Codex の Stop hook は stdin の last_assistant_message に assistant の最終発話を渡す。
#  起動時に Read される teacher-mode/SKILL.md の本文(■ 本日の達成 を含む)はここに載らないため、
#  Claude 版のような transcript の assistant 行フィルタは不要で、誤検出も起きない。
#  Codex 公式は「transcript 形式は不安定な非公式インターフェイス」と明記しており、
#  transcript パースは避けて last_assistant_message のみを見る。
#
# 可搬性: POSIX sh + grep/sed のみ（jq 不要）。Windows は Git Bash 前提。

input=$(cat)

# --- ループ防止: 既にこの hook が継続を要求済みなら何もしない（空白許容） ---
printf '%s' "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0

# --- last_assistant_message を抽出（jq 不使用） ---
# JSON 文字列なので改行は \n にエスケープされている。マーカーは1行内の固定文字列なので
# エスケープ済みのまま grep -F で素直に当たる（改行復元は不要）。
last=$(printf '%s' "$input" | sed -n 's/.*"last_assistant_message"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p')
[ -z "$last" ] && exit 0

# --- 修了チェックリスト見出しが無ければ通常ターン → 何もしない ---
printf '%s' "$last" | grep -qF '■ 本日の達成' || exit 0

# --- 既に出口記録(### 統合フェーズ)が出ていれば完了済み → 何もしない ---
printf '%s' "$last" | grep -qF '### 統合フェーズ' && exit 0

# --- 修了したのに出口未実行 → 出口フックを促して停止をブロック ---
printf '{"decision":"block","reason":"学習が終了条件に達したようです。出口フック(.agents/skills/learning-harness/exit-hook.md)を実行し、実用/教養の分類・出口アクションの提案・thought_logs への記録を行ってから終了してください。"}'
exit 0
