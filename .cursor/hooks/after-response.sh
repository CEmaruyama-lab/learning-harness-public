#!/bin/sh
# 学習設計ハーネス — Cursor afterAgentResponse hook（状態管理）
#
# Cursor の stop hook には assistant 本文も安定 transcript も渡らない。
# 一方 afterAgentResponse は stdin に {"text":"<assistant final text>"} を渡す。
# ここで assistant 実発話のマーカーだけを見てフラグファイルを更新し、
# stop hook はそのフラグの有無を見るだけにする（transcript パース不要・誤検出ゼロ）。
#
# フラグ: $CLAUDE_PROJECT_DIR/.cursor/.exit-pending（gitignore 済み・ランタイム）
#   立っている = 「修了済みだが出口フック未実行」。
#
# 可搬性: POSIX sh + grep/sed のみ（jq 不要）。

input=$(cat)
flag="${CLAUDE_PROJECT_DIR:-.}/.cursor/.exit-pending"

# --- text を抽出（JSON 文字列・改行はエスケープ済みのまま grep -F で当たる） ---
text=$(printf '%s' "$input" | sed -n 's/.*"text"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p')
[ -z "$text" ] && exit 0

# --- 出口記録(### 統合フェーズ)が出た → 完了。フラグを消す ---
if printf '%s' "$text" | grep -qF '### 統合フェーズ'; then
  rm -f "$flag"
  exit 0
fi

# --- 修了チェックリスト(■ 本日の達成)が出た → 出口フック待ち。フラグを立てる ---
if printf '%s' "$text" | grep -qF '■ 本日の達成'; then
  mkdir -p "${CLAUDE_PROJECT_DIR:-.}/.cursor" 2>/dev/null
  : > "$flag"
fi

exit 0
