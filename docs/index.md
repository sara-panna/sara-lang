# sara-lang

[English README](https://github.com/sara-panna/sara-lang#readme)

言語 sara(さらさら記法で書く言語。以前は PN, Pipe Notation)の実装の仕様です。字句と構文、型と標準ライブラリ、ランタイム、コアと実行モデル、コンパイラ構成を扱います。

記法そのもの(設計思想、紙面記法、要件定義)は `sara-notation`(さらさら記法)にあります。

| ファイル | 内容 |
|---|---|
| [language-spec.md](language-spec.md) | 字句と構文 (SPEC v3.3) |
| [types-and-stdlib.md](types-and-stdlib.md) | 型と標準ライブラリ |
| [runtime-and-wasi.md](runtime-and-wasi.md) | ランタイムと WASI(C23 ABI、WIT 境界) |
| [core-and-execution-model.md](core-and-execution-model.md) | コアと実行モデル(v3.1 から) |
| [compiler-architecture.md](compiler-architecture.md) | コンパイラ構成 |
| [lexical-and-ir.md](lexical-and-ir.md) | 字句と中間表現の型 |
| [open-issues.md](open-issues.md) | 未決事項 |
| [pipec-status.md](pipec-status.md) | 旧 pipec(Python)の現状と仕様との差 |

出典: Google Docs「PN 言語 まとめ(統合版)」(2026-12-09 時点)の 03 系のタブと、未決事項、pipec の現状。

関連: `sara-panna/sara-notation`(概要・紙面記法・要件定義)、`sara-panna/cotta`(stage0 の OCaml 処理系と旧 pipec の参考実装)。
