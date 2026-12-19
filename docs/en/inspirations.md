# Technical inspirations

Which pieces of mathematics and which languages sara notation and sara borrowed from, and what they took. This used to sit in sara-notation's design philosophy and its "ideas not yet adopted" page. It moved here on 2026-12-13. The way of thinking on paper is in [sara-notation's design philosophy](https://github.com/sara-panna/sara-notation/blob/main/docs/en/00-design-philosophy.md).

## The original names behind flow and arrows

| Name | What it means |
|---|---|
| **Yoneda's view** | See an object by the arrows leaving it. Not `f(x)` but `x -> f` |
| **Diagram order** | No backwards `g ∘ f`. Write left to right, in the order you draw arrows on a blackboard |
| **No boolean blindness** | Not just `true` / `false`. A sensor `?` carries the value on a two-rail `A +\| E` |

## Finer points of the types

| Idea | What it means |
|---|---|
| Kinds of "nothing" | Empty, Absent, Err, ZeroMark, Missing, Unannotated are not one null |
| Leading dot | Omit a namespace the expected type already tells (`.Ruby`) |
| Different kinds of numbers | Byte range Span (0-based, half-open) and LineCol (1-based) are separate types |
| Transpose and gates | `⊤` lays a vertical bundle into a list. A per-element map is a box with `*` at its entrance |

## Strings and implementation

- Strings travel as a sequence of parts and are allocated once, at the exit, by `concat` / `join`.
- The immutable UTF-8 original is never rewritten. Annotation layers aligned by Span are stacked on it.
- Deallocation is deterministic with Perceus, not a GC. The core stays synchronous C23; only I/O and large dictionaries sit behind the WASI 0.3 boundary.

## What inspired it

| From | Taken |
|---|---|
| **Julia** | 1-based and relative references; `in` and `∈` as synonyms |
| **Swift** | Leading dot that omits the namespace from the expected type |
| **Erlang / Elixir** | The iolist idea, pattern matching |
| **Python** | f-strings (Str only, no implicit conversion) |
| **Haskell / OCaml / ML** | Algebraic data types, cons, separate numeric operators with `+.` |
| **Rust** | Strict UTF-8, byte-range slices, Option / Result |
| **Koka** | Perceus reference counting and reuse |
| **ISO C23 / WASI 0.3** | `char8_t`, asynchronous streams of the Component Model |
| **Sudachi / utf8proc** | Switchable segmentation granularity, light Unicode handling |

## Language and typesetting cultures

| Culture | Effect on the design |
|---|---|
| **Japanese, Ryukyuan** | No spaces between words, so scanning from the head and cutting Spans matter more than indexing. Ruby and side notes are SurfaceUnit |
| **Historical linguistics** | Old Hangul tone marks and Pali symbols are not exceptions. Bytes, scalars, graphemes, and normalized forms are kept apart. Four layers (script, prosody, morphology, pragmatics) plus a parallel translation |
| **Mathematics and Typst** | Column vectors, transposition, cases, roofs, and columns each convey structure by outline |

## Left out on the implementation side

- A large dictionary in the core
- Stateful character compression (SCSU / BOCU-1) inside

## Ideas not yet adopted

These came up while working out the notation. They are in neither the spec nor the plan, and nothing is decided. Most of them were proposed by the AI (the listener) and are still being checked.

- **Reading Japanese without spaces**: run code through the morphological analyzer Sudachi. Nouns become values, case particles pick the argument seat, verbs (in base form) become function names, and the connective て becomes `->`. Pitfalls: user-made names not in the dictionary get split, the split can change with context, and a dictionary update can change old code, so the dictionary version needs pinning. A gentler form uses the analyzer only in the editor, to color words and fix invisible boundaries. Korean could do the same with Kiwi or MeCab-ko and reach the same syntax tree. Today Sudachi is planned only as an external analyzer in `std.lang.ja` for strings ([types-and-stdlib](types-and-stdlib.md)).
- **Building on an existing language**: a notation layer on Lean 4 (when proofs and structure matter), or on Julia (a runnable environment right away). The current path is our own small core language (sara-lang and cotta).

The full Japanese text is [here](../inspirations.md).
