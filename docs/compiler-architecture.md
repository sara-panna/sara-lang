# コンパイラ構成

sara の実装・ブートストラップ(セルフホスト)・実用的な書き心地を支えるための、コンパイラの内部構成です。Lexer は表記ゆれ(Unicode / IME / 2次元風分岐)に対応します。字句と中間表現の型は [lexical-and-ir.md](lexical-and-ir.md)、Formatter と IDE 補助は sara-notation の docs/02a-formatter-and-ide.md にあります。

## 全体パイプラインとブートストラップ方針

コンパイラと周辺ツールは、共通の Lexer と Parser を入口とします。木は2種類に分けます。整形と書き換えは書いたままの木(CST)を使い、型検査と実行は「そろえる」段で作る意味の木(Decl / Expr)を使います。

```
ソース文字列 (Str)
  -> Lexer              (u'Token* +| d'LexErr : 空白隣接フラグ・元表記・Trivia を保持)
  -> Parser             (u'Cst +| d'ParseErr : 書いたままの木)
       |--> Formatter   (インデント・改行・余白のみ整形。スタイルは変更しない)
       |--> Transformer (明示的な要求時のみ変換: ASCII <=> Unicode <=> 和文、Typst 出力など)
       +--> そろえる    ((Decl ParsedAnn)* : 表記の違いを消し、形だけでわかるエラーを出す)
              -> 型検査・明示的アノテーション (Decl TypedAnn : 型が要るエラーと解決先の確定)
              -> 展開 / Lowering         (Core* : 7原子へ展開。任意で Core 検算チェッカー)
              -> Core バックエンド       (Perceus 挿入 + ISO C23 出力)
```

| 段 | 入出力の型 | 主な責務 |
|---|---|---|
| **0. Lexer** | `Str => u'Token* +\| d'LexErr` | UTF-8 スカラ値走査、Unicode/ASCII/IME 記号の統一トークン化、空白隣接フラグ(Gap)、`f"..."` モードスタック、Trivia 保持。 |
| **1. Parser** | `Token* => u'Cst +\| d'ParseErr` | 12段の優先順位解析。元表記・コメント・空行を残した CST の構築。 |
| **2. そろえる** | `Cst => u'(Decl ParsedAnn)* +\| d'SyntaxErr` | 表記の違い(`->` と `→`、`f x` と `x -> f` など)を消して意味の木を作り、人向けの `#` メモを落とす。形だけでわかるエラー(札のない箱の `_`、`x ∈ [0, 10)?` の形)を出す。リストやラベルなしの束に、演算や適用を含むまったく同じ式が並んでいたら警告します(直し忘れを拾うため。`<0, 0>` や `( _ \| _ )` のように定数・名前・穴だけなら対象外)。 |
| **3. 型検査・明示的アノテーション** | `(Decl ParsedAnn)* => u'(Decl TypedAnn)* +\| d'TypeErr` | 双方向型検査(infer / check)、`.IDENT` の解決、数値リテラル幅・`Index.of` 変換、`⊤` の種類確定、`->?` の lift/flat 確定、`?` 命名規則検証。型が要るエラー(流れの途中で値を捨てる、`f x` の結果が関数でない、`Down \|-> inD` のように関数だけを置く枝)。 |
| **4. 展開(Lowering)** | `(Decl TypedAnn)* => Core*` | `f"..."`、高階演算箱、条件ガード、穴 `_`、レコード・多肢パターンマッチ、`⊤`、`->?` を最小コア 7 原子へ展開。`rec a : 型 and b : 型` で宣言した組は、Core でも定義の組(`CoreGroup`)のまま持つ。組の仲間どうしの末尾呼び出しをループにするのは、バックエンドの仕事(組を仲間ごとの入口を持つ1つのループにする)。 |
| **5. Core バックエンド** | `Core* => Str` | Perceus 参照カウント(dup / drop / 再利用)挿入、末尾自己再帰の while ループ化、ISO C23 コード生成。 |

## さらり(saralib-std)

sara に関することを .sara で書くライブラリを、さらり(リポジトリは sara-panna/saralib-std)と呼びます(2026-12-10)。Racket の集まり(collection)の分け方を参考にして、同じリポジトリの中で役目ごとに分けます。

| 場所 | 中身 | Racket でいうと |
|---|---|---|
| `std/` | 使う人の標準(prelude の `二択` など) | `racket/base` |
| `std/lang/` | std.lang(音声音韻 +\| テキストを底に、形態・統語・意味・語用を決めていく) | |
| `core/` | Core という言語の定義と検証。いずれ core eval と sara2core も隣に置く | `syntax/`、`compiler/` |

使う向きは `std <- std.lang <- core` の一方向です。`std` は `core` を知らないので、言語を拡張するコードもふつうの std を使えます。

この一方向の決まりは「使う」(Racket の `require`)の矢印にだけかかります。「書かれている言語」(Racket の `#lang`)の矢印は別のもので、逆を向いてかまいません。std は core が意味を決める sara で書かれているので、std から core へ向きます。ファイルの先頭の印や、コンパイラが `二択` の Up/Down を名指しで知っていることも、こちらに数えます。

ファイルの先頭の印 `(*# core #*)` の `core` は、この `core/` が定義する言語の名前です(Racket の `#lang` と同じ形)。

core eval の正本は、さらりの `eval/core_eval.sara` です(2026-12-10)。cotta は写しを持ちます(`sara2c/tests/core_eval.sara` と、OCaml の `stage0/core.ml`)。

まだ決めていないこと: cotta の `prelude.sara` をさらりの正本にするか。

## ほかの言語へ(予定、2026-12-10)

副作用のないライブラリを sara で書いて、ほかの言語に埋め込みやすくします。C を通さず、Core から直接それぞれの言語へ変換します。

- 予定: sara2rust、sara2go、sara2wasip3(WASI Preview 3 のコンポーネント)。
- 候補(使い道を見てから決める): sara2ts。
- Core が型を持つ(シグネチャを書き写す)ので、型の要る言語にも出せます。
- 確かめ方は、いまの差分テストと同じ形にします。cotta のテストのプログラムを各言語の出力でも動かして、同じ結果かを見ます。
- まだ決めていないこと: 和を各言語の何に写すか(Rust の `Result` と `enum`、Go の `(T, error)` など)。Go で日本語の名前をどう外に出すか(Go は大文字で始まる名前だけが外から見える)。決まった失敗(あふれ、0 で割る、Guard の重なり)を、ホストの言語で何にするか。
