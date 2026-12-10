# sara-lang

sara-lang is an implementation of sarasara notation

Made w/ sarang ♥

---

言語 sara(さらさら記法で書く言語。以前は PN, Pipe Notation)の実装の仕様です。字句と構文、型と標準ライブラリ、ランタイム、コアと実行モデル、コンパイラ構成を扱います。

記法そのもの(設計思想、紙面記法、要件定義)は `sara-notation`(さらさら記法)にあります。

| ファイル | 内容 |
|---|---|
| [docs/language-spec.md](docs/language-spec.md) | 字句と構文 (SPEC v3.3) |
| [docs/types-and-stdlib.md](docs/types-and-stdlib.md) | 型と標準ライブラリ |
| [docs/runtime-and-wasi.md](docs/runtime-and-wasi.md) | ランタイムと WASI(C23 ABI、WIT 境界) |
| [docs/core-and-execution-model.md](docs/core-and-execution-model.md) | コアと実行モデル(v3.1 から) |
| [docs/compiler-architecture.md](docs/compiler-architecture.md) | コンパイラ構成 |
| [docs/lexical-and-ir.md](docs/lexical-and-ir.md) | 字句と中間表現の型 |
| [docs/open-issues.md](docs/open-issues.md) | 未決事項 |
| [docs/pipec-status.md](docs/pipec-status.md) | 旧 pipec(Python)の現状と仕様との差 |

出典: Google Docs「PN 言語 まとめ(統合版)」(2026-12-09 時点)の 03 系のタブと、未決事項、pipec の現状。

関連: `sara-panna/sara-notation`(概要・紙面記法・要件定義)、`sara-panna/cotta`(stage0 の OCaml 処理系と旧 pipec の参考実装)。
