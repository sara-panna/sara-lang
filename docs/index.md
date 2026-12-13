# sara-lang

[English README](https://github.com/sara-panna/sara-lang#readme) · [English docs](en/index.md)

言語 sara(さらさら記法で書く言語。以前は PN, Pipe Notation)の実装の仕様です。字句と構文、型と標準ライブラリ、ランタイム、コアと実行モデル、コンパイラ構成を扱います。

記法そのもの(設計思想、紙面記法)は `sara-notation`(さらさら記法)にあります。

| ファイル | 内容 |
|---|---|
| [language-spec.md](language-spec.md) | 字句と構文 (SPEC v3.3) |
| [types-and-stdlib.md](types-and-stdlib.md) | 型と標準ライブラリ |
| [runtime-and-wasi.md](runtime-and-wasi.md) | ランタイムと WASI(C23 ABI、WIT 境界) |
| [core-and-execution-model.md](core-and-execution-model.md) | コアと実行モデル(v3.1 から) |
| [compiler-architecture.md](compiler-architecture.md) | コンパイラ構成 |
| [lexical-and-ir.md](lexical-and-ir.md) | 字句と中間表現の型 |
| [requirements.md](requirements.md) | 要件定義: 何を満たすか |
| [formatter-and-ide.md](formatter-and-ide.md) | 整形と IDE 補助 |
| [spec-in-sara.md](spec-in-sara.md) | 試作: 仕様を sara の式で書いて、日本語へ移す(AI の案) |
| [open-issues.md](open-issues.md) | 未決事項 |
| [research-notes.md](research-notes.md) | 調べたこと: メモリ管理、畳み込み、文字と言語 |
| [pipec-status.md](pipec-status.md) | 旧 pipec(Python)の現状と仕様との差 |
| [inspirations.md](inspirations.md) | 技術的な着想: どの数学や言語から何を借りたか、まだ取り入れていない案 |
