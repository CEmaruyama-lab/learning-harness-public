# 学習設計ハーネス（learning-harness）

家庭教師ペルソナ「先生モード」を、外側の薄いガード群と出口フックで包む学習スキルパッケージ。
**Claude Code を主対象に、Codex CLI / Cursor への移植版も同梱**しています。
**本体（先生モード）は触らず、外側の仕組みで学習の質を制御する**のが設計思想です。

> 中身は触らない、仕組みで結果を変える。
> ブレーキが速度を生む。

## 何をするのか

- **先生モード**：答えを渡さず、学習者が自分の言葉で理解を証明できるまで詰める家庭教師。
- **オンボーディング／再開フロー**：初回は呼び名・関心を聞いて保存し、2回目以降は呼び名で迎え、前回の記録から次のテーマを提案する。
- **ガード群**：報酬ハッキング（理解したことにして早く終わる）／入力バイアス（学習者の言い方に引きずられる）／知ったかぶり（曖昧な知識を断定する）を、要所でだけ止める。
- **TOTEチェック**：Test→Operate→Test→Exit のループが回っているか（言い換えただけで終わっていないか）を確認する。
- **出口フック**：学んだことを実用系／教養系に分け、スキル化・ツール作成・マイクロアクションを提案し、`thought_logs/` に記録する。
- **hooks（決定論的な外側強制）**：Claude Code の hooks で、起動時のハーネス規律の再注入（SessionStart）と、学習完了時に出口フックを実行し忘れていないかのチェック（Stop）を**仕組みとして**担う。意味的タイミングのガード（A〜D）は引き続きプロンプト方式。

## 前提

- **Claude Code** を主対象に動作します。**Codex CLI / Cursor 版**も同梱（配置と挙動差は下記「対応プラットフォーム」と `PORTING.md`）。
- **記録・プロフィールの永続化には、ファイル書き込み許可と、このリポジトリを作業ディレクトリ（cwd）にした起動が必要です。** 書き込めない環境では、内容は会話内に出力され、手動保存を促します（学習体験は途切れません）。

## 導入

```bash
git clone <this-repo>
cd <this-repo>
```

リポジトリを作業ディレクトリにした状態で、Claude Code から起動します：

```
/learning-harness
```

- 初回は簡単なオンボーディング（呼び名・関心など）があり、内容は `.learning-harness.local.md` に保存されます（**gitignore 済みで公開されません**）。2回目以降は呼び名で迎え、前回の記録から次のテーマを提案します。
- 先生モード単体で使いたい場合は `/teacher-mode` でも起動できます。

## 対応プラットフォーム

スキル本体（プロンプト層：人格・ガード・出口）は3プラットフォーム共通です。違うのは決定論フック層（hooks）の配置と、Stop ゲートの強さだけ。

| プラットフォーム | スキル配置 | hooks 配置 | 起動 | Stop ゲート |
|---|---|---|---|---|
| **Claude Code**（主対象） | `.claude/skills/` | `.claude/settings.json` | `/learning-harness` | ハードブロック |
| **Codex CLI** | `.agents/skills/` | `.codex/hooks.json` | `$learning-harness` または `/skills` | ハードブロック（`reason` を継続プロンプト化） |
| **Cursor** | `.cursor/skills/` | `.cursor/hooks.json` ＋ `.cursor/rules/` | `@learning-harness` ／ `/` メニュー | ソフト再催促（ハードブロック不可・`alwaysApply` ルールで補強） |

- いずれも hooks は **信頼承認後にのみ**有効。`SessionStart`（起動規律の再注入）は3者で等価。
- 移植設計・各ツールの仕様差・「何が失われるか」は **`PORTING.md`** に詳述。

## 記録とプライバシー

- 学習記録は `./thought_logs/` に `thought_log_YYYY-MM-DD.md` として保存されます。
- 学習者プロフィールは `./.learning-harness.local.md` に保存されます。
- `thought_logs/` の中身と `.learning-harness.local.md` は `.gitignore` 済みで、**公開リポジトリには push されません**（`thought_logs/.gitkeep` のみ追跡）。

## Trust & hooks

このパッケージは `.claude/settings.json` に Claude Code の hooks を同梱しています。

- **SessionStart**：起動・再開・`/clear`・コンテキスト圧縮の後に、ハーネスの起動規律を会話へ再注入します（`.claude/hooks/session-start.sh`）。
- **Stop**：応答終了のたびに走りますが、**通常は即終了して何もしません**。assistant の発話だけを見て、「先生モードの修了チェックリスト（"■ 本日の達成"）が出ているのに出口記録の見出し（"### 統合フェーズ"）がまだ無い」ときだけ、出口フックの実行を促します（`.claude/hooks/stop-exit-check.sh`）。Read したドキュメント本文（user 行）は検出対象から除外するため、学習前の誤発火は起きません。

注意点：

- **初回にこのリポジトリで Claude Code を起動すると、リポジトリを信頼するか確認されます。** hooks は信頼を承認した後にのみ実行されます（hook 単位の承認はありません）。中身（上記2スクリプト）を確認のうえ信頼してください。
- hooks は **POSIX sh＋`grep`/`sed`/`tail`** で書かれています。macOS / Linux はそのまま、**Windows は Git Bash 前提**です。
- Codex / Cursor 版の hooks 配置と挙動差は上記「対応プラットフォーム」と `PORTING.md` を参照。
- **hooks が不要な場合**：`.claude/settings.json` の `"hooks"` ブロックを削除（またはファイルごと削除）すれば無効化できます。スキル本体（先生モード／ハーネス）は hooks 無しでも動作します。

## 構成

```
.claude/                         ── Claude Code（主対象）
├── settings.json                hooks 設定（配布・コミット対象）
├── hooks/
│   ├── session-start.sh         SessionStart: 起動規律を再注入
│   └── stop-exit-check.sh       Stop: 完了時に出口フック実行を促す
└── skills/
    ├── teacher-mode/
    │   └── SKILL.md             先生モード本体（/teacher-mode）
    └── learning-harness/
        ├── SKILL.md             オーケストレーション（/learning-harness）
        ├── onboarding.md        オンボーディング（初回）
        ├── resume.md            再開フロー（2回目以降）
        ├── guard-reward-hack.md 報酬ハッキングガード
        ├── guard-input-bias.md  入力バイアスガード
        ├── guard-confabulation.md 知ったかぶりガード
        ├── tote-check.md        TOTEチェック
        └── exit-hook.md         出口フック（統合フェーズ）

.agents/skills/                  ── Codex CLI: スキル本体（.claude/skills と同一構成）
.codex/hooks.json + hooks/       ── Codex CLI: SessionStart / Stop フック
.cursor/skills/                  ── Cursor: スキル本体
.cursor/hooks.json + hooks/      ── Cursor: SessionStart / Stop（ソフト）＋ after-response
.cursor/rules/harness-discipline.mdc  ── Cursor: alwaysApply の運用規律
AGENTS.md / PORTING.md           ── 横断ガイド・移植設計

thought_logs/                    学習記録の保存先（gitignore 済み）
.learning-harness.local.md       学習者プロフィール（自動生成・gitignore 済み・非公開）
```

## スコープ

- **MVP**：先生モード＋軽量起動＋報酬ハッキングガード＋出口フック（書き込みフォールバック付き）。
- **v1.1（実装済み）**：オンボーディング（初回）＋再開フロー（2回目以降）＋呼び名・関心の永続化（`.learning-harness.local.md`、gitignore 済み）＋入力バイアスガード／知ったかぶりガード＋TOTEチェック。
- **今後の候補**：ルーブリック自己批判（SSC）、間隔反復（SM-2）連携、学習者状態の集中管理。
