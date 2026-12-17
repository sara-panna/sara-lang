# 型と標準ライブラリ

## `()` と `∅`

- `u'A +| d'()`: 値か「値なし」の2択(取り出しの `?` の戻り値)。
- `u'A +| d'∅`: `A` と同型。
- `( A | () )`: `A` と同型。
- `( A | ∅ )`: 構成できない。

## 「ない」の型

```
type Opt A := Present A +| Absent;
type Res A E := Ok A +| Err E;
type Annotation A := Value A +| ZeroMark +| Missing +| Unannotated;
```

## 型検査と .IDENT

双方向型検査(infer と check)で解決します。単独の `.ident` は定数かコンストラクタだけです。

- 期待型 `T` の `T.ident` を参照します(`.start`、`.Ruby`、`.ModeC`)。
- 入力レコードの項目は `_.ident` と書きます(例: `map (fn [ ( reading: _.reading | pos: _.pos ) ])`)。
- `T.ident` がなければコンパイルエラーです。
- 区間は両端を `Range T` の `T` で検査します。`Index` が期待される場所で、左辺が位置(`.start`、`.end`、Index の値)なら位置の足し引きです(右辺は Int)。数リテラルだけの式は先に Int として計算してから `Index.of` に変換し、0 はエラーです。たとえば `at? (0 - 1)` は末尾です。Int の変数は暗黙変換せず、`.start + i` か `i -> Index.of` と書きます。

## センサーとコレクション

```
(++)  : (A* | A*) => A*;
(mod) : (Num | Num) => Num;
partition : (A => u'B +| d'C) => A* => ( kept: B* | dropped: C* );
keep   : (A => u'B +| d'C) => A* => B*;
drop   : (A => u'B +| d'C) => A* => C*;
all?   : (A => u'A +| d'A)* => A => u'A +| d'A;
any?   : (A => u'A +| d'A)* => A => u'A +| d'A;
```

条件に合う要素を残すには `keep p?` と書きます。後置の `p?~` は廃止しました。

リストに入っているかは `x -> in xs?` と書きます(`in?` の型は下の「Index と Range」。前の `oneOf?` の代わり。2026-12-12)。

例: `partition` を使った `sortBy` です。条件を1回だけ書くので、`<` と `>=` の対を書き間違えません。同じキーの要素は元の順番のままです。`<p>` は真ん中の段に置き、左右の列がそこにつながる形にします。

```
rec sortBy : (A => Int) => A* => A*;
rec sortBy k := _ -> (:)? -> {
  Up(p | rest) |->
       rest -> partition ( (_ -> k) < (p -> k) )?
            -> ( _.kept    -> sortBy k
               | <p>
               | _.dropped -> sortBy k )
            -> (① ++ ② ++ ③) ;
  Down |-> <>
};
```

## map と畳み込み(2026-12-11)

```
map        : (A => B) => [A* => B*];
fold_left  : B => ((A | B) => B) => [A* => B];
fold_right : ( ((A | B) => B) | (() => B) ) => [A* => B];
```

```
xs -> map (fn [ _ + 1 ])
xs -> fold_left 0 (fn [ (h | r) |-> r + h ])
xs -> fold_right ( fn [ (h | r) |-> h + r ] | fn [ () |-> 0 ] )
```

- `fold_left` は初期値が先、一歩が後です。
- `fold_right` は `uncons` と同じ腕の束を受けます。上の腕には先頭と、残りを畳んだもの `r` が来ます。下の腕は空のときです。
- 一歩の束は、どちらも `(h | r)` です。外から来る要素 `h` が上、回していく `r` が下です。
- 2つは形が違うので、取り違えると型の検査で止まります。向きで答えが変わる計算(かっこの対応など)で、型が通ったまま答えだけが変わることを避けるためです。
- 3つとも std に sara で書きます(Core には置きません)。決めたときの材料は[調べたこと](research-notes.md)の「畳み込みと評価の順」にあります。

## 試みの印 try(2026-12-12)

```
try : (A => u'B +| d'E) => A => u'B +| d'E;
try f := f;
```

受け取った関数をそのまま返します。名前のない `fn [ ]` に試みの印を付けて、`->?` に成否を任せるためのものです(`->? try (fn [ … ])`。language-spec の「名前の印」)。

## Index と Range

```
type Index := FromStart Int +| FromEnd Int +| Invalid;
type Bound A := Closed A +| Open A;
type Range A := ( lo: Bound A | hi: Bound A );
  (* 0 ..< 10 は ( lo: 0 -> Closed | hi: 10 -> Open )。..= は両端 Closed、..< は上端だけ Open *)

Index.start : Index;   (* FromStart 0 *)
Index.end   : Index;   (* FromEnd 0 *)
Index.of    : Int => Index;   (* +1 -> FromStart 0, -1 -> FromEnd 0, 0 -> Invalid *)

in?    : Range Int => Int => u'Int +| d'Int;   (* x -> in (0 ..< 10)? *)
in?    : A* => A => u'A +| d'A;               (* x -> in xs?。どちらにするかは設定の型で決める(静的ディスパッチ) *)
at?    : Index => A* => u'A +| d'();
slice? : Range Index => A* => u'A* +| d'();
```

`slice?` と `at?` は内部で0始まり半開区間 `[start, end)`(`0 <= start <= end <= len`)に正規化します。

## slice? の境界ケース

| 式 | len | 結果 |
|---|---|---|
| `slice? (.start ..= .end)` | 5 | `[0, 5)`。全体。 |
| `slice? (.start ..= .end)` | 0 | `[0, 0)`。空の全体は成功。 |
| `slice? (.start + 1 ..= .end - 1)` | 5 | `[1, 4)`。3要素。 |
| `slice? (.start + 1 ..= .end - 1)` | 2 | `[1, 1)`。空で成功。 |
| `slice? (.start + 1 ..= .end - 1)` | 1 | start > end で不成立。F = `()`。 |
| `slice? (.start ..< .start + 3)` | 3 | `[0, 3)`。成功。 |
| `at? 0` | - | リテラルはコンパイルエラー、動的な値は F = `()`。 |

## 文字列の不変条件

- `Str` は孤立サロゲートや過長表現のない、妥当な不変 UTF-8 バイト列です。
- 外部(JS の UTF-16、OS のパス、生ファイル)の非 UTF-8 は、境界で `Bytes` か U+FFFD 置換にします。
- `Char` は Unicode スカラ値(サロゲートを除く)。`Span` は UTF-8 バイトの半開区間 `( start: Int | end: Int )`。
- 文字列の比較(`=`、`!=`、`<`、`>`)は UTF-8 バイトの辞書順です。
- `Char` は `=` で比べます。`<` は使えず(コンパイルエラー)、順を比べるときは `c -> codePoint` で番号にしてから比べます。番号を手で書くことは少ないので、関数の形で足りるとしました(2026-12-11)。
- 値の意味はコピーですが、実装は共有や部品の並びで持ってよい([コアと実行モデル](core-and-execution-model.md)の「値の意味と実装の自由」)。表現が何であっても、上の条件は変わりません。

## 補間文字列

```
f"error: {msg}"      ==>  <"error: ", msg> -> concat
f"D = {d -> show}"   ==>  <"D = ", (d -> show)> -> concat
f""                  ==>  ""
f"{s}"               ==>  s
```

埋め込みは Str 型だけです。

## std.str

Str の不変条件を壊しうる操作だけを Core に置き、sara で書けるものは std に書きます(2026-12-11)。使う人が多そうなものは std に置きます(2026-12-12)。

Core に置くもの:

```
concat         : Str* => Str;
lenBytes       : Str => Int;
sliceSpan?     : (Str | Span) => u'Str +| d'();
unconsScalar?  : Str => u'(Char | Str) +| d'();   (* Phase 1 *)
codePoint      : Char => Int;
fromCodePoint? : Int => u'Char +| d'();           (* サロゲートと範囲の外は下 *)
toStr          : Char => Str;
```

std に sara で書くもの:

```
join          : Str => Str* => Str;
uncons?       : Str => u'(Str | Str) +| d'();    (* Phase 2 *)
scalars       : Str => Char*;
bytes         : Str => Byte*;
graphemes     : Str => Str*;
nfc           : Str => Str;
nfd           : Str => Str;
```

`bytes` は、いまの Core の操作だけでは書けません。std の `bytes` を書くために Core にどんな操作を足すかは、`Byte` をどう持つかと一緒に決めます(未決)。

## std.lang

`use std.lang;` で読みます(2026-12-11。正本はさらりの `std/lang/lang.sara`)。

```
type 素材 := 音声 ( 標本: Int* | 毎秒: Int ) +| テキスト Str;
type SpanItem A := ( span: Span* | value: A );
type Step A := One (SpanItem A) +| Fork ((Step A)*)*;
type LangTag := ( lang: Str | script: Opt Str | region: Opt Str );
type 発話 表 韻 形 意 := ( 素材: 素材 | 言語: LangTag
                       | 表記: (Step 表)* | 韻律: (Step 韻)* | 形態: (Step 形)* | 意味: (Step 意)* );
type GlossKind := Ruby +| SoundNote +| TermDual +| Marginalia;
type SurfaceUnit := Plain Str +| Annotated ( base: Str | gloss: Str | kind: GlossKind );
type AlignKind := Literal +| StructuralShift +| TermDual +| PragmaticGloss;
type Alignment := ( src: Span* | tgt: Span* | kind: AlignKind | note: Str );
type Parallel Src Tgt := ( source: Src | target: Tgt | links: Alignment* );
```

- 底の素材は、音声かテキストのどちらかです。もう一方の媒体は層として持ちます。
- `SpanItem` の `span` は `Span*` です。ドイツ語の分離動詞(aufstehen)のように、1つの値が離れた区間を指せます。
- 曖昧さは層の中に持ちます。`Fork` で分かれ、`Step` の列の中でまた合流します。
- `発話` の4つの型引数が、表記・韻律・形態・意味の層に入る値です。言語ごとに4つを選び、使わない層は `()` にします。
- `SpanItem` と `発話` は束の別名です(`type X := ( … )`)。構成子に包まず、値は束をそのまま書きます。
- `TermDual` は `GlossKind` と `AlignKind` の両方にあるので、使うときは `AlignKind.TermDual` のように型を付けて書きます。

Sudachi などの解析器は `std.lang.ja` などの外部プロバイダにします。分割粒度は `.ModeA` / `.ModeB` / `.ModeC` で指定し、スカラ値のオフセットは境界で Span に変換します。
