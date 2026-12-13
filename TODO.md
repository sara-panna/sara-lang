# TODO

## fn [ ] の型を、定義の中で埋める(2026-12-13)

方針(持ち主): 名前のついた関数はシグネチャを書いたまま。外から型が決まらない `fn [ ]` だけを、その定義の中での使われ方から埋める。ML とは呼ばない。埋めた型は Core の `KLam` に書き、Core は検査だけのまま。決めたことは [docs/core-and-execution-model.md](docs/core-and-execution-model.md) の「Core の型」。

- [ ] 呼び名を決める。
- [ ] saralib-std の `core/typing.sara`: いまは `fn [ ]` を閉じた時点で入力の型が決まっていないと止まる(本体の中で使った関数からは決まる)。定義の終わりまで待って、そのあとの使われ方からも埋める。
- [ ] 同じく、期待する型を待つものを、定義の終わりまで保留して解く: 下のレーンの合成(`->?` の連なり)、静的ディスパッチ(`in?`)、数のリテラルの幅、裸の構成子と `.Red`、束のラベル `_.name`、`->?` の lift / flat。
- [ ] saralib-std の `core/types.sara` の `CLam` に、入力の型の欄を足す(仕様の Core は、もともと節ごとに `ty` を持つ。[docs/lexical-and-ir.md](docs/lexical-and-ir.md))。`core/check.sara` は書いてあればそれで確かめ、`eval/core_eval.sara` は見ない。`core/lower.sara` が埋めた型を書く。
- [ ] cotta の写しを合わせる: `stage0/core.ml`、`ccheck.ml`、`coredata.ml`、`checkdata.ml`、`sara2c/tests/core_eval.sara`(`copy_core_eval.sh`)、`sara2c/cgen.ml`(型は読み飛ばす)。
- [ ] 埋めた型を見せる: cotta の REPL のヒント、sara2typst(紙では薄く刷るなど。記法は sara-notation で決める)。

## ガードの重なり

方針(2026-12-13、AI の見立てを持ち主が受けて): SMT ソルバーはいまは入れない。理由は [docs/open-issues.md](docs/open-issues.md) の 10。

- [ ] 定数との `=` と、区間の所属・定数との大小のガードについて、重なりを sara2core でコンパイル時に見つける(saralib-std に新しい段を置く案。いまは実行時に「2つの条件が同時に成り立ちました」で止まるだけ)。
- [ ] 精密型(範囲を型に書く)を入れるかを決める。入れるなら、そのときに SMT も考える。

## 式を正本にする(spec-in-sara)

方針(2026-12-11、持ち主): 経緯と実装は日本語のまま、規則は sara の式を正本にする。背景は [docs/spec-in-sara.md](docs/spec-in-sara.md)。式は `spec/` に置く(sara-notation から移した)。

- [ ] `spec/1-test.sara` を、いまの cotta で確かめる。cotta はシグネチャを検査するようになった(2026-12-10)ので、`firstOr : A* => A` が `Down` の枝で `0` を返すところは型が合わずに止まるはず。式を直し、「stage0 は署名を読み飛ばす」のコメントも直す(ここでは cotta を動かしていないので、確かめていない)。
- [ ] 規則の文を「式 / 読み下し / 日本語に残すこと」の三つ組にする。まず `language-spec.md` の「分岐」の節。
- [ ] `->?` の「名前で型が変わる」を、式でどう書くか決める(名前の印は 2026-12-12 に問いの `?` と試みの `try` に分けた)。
- [ ] 「ちょうど1つ成り立つ」(ガードの並列)を言う道具が sara にあるか決める。
- [ ] 読み下しの型紙を固める(式から日本語を機械で起こせるように)。

## 言語の約束と、出力先の都合を分ける

方針(2026-12-11、持ち主): C23 への変換(sara2c)は一時的な出力先。sara2rust、sara2go なども検討中。検討中のものは、ないものとして書かない。

- [ ] `requirements.md` の C23 前提(冒頭の「ISO C23 出力」、NFR-02 から NFR-04)を、出力先ごとの文書(sara2c)へ移す。
- [ ] NFR-01(GC を持たず Perceus)は、言語の約束ではなく C 出力の都合。言語の約束は「値の意味はコピー(as-if)」(`core-and-execution-model.md`)に寄せる。
- [ ] 言語の約束の一覧を作る(値はコピー、不変、UTF-8 が妥当、あふれは止まる、末尾再帰でスタックを積まない)。どの出力先でも守るもの。
- [ ] 出力先との約束としての Core を、文書に置く(sara2rust、sara2go が受けるもの)。

## 公開(GitHub Pages)

- [ ] リポジトリの設定で Pages を有効にする(Source: `main` ブランチの `/docs`)。持ち主が行う。
- [ ] 本文に `{{` や `{%` を書くと Liquid が読んでビルドが落ちる。書くなら `{ {` と空けるか、実体参照にする。

## 済んだもの(2026-12-13 に確かめて外した)

- cotta の stage0 が、シグネチャの `[ データ => 結果 ]` を読む(`stage0/types.ml`、テストは `sara2c/tests/bracket.sara`)。
- cotta に型検査がある(`stage0/types.ml` の `check_source` と、Core の検査 `ccheck.ml`。正本は saralib-std の `core/check.sara`)。
- `f"…"` と `concat` が stage0 にある(テストは `sara2c/tests/fstring.sara`)。
