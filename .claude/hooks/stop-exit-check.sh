#!/bin/sh
# 学習設計ハーネス — Stop hook（非侵襲・出口チェック）
#
# 毎ターン発火するが、通常ターンでは即 exit 0 して一切 nag しない。
# 「先生モードの修了チェックリスト見出し(■ 本日の達成)が assistant 発話に出ているのに、
#  出口記録の見出し(### 統合フェーズ)がまだ無い」ときだけ、
#  exit-hook の実行を促して停止をブロックする。
#
# 重要: 検出は assistant 行(transcript 上の "type":"assistant")だけを対象にする。
#  起動時に Read される teacher-mode/SKILL.md など、ドキュメント本文は user 行
#  (tool_result)に載るため、ここでフィルタしないと「学習ゼロでも修了済み」と誤検出する。
#
# 可搬性: POSIX sh + grep/sed/tail のみ（jq 不要）。Windows は Git Bash 前提。

input=$(cat)

# --- ループ防止: 既にこの hook が継続を要求済みなら何もしない（空白許容） ---
printf '%s' "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0

# --- transcript_path を抽出（jq 不使用） ---
transcript=$(printf '%s' "$input" | sed -n 's/.*"transcript_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
[ -z "$transcript" ] && exit 0
[ -f "$transcript" ] || exit 0

# --- 直近のやり取りだけを見る（最終 assistant ターンが長くても見出しを取り落とさない窓） ---
recent=$(tail -n 400 "$transcript" 2>/dev/null) || exit 0

# --- assistant 発話行だけに絞る（Read した文書本文＝user 行の誤検出を防ぐ） ---
# 注: echo は transcript 内のリテラル \n を改行に変換し、assistant 行を分割して
#     見出しを取り落とす。printf '%s\n' を使い \n を解釈させない。
asst=$(printf '%s\n' "$recent" | grep '"type":"assistant"')

# --- 修了チェックリスト見出しが無ければ通常ターン → 何もしない ---
printf '%s\n' "$asst" | grep -q '■ 本日の達成' || exit 0

# --- 既に出口記録(### 統合フェーズ)が出ていれば完了済み → 何もしない ---
printf '%s\n' "$asst" | grep -q '### 統合フェーズ' && exit 0

# --- 修了したのに出口未実行 → 出口フックを促して停止をブロック ---
printf '{"decision":"block","reason":"学習が終了条件に達したようです。出口フック(.claude/skills/learning-harness/exit-hook.md)を実行し、実用/教養の分類・出口アクションの提案・thought_logs への記録を行ってから終了してください。"}'
exit 0
