# 移植ガイド — Cursor / Codex CLI への移植設計

> 本パッケージ（Claude Code 用「学習設計ハーネス」）を **Cursor** および **OpenAI Codex CLI** に移植するための設計メモ。
> 各ツールの仕様は公式ドキュメントで確認済み（2026年6月時点）。出典は末尾。

## 結論（先に）

- **Codex CLI → ほぼロスレスで移植できる。** Codex のフックは Claude Code のほぼクローン（`SessionStart` のマッチャー名 `startup/resume/clear/compact` まで同一、`Stop` も `decision:block`＋`reason`）。「ブレーキを仕組みで強制する」設計思想をそのまま維持できる。
- **Cursor → 大半は等価だが、Stop ゲートだけ原理的に格下げ。** 本体・ガード・出口・SessionStart 再注入は等価。ただし `stop` フックは**ハードブロックできず**、`followup_message` による**ソフト再催促**止まり。`alwaysApply` ルールとの二段構えで近似する。

このハーネスは「**プロンプト層**（人格・ガード・出口の対話ロジック）」と「**決定論フック層**（SessionStart 再注入・Stop ゲート）」の2層。プロンプト層はどちらにも移植可能。差が出るのはフック層のみ。

---

## 0. 移植対象の分解

| 部品 | 種別 |
|---|---|
| `teacher-mode/SKILL.md`・`learning-harness/SKILL.md` | スキル（プロンプト層） |
| `guard-reward-hack` / `guard-input-bias` / `guard-confabulation` / `tote-check` / `exit-hook` / `onboarding` / `resume` | 遅延読込される md（プロンプト層） |
| `.learning-harness.local.md` / `thought_logs/` | ランタイムデータ |
| `hooks/session-start.sh`（起動規律の再注入） | **決定論フック** |
| `hooks/stop-exit-check.sh`（出口未実行なら催促ブロック） | **決定論フック** |

---

## 1. コンポーネント対応表

| Claude Code | Codex CLI | Cursor |
|---|---|---|
| skill（`.claude/skills/<n>/SKILL.md`） | **Skills**：`.agents/skills/<n>/SKILL.md`（repo）／`~/.agents/skills`（user）。※ `.codex/` ではなく **`.agents/`** | **Skills**：`.cursor/skills/<n>/SKILL.md`（`/migrate-to-skills` で自動変換可） |
| 遅延読込の guard/exit md | 同左（Skills は progressive disclosure 対応＝本設計と一致） | 同左 |
| `/teacher-mode`・`/learning-harness` | `$learning-harness` または `/skills` メニュー（暗黙選択も可） | `/` メニュー or `@learning-harness` |
| 起動規律の常時提示 | `AGENTS.md`（soft）＋ `SessionStart` フック（硬） | **`.cursor/rules/*.mdc` の `alwaysApply: true`（硬・最も簡単）** |
| **SessionStart hook**（規律再注入） | **`SessionStart` hook**（matchers `startup/resume/clear/compact`、stdout → developer context）＝**ほぼそのまま** | **`sessionStart` hook**（`additional_context` 返却）＝**完全等価**（※ローカルのみ・Cloud 不可） |
| **Stop hook**（block＋reason で出口強制） | **`Stop` hook**（`decision:block`＋`reason` → 継続プロンプト化）＝**機能的に等価** | **`stop` hook**（`followup_message` のみ・**ブロック不可**）＝**柔らかい再催促に格下げ** |
| `.gitignore`（個人記録除外） | 同じ（`.learning-harness.local.md`／`thought_logs/*`） | 同じ |

---

## 2. Codex CLI 版（near-lossless）

### 配置
```
.agents/skills/teacher-mode/SKILL.md
.agents/skills/learning-harness/SKILL.md
  └ guard-reward-hack.md / guard-input-bias.md / guard-confabulation.md
    tote-check.md / exit-hook.md / onboarding.md / resume.md
.codex/hooks.json
.codex/hooks/session-start.sh
.codex/hooks/stop-exit-check.sh
AGENTS.md            # 任意・1行だけ「学習は learning-harness skill を使う」
thought_logs/.gitkeep
.gitignore
```

### `.codex/hooks.json`（既存シェルをほぼ流用）
```json
{
  "hooks": {
    "SessionStart": [
      { "matcher": "startup|resume|clear|compact",
        "hooks": [{ "type": "command", "command": "sh .codex/hooks/session-start.sh" }] }
    ],
    "Stop": [
      { "hooks": [{ "type": "command", "command": "sh .codex/hooks/stop-exit-check.sh" }] }
    ]
  }
}
```

### 手を入れる箇所（2点だけ）
1. **transcript 解析部**：`stop-exit-check.sh` の `transcript_path` 抽出と `"type":"assistant"` フィルタは Claude の JSONL 専用。Codex の transcript スキーマ／フィールド名に合わせて grep を貼り替える。マーカー文字列（`■ 本日の達成` / `### 統合フェーズ`）は**スキル本文側なのでそのまま使える**。
2. **ループ防止**：Codex の Stop block は「`reason` を新規ユーザープロンプトとして注入」する方式で、`stop_hook_active` 相当が無い可能性あり。ただし本フックは既に **「統合フェーズが出ていれば `exit 0`」** とマーカーベースで終端するため、出口フックが走れば自然に収束する（＝現行設計がそのまま効く）。

その他：スキル内の Read 参照パスを `.agents/skills/learning-harness/<file>` に置換。`echo` ではなく `printf '%s\n'` を使う修正（本家で対応済み）も忘れず移植。

**→ Codex は SessionStart も Stop ゲートも「仕組みで強制」を維持したまま移植できる。**

### 注意点
- repo ローカルの `.codex/hooks.json` / インライン hooks は動くが、**実行前に信頼承認が必要**。
- `notify`（config.toml）は `agent-turn-complete` の外部通知専用で**ループ制御には使えない**。ゲートは必ず `Stop` フックで。
- `notify` / `profiles` は**プロジェクトローカル config では無視**され `~/.codex/config.toml` のみ有効（hooks は対象外＝repo ローカルで OK）。

---

## 3. Cursor 版（Stop ゲートのみ格下げ）

### 配置
```
.cursor/skills/teacher-mode/SKILL.md
.cursor/skills/learning-harness/SKILL.md
  └ 各 guard / exit-hook / onboarding / resume md
.cursor/rules/harness-discipline.mdc     # alwaysApply:true（運用規律＝硬い注入）
.cursor/hooks.json
.cursor/hooks/session-start.sh
.cursor/hooks/stop-exit-check.sh
thought_logs/.gitkeep
.gitignore
```

### `.cursor/rules/harness-discipline.mdc`（運用規律を決定論的に常時注入）
```mdc
---
alwaysApply: true
---
本ハーネスは本体（teacher-mode）を改変・中断しない。要所でのみ問いを1つ差し込む観測者。
学習完了（■ 本日の達成）後は必ず exit-hook（実用/教養分類 → 出口アクション → thought_logs 記録）を実行してから終了する。
```

### `.cursor/hooks.json`
```json
{
  "version": 1,
  "hooks": {
    "sessionStart": [{ "command": "./.cursor/hooks/session-start.sh" }],
    "stop":         [{ "command": "./.cursor/hooks/stop-exit-check.sh", "loop_limit": 3 }]
  }
}
```

- `sessionStart` → stdout の `additional_context` で規律＋オンボ/再開分岐を注入 ＝ **完全等価**。
- `stop` → 出力は `followup_message` のみ。「修了済みなのに統合フェーズ未記録なら『出口フックを実行して』を返す」＝ **ソフト再催促**（`loop_limit` で上限）。**ハードブロックにはできない。**
- 環境変数：Cursor は `CURSOR_PROJECT_DIR` を `CLAUDE_PROJECT_DIR` にエイリアスするので、`$CLAUDE_PROJECT_DIR` 参照は**そのまま動く**。transcript は `CURSOR_TRANSCRIPT_PATH` ＋ 独自スキーマなので grep 貼り替えは必要。

### Cursor で「ブレーキを仕組みで」を維持するコツ
ハードブロックが無い分を二段構えで補う：
1. `alwaysApply` ルールで「完了後は必ず出口」を常時提示（硬い注入）。
2. `stop` フックの `followup_message` を安全網に。

### 注意点
- `sessionStart` / `stop` は **Cloud/バックグラウンドエージェントでは発火しない**（ローカル IDE/CLI のみ）。
- スキルは `.cursor/skills/<n>/SKILL.md`。既存のスラッシュコマンドや動的ルールは `/migrate-to-skills` で変換できる。

---

## 4. 「何が失われるか」一覧

| 機構 | Codex | Cursor |
|---|---|---|
| 規律の決定論的再注入（SessionStart） | ✅ 等価 | ✅ 等価（ローカルのみ） |
| 出口フックの**強制**（Stop ゲート） | ✅ 等価（reason → 継続プロンプト） | ⚠️ **ソフト催促に格下げ**（ブロック不可・loop 上限あり） |
| スキル本体・ガード・出口の対話ロジック | ✅ | ✅ |
| 遅延読込（progressive disclosure） | ✅ ネイティブ対応 | ✅ Skills 対応 |

---

## 出典（2026年6月時点・公式ドキュメント）

**Cursor**
- Rules: https://cursor.com/docs/context/rules ／ https://cursor.com/docs/rules
- Commands / Skills: https://cursor.com/docs/context/commands
- Hooks（beta）: https://cursor.com/docs/hooks

**Codex CLI**
- AGENTS.md: https://developers.openai.com/codex/guides/agents-md
- Skills: https://developers.openai.com/codex/skills
- Hooks: https://developers.openai.com/codex/hooks
- Advanced config（notify / profiles / ignored keys / exec）: https://developers.openai.com/codex/config-advanced
- Custom prompts（deprecated）: https://developers.openai.com/codex/custom-prompts
