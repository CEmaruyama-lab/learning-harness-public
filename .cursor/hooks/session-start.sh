#!/bin/sh
# 学習設計ハーネス — Cursor sessionStart hook
# Cursor は stdout の JSON {"additional_context": "..."} を会話の初期コンテキストに注入する。
# （Codex/Claude のプレーン stdout とは異なり JSON 出力が必要。）
# 起動・再開後に毎回、ハーネスの起動規律を再注入する。本体（先生モード）は改変しない。
#
# 注意: additional_context は JSON 文字列なので、本文に " や \ を含めないこと（現状は含まない）。

printf '%s' '{"additional_context":"[learning-harness] このリポジトリは学習設計ハーネスです。学習を始めるときは learning-harness skill を起動してください。起動時の分岐: ./.learning-harness.local.md があれば再開フロー(.cursor/skills/learning-harness/resume.md)、無ければオンボーディング(.cursor/skills/learning-harness/onboarding.md)。チェックポイントA〜D と出口は各 md を参照。本体(先生モード)は読むだけ・改変しない。学習完了(■ 本日の達成)後は必ず出口フック(.cursor/skills/learning-harness/exit-hook.md)を実行してから終了する。"}'

exit 0
