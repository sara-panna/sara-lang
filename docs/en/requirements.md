# Requirements (v3.2 + decisions of 8 December 2026)

What sara notation and the compiler pipec (ISO C23 output, WASI 0.3 support) must satisfy. The formatter and IDE support are in [formatter-and-ide.md](formatter-and-ide.md).

## Purpose

Match the order in which people think, and run efficiently with zero-copy UTF-8 and deterministic memory. Remove 0-based off-by-one, ambiguous null, backwards nested calls, and operator overloading with syntax and types.

## Intended uses

| Use | Example |
|---|---|
| Analyze and convert multilingual corpora | Japanese, Old Hangul, Pali, ruby annotations for Ryukyuan |
| Streaming formatting | Typst / LaTeX, structured text |
| Run the same Wasm Component | on a CLI (Wasmtime, ...) and in a browser (jco, ...) |

## Cognitive requirements

| Item | Requirement |
|---|---|
| Order of processing | write left to right with `->` and prefix higher-order boxes |
| Extract and exclude | build `keep` and `drop` on `partition` |
| Inline predicates | `in xs?`, `all?`, `any?`, `(_ mod 2 = 0)?` |
| Symbols | definition `:=`, equality `=`; `++` for lists only; remainder `mod`; strings joined by `concat` / `join` and `f"..."` |
| "Nothing" | no null, no truthy / falsy; use `Opt A`, `Res A E`, `Annotation A` |
| Ordinals and ranges | 1-based (0 forbidden) with `.start` / `.end`; ranges `..=` / `..<`; `in` / `∈` |

## Functional requirements

| ID | Requirement |
|---|---|
| FR-01 | **Strict UTF-8**: Str is valid immutable UTF-8. Non-UTF-8 from outside is isolated as Bytes or by U+FFFD replacement |
| FR-02 | **Building strings**: no binary join operator; join `Str*` with `concat` / `join` |
| FR-03 | **Interpolated strings**: `f"..."` is desugared to `concat` by the parser; embedded parts are Str only |
| FR-04 | **Explicit granularity**: forbid `s[i]`; provide `sliceSpan?`, `unconsScalar?` / `uncons?`, `bytes` / `scalars` / `graphemes`, `nfc` / `nfd` |
| FR-05 | **1-based and relative**: the start is 1, the end is `.end`. 0 is rejected. `Index.start` / `Index.end` and add / subtract |
| FR-06 | **Leading dot**: resolve `.IDENT` from the expected type |
| FR-07 | **Intervals and membership**: `Range A` is shared by `in` / `∈` and `slice?` |
| FR-08 | **Sensors**: `partition`, `keep`, `drop`, `in?`, `all?`, `any?`, and inline predicates are standard |
| FR-09 | **Separate types**: distinguish `()` and `∅`; express missing and unmarked with `Opt`, `Res`, `Annotation` |
| FR-10 | **Corpus module**: keep `std.lang` apart from the core |
| FR-11 | **External analyzers**: an analyzer with a large dictionary is an external provider, converted to UTF-8 byte Spans at the boundary |
| FR-12 | **Match the paper**: holes, `⊤`, higher-order boxes, sensor branches, and `\|->` map to one dimension without loss |
| FR-13 | **Application and definition**: `f x`, `fn`, `rec` (mutual recursion grouped with `and`) (see the note below) |
| FR-14 | **Two rails**: open the content of `A +\| E` with `{ }`. `->?` advances the success side on two rails. Return success or failure with `inU` / `inD`; a function that returns success or failure carries a mark. A question, whose lower lane carries the input or `()`, has a name ending in `?`, and the `?` is written at the end of the call (`x -> same y?`). An attempt, whose lower lane carries a reason for failure, has a name starting with `try` (`tryParse`). The condition `?` flows the input to both sides |
| FR-15 | **Boxes**: a `[ ... ]` with no marker holds back evaluation and runs when put on an arrow. A function that takes input is `fn [ ... ]`. Results are not remembered |
| FR-16 | **Errors**: silently discarding a value mid-flow, negative literals and unary `-`, and out-of-range literals of fixed-width integers are compile errors. Overflow in fixed-width integers (`Int8`–`UInt64`) is a runtime error. `Int` has no upper bound and does not overflow (index arithmetic: NFR-06) |
| FR-17 | **Not provided**: automatic distributive law, record update syntax, a symbol for discarding values |

> [!NOTE]
> **FR-13**: `f x` only when the result is a function (passing settings); the last piece of data is flowed with `->`. A definition, lane, or arm that uses the pipeline's input receives it by a name from a hole `_`, ①②, or a pattern. To flow the content, write `_ ->`; it does not flow automatically. Excluded: `fn [ x |-> ... ]`, which receives by name, and definitions that take everything as arguments on the left.

An image of how it is written:

```
msg := f"天({reading}) : {count -> show}";
x -> in (0 ..< 10)?;
x -> ∈ (1 ..= 10)?;
xs -> keep (_ mod 2 = 0)?;
xs -> at? (.start + i);
xs -> slice? (.start + 1 ..= .end - 1);
fruits -> keep (in <"リンゴ", "ミカン">?);

(* Zero-copy cutting with a Span obtained from an external analyzer *)
text -> ja.tokenize .ModeC
  -> *[ ( surface: (text | _.span) -> sliceSpan? | reading: _.reading | pos: _.pos ) ]
```

## Non-functional requirements

| ID | Requirement |
|---|---|
| NFR-01 | **Memory**: no GC; Perceus. Live = 0 can be verified at the end of all tests |
| NFR-02 | **Efficiency**: `PnStr` is fixed at 16 B (SSO up to 14 B, zero-copy slices, an ASCII flag). `concat` / `join` allocate at most once |
| NFR-03 | **Value types**: `PnIndex` 16 B, `PnRangeI64` 24 B, `PnIndexRange` 40 B use no heap and have the same size on 64-bit and wasm32 |
| NFR-04 | **Portability**: ISO C23 as the base; differences in C11 and wasi-sdk are absorbed by compatibility macros |
| NFR-05 | **WASI**: the core is OS-independent synchronous code. Tail recursion becomes a loop |
| NFR-06 | **Safety**: `[[nodiscard]]` on functions that return ownership. Overflow of index addition becomes Invalid |

## Out of scope

Implicit type conversion and conversion to boolean, operator overloading, a large dictionary in the core, and character compression of the internal representation (left to the storage and communication layers).

## Roadmap and acceptance

```mermaid
flowchart LR
  P1["Phase 1<br/>pn_str.h, pn_index.h<br/>parser, bidirectional type check"] --> P2["Phase 2<br/>nfc / nfd / graphemes<br/>uncons?"] --> P3["Phase 3<br/>std.lang, WASI 0.3<br/>external morphology"]
```

| Phase | Acceptance |
|---|---|
| 1 | sizes verified on 64-bit and wasm32, invalid UTF-8 rejected, live = 0 |
| 2 | `nfc` / `nfd` / `graphemes` / `uncons?` with utf8proc or similar; conforms to UAX #29 |
| 3 | the same component runs to completion on a CLI and in a browser |
