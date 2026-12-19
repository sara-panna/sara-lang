# Compiler Architecture

The internal structure of the compiler, built to support implementing sara, bootstrapping it (self-hosting), and a practical writing feel. The Lexer copes with variations in notation (Unicode / IME / two-dimensional-style branches). The types for lexing and the intermediate representation are in [lexical-and-ir.md](lexical-and-ir.md), and the Formatter and IDE support are in [formatter-and-ide.md](formatter-and-ide.md).

## The overall pipeline and the bootstrapping policy

The compiler and its surrounding tools share a Lexer and Parser as their entrance. There are two kinds of trees. Formatting and rewriting use the tree as written (CST), and type checking and execution use the tree of meaning (Decl / Expr) made in the normalizing step.

```
Source string (Str)
  -> Lexer              (u'Token* +| d'LexErr : keeps whitespace-adjacency flags, original notation, trivia)
  -> Parser             (u'Cst +| d'ParseErr : the tree as written)
       |--> Formatter   (formats only indentation, line breaks, and spacing. Does not change style)
       |--> Transformer (converts only on explicit request: ASCII <=> Unicode <=> Japanese text, Typst output, etc.)
       +--> Normalize   ((Decl ParsedAnn)* : erases differences in notation, reports errors visible from the shape alone)
              -> Type checking and explicit annotation (Decl TypedAnn : errors that need types, and fixing what names resolve to)
              -> Expansion / Lowering         (Core* : expand into the 7 atoms. Optional Core re-check)
              -> Core backend       (Perceus insertion + ISO C23 output)
```

| Stage | Types of input and output | Main duties |
|---|---|---|
| **0. Lexer** | `Str => u'Token* +\| d'LexErr` | Scan by UTF-8 scalar values, unified tokenization of Unicode / ASCII / IME symbols, whitespace-adjacency flags (Gap), the mode stack for `f"..."`, keeping trivia. |
| **1. Parser** | `Token* => u'Cst +\| d'ParseErr` | 12-level precedence parsing. Builds a CST that keeps the original notation, comments, and blank lines. |
| **2. Normalize** | `Cst => u'(Decl ParsedAnn)* +\| d'SyntaxErr` | Erases differences in notation (`->` and `→`, `f x` and `x -> f`, etc.) to build the tree of meaning, and drops the `#` notes for humans. Reports errors visible from the shape alone (`_` in a box with no marker, the form `x ∈ (0 ..< 10)?`). Warns if exactly the same expression containing an operation or application appears twice in a list or an unlabeled bundle (to catch forgotten fixes; it does not apply if it is only constants, names, or holes, like `<0, 0>` or `( _ \| _ )`). |
| **3. Type checking and explicit annotation** | `(Decl ParsedAnn)* => u'(Decl TypedAnn)* +\| d'TypeErr` | Bidirectional type checking (infer / check), resolving `.IDENT`, the width of number literals and `Index.of` conversion, fixing the kind of `⊤`, fixing lift/flat of `->?`, and checking the naming rule of `?`. Errors that need types (discarding a value in the middle of a flow, a `f x` whose result is not a function, an arm that puts only a function such as `Down \|-> inD`). |
| **4. Expansion (Lowering)** | `(Decl TypedAnn)* => Core*` | Expand `f"..."`, higher-order operation boxes, condition guards, the hole `_`, records and multi-way pattern matching, `⊤`, and `->?` into the 7 atoms of the minimal core. A group declared with `rec a : type and b : type` is kept as a group of definitions (`CoreGroup`) in Core too. Turning tail calls between the members of a group into a loop is the backend's job (making the group one loop with an entrance for each member). |
| **5. Core backend** | `Core* => Str` | Perceus reference counting (dup / drop / reuse) insertion, turning tail self-recursion into a while loop, ISO C23 code generation. |

## Sarari (saralib-std)

The library that writes things about sara in .sara is called sarari (the repository is sara-panna/saralib-std) (2026-12-10). Taking Racket's way of dividing collections as a model, it is divided by role inside one repository.

| Place | Contents | In Racket terms |
|---|---|---|
| `std/` | The standard for users (such as `二択` of the prelude). Files directly under it are read without being written; others are read with `use` (2026-12-11) | `racket/base` |
| `std/lang/` | std.lang (the utterance `発話`, with the material speech +\| text as its base and layers for script, prosody, morphology, and meaning; 2026-12-11) | |
| `core/` | The definition and checking of the language Core, and sara2core (lexing, parsing, tidying, type checking, lowering; 2026-12-12) | `syntax/`, `compiler/` |

The direction of use is one way, `std <- std.lang <- core`. `std` does not know `core`, so code that extends the language can also use the ordinary std.

This one-way rule applies only to the arrow of "use" (Racket's `require`). The arrow of "the language it is written in" (Racket's `#lang`) is a different one, and may point the other way. std is written in sara whose meaning is decided by core, so it points from std to core. The mark at the head of a file, and the compiler knowing the Up/Down of `二択` by name, are counted on this side too.

The `core` of the mark `(*# core #*)` at the head of a file is the name of the language that this `core/` defines (the same shape as Racket's `#lang`).

The original of core eval is `eval/core_eval.sara` of sarari (2026-12-10). cotta holds copies (`sara2c/tests/core_eval.sara`, and `stage0/core.ml` in OCaml).

Not decided yet: whether to make cotta's `prelude.sara` the original in sarari.

## To other languages (planned, 2026-12-10)

Write side-effect-free libraries in sara and make them easy to embed in other languages. Without passing through C, convert from Core directly to each language.

- Planned: sara2rust, sara2go, sara2wasip3 (a WASI Preview 3 component).
- Candidate (to be decided after seeing the use): sara2ts.
- Core has types (the signatures are copied over), so it can be output to languages that need types too.
- The way of checking takes the same form as the present differential tests. Run cotta's test programs on the output of each language too, and see whether the results are the same.
- `Int` is an integer with no upper bound (2026-12-19). Every backend keeps small numbers as machine integers on a fast path and moves to a big-number representation when an operation would overflow (the same shape as Python and GHC's `Integer`). In the host language it maps to an unbounded integer type (Haskell `Integer`, Go `*big.Int`, Rust an external crate or its own). WIT has no unbounded integer type, so at that boundary it is passed as a decimal string or as a fixed-width type (`s64`), with an error if it does not fit (undecided).
- Not decided yet: what to map a sum to in each language (Rust's `Result` and `enum`, Go's `(T, error)`, etc.). How to expose Japanese names outside in Go (in Go only names that start with a capital letter are visible from outside). What to make the defined failures (overflow, division by 0, overlapping guards) in the host language.
