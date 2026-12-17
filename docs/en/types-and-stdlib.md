# Types and the Standard Library

## `()` and `∅`

- `u'A +| d'()`: a choice of a value or "no value" (the return value of the extracting `?`).
- `u'A +| d'∅`: the same type as `A`.
- `( A | () )`: the same type as `A`.
- `( A | ∅ )`: cannot be constructed.

## Types of "nothing"

```
type Opt A := Present A +| Absent;
type Res A E := Ok A +| Err E;
type Annotation A := Value A +| ZeroMark +| Missing +| Unannotated;
```

## Type checking and .IDENT

Resolved by bidirectional type checking (infer and check). A lone `.ident` is only a constant or a constructor.

- It refers to `T.ident` for the expected type `T` (`.start`, `.Ruby`, `.ModeC`).
- A field of the input record is written `_.ident` (example: `map (fn [ ( reading: _.reading | pos: _.pos ) ])`).
- If there is no `T.ident`, it is a compile error.
- An interval is checked at both ends by the `T` of `Range T`. Where an `Index` is expected, if the left side is a position (`.start`, `.end`, or a value of Index), it is addition or subtraction of positions (the right side is Int). An expression of number literals only is first computed as an Int and then converted with `Index.of`, and 0 is an error. For example, `at? (0 - 1)` is the end. A variable of Int is not converted implicitly; write `.start + i` or `i -> Index.of`.

## Sensors and collections

```
(++)  : (A* | A*) => A*;
(mod) : (Num | Num) => Num;
partition : (A => u'B +| d'C) => A* => ( kept: B* | dropped: C* );
keep   : (A => u'B +| d'C) => A* => B*;
drop   : (A => u'B +| d'C) => A* => C*;
all?   : (A => u'A +| d'A)* => A => u'A +| d'A;
any?   : (A => u'A +| d'A)* => A => u'A +| d'A;
```

To keep the elements that satisfy a condition, write `keep p?`. The postfix `p?~` has been abolished.

Membership in a list is written `x -> in xs?` (see "Index and Range" below for the types of `in?`; it replaces the former `oneOf?`; 2026-12-12).

Example: `sortBy` using `partition`. The condition is written only once, so you cannot make a mistake in a `<` and `>=` pair. Elements with the same key keep their original order. `<p>` is placed in the middle stage, with the left and right columns joining it.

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

## Map and folds (2026-12-11)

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

- `fold_left` takes the initial value first and the step second.
- `fold_right` takes the same bundle of arms as `uncons`. The upper arm receives the head and `r`, the rest already folded. The lower arm is for the empty list.
- In both, the step's bundle is `(h | r)`: the element `h` coming from outside is on top, and the carried `r` is below.
- The two have different shapes, so mixing them up stops at type checking. This avoids a computation whose answer depends on direction (such as matching brackets) passing the type check with only the answer changed.
- All three are written in sara in std (not placed in Core). The material behind the decision is in "Folds and evaluation order" of the research notes (research-notes.md, Japanese only).

## The attempt mark try (2026-12-12)

```
try : (A => u'B +| d'E) => A => u'B +| d'E;
try f := f;
```

It returns the function it receives as it is. It is for putting the attempt mark on a nameless `fn [ ]`, so that `->?` leaves success or failure to it (`->? try (fn [ … ])`; see "Marks on names" in language-spec).

## Index and Range

```
type Index := FromStart Int +| FromEnd Int +| Invalid;
type Bound A := Closed A +| Open A;
type Range A := ( lo: Bound A | hi: Bound A );
  (* 0 ..< 10 is ( lo: 0 -> Closed | hi: 10 -> Open ). ..= is Closed at both ends, ..< is Open only at the upper end *)

Index.start : Index;   (* FromStart 0 *)
Index.end   : Index;   (* FromEnd 0 *)
Index.of    : Int => Index;   (* +1 -> FromStart 0, -1 -> FromEnd 0, 0 -> Invalid *)

in?    : Range Int => Int => u'Int +| d'Int;   (* x -> in (0 ..< 10)? *)
in?    : A* => A => u'A +| d'A;               (* x -> in xs?; which one is decided by the type of the setting (static dispatch) *)
at?    : Index => A* => u'A +| d'();
slice? : Range Index => A* => u'A* +| d'();
```

`slice?` and `at?` normalize internally to a 0-based half-open interval `[start, end)` (`0 <= start <= end <= len`).

## Boundary cases of slice?

| Expression | len | Result |
|---|---|---|
| `slice? (.start ..= .end)` | 5 | `[0, 5)`. The whole. |
| `slice? (.start ..= .end)` | 0 | `[0, 0)`. The empty whole succeeds. |
| `slice? (.start + 1 ..= .end - 1)` | 5 | `[1, 4)`. 3 elements. |
| `slice? (.start + 1 ..= .end - 1)` | 2 | `[1, 1)`. Succeeds with empty. |
| `slice? (.start + 1 ..= .end - 1)` | 1 | start > end, so it does not hold. F = `()`. |
| `slice? (.start ..< .start + 3)` | 3 | `[0, 3)`. Succeeds. |
| `at? 0` | - | A literal is a compile error; a dynamic value gives F = `()`. |

## Invariants of strings

- `Str` is a valid immutable UTF-8 byte sequence, with no lone surrogates or overlong forms.
- Non-UTF-8 from outside (JS's UTF-16, OS paths, raw files) becomes `Bytes` or is replaced with U+FFFD at the boundary.
- `Char` is a Unicode scalar value (excluding surrogates). `Span` is a half-open interval of UTF-8 bytes, `( start: Int | end: Int )`.
- Comparison of strings (`=`, `!=`, `<`, `>`) is in the dictionary order of UTF-8 bytes.
- A `Char` is compared with `=`. `<` cannot be used (compile error); to compare order, turn it into a number with `c -> codePoint` first. Numbers are rarely written by hand, so the function form is enough (2026-12-11).
- The meaning of a value is a copy, but the implementation may hold it shared or as a sequence of parts (see "Meaning of values and freedom of implementation" in [core-and-execution-model.md](core-and-execution-model.md)). Whatever the representation, the conditions above do not change.

## Interpolated strings

```
f"error: {msg}"      ==>  <"error: ", msg> -> concat
f"D = {d -> show}"   ==>  <"D = ", (d -> show)> -> concat
f""                  ==>  ""
f"{s}"               ==>  s
```

Embedded parts are only of type Str.

## std.str

Only operations that could break Str's invariants are placed in Core; what can be written in sara is written in std (2026-12-11). What users are likely to use is placed in std (2026-12-12).

In Core:

```
concat         : Str* => Str;
lenBytes       : Str => Int;
sliceSpan?     : (Str | Span) => u'Str +| d'();
unconsScalar?  : Str => u'(Char | Str) +| d'();   (* Phase 1 *)
codePoint      : Char => Int;
fromCodePoint? : Int => u'Char +| d'();           (* surrogates and out of range go down *)
toStr          : Char => Str;
```

Written in sara in std:

```
join          : Str => Str* => Str;
uncons?       : Str => u'(Str | Str) +| d'();    (* Phase 2 *)
scalars       : Str => Char*;
bytes         : Str => Byte*;
graphemes     : Str => Str*;
nfc           : Str => Str;
nfd           : Str => Str;
```

`bytes` cannot be written with the current Core operations alone. Which operation to add to Core so that std's `bytes` can be written is decided together with how to hold `Byte` (undecided).

## std.lang

Read with `use std.lang;` (2026-12-11; the original is `std/lang/lang.sara` in sarari).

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

- The base material (素材, material) is either speech (音声) or text (テキスト). The other medium is held as a layer.
- The `span` of `SpanItem` is `Span*`, so one value can point at separated ranges, as with a German separable verb (aufstehen).
- Ambiguity is held inside a layer: it forks with `Fork` and merges again inside the list of `Step`.
- The four type arguments of `発話` (utterance) are the values of the layers 表記 (script), 韻律 (prosody), 形態 (morphology), and 意味 (meaning). Each language chooses the four; an unused layer is `()`.
- `SpanItem` and `発話` are aliases of bundles (`type X := ( … )`). They are not wrapped in a constructor; a value is written as the bundle itself.
- `TermDual` is in both `GlossKind` and `AlignKind`, so write it with the type, as in `AlignKind.TermDual`.

Analyzers such as Sudachi are made external providers such as `std.lang.ja`. The segmentation granularity is specified with `.ModeA` / `.ModeB` / `.ModeC`, and offsets in scalar values are converted to Spans at the boundary.
