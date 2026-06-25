#!/bin/sh
# 学習設計ハーネス — Cursor stop hook（ソフト再催促）
#
# Cursor の stop はブロックできない。出力は {"followup_message":"..."} のみで、
# Cursor がそれを次のユーザーメッセージとして自動投入する（loop_limit で上限）。
# 硬い強制は .cursor/rules/harness-discipline.mdc(alwaysApply) が担い、これは安全網。
#
# afterAgentResponse が立てたフラグ($CLAUDE_PROJECT_DIR/.cursor/.exit-pending)があれば、
#   = 「修了済みだが出口フック未実行」なので、出口フックの実行を促す。
# 出口フックが走り ### 統合フェーズ が出れば afterAgentResponse がフラグを消すため自然収束する。

flag="${CLAUDE_PROJECT_DIR:-.}/.cursor/.exit-pending"

if [ -f "$flag" ]; then
  printf '%s' '{"followup_message":"学習が終了条件に達したようです。出口フック(.cursor/skills/learning-harness/exit-hook.md)を実行し、実用/教養の分類・出口アクションの提案・thought_logs への記録を行ってから終了してください。完了(### 統合フェーズ を記録)すると、この催促は止まります。"}'
fi

exit 0
