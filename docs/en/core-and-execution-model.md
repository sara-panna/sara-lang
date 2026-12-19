# The Core and the Execution Model (from v3.1)

Decisions that are not in the specification of v3.2 and later, brought back from v3.1. The notation is as it was at the time. The arrow `->` of `fn` is today's `|->`, the projection `#1` is ①, the postfix `map f*` is today's `map f` (one-dimensional; on paper the roof `*┌──`), applying a box `(!)` is "put the box on an arrow", and `up` / `down` of branches correspond to T / F. Where it disagrees with the current specification, we need to decide which one to take.

## Evaluation and purity

There are no side effects and no destructive assignment. Evaluation is basically eager, from left to right. A box `[ ... ]` is used when passing a procedure as a value, and when representing an infinite stream `Stream` in a form that stops.

Binary operations and comparisons are always read as `a op b` on a bundle `( a | b )` (the upper lane is the left side). `(a | b) -> (/)` is `a / b`.

## Meaning of values and freedom of implementation (as-if)

The meaning of a value in the language is a **copy**. Each time you pass, join, cut out, or edit a list, string, record, and so on, it is treated as if a new value had been made.

However, the implementation may omit copies and share, as long as the result is the same (the as-if rule). This holds because of the following two points.

- Values are immutable, and the language has no destructive rewriting.
- The identity of a value (whether it points to the same region) cannot be observed from the language.

So the implementation can freely choose representations such as the following. The specification fixes only the resulting value.

- **Sharing**: do not duplicate values when passing arguments or assigning; share a reference (reference counting).
- **In-place reuse**: a value with only one reference may be rewritten in place without copying (Perceus reuse).
- **Virtual concatenation**: make `a ++ b` a node that only holds `a` and `b`, and take them out in order when read. `((a ++ b) ++ c)` may be gathered into a sequence of parts `[a, b, c]`.
- **Slicing by reference**: make a slice a reference to the original value with a position and a length (the same idea as a slice of `PnStr`).
- **Editing by a sequence of parts**: hold the editing of a string as a sequence of references to the original string and the added strings (a piece table). For example, `"aec"`, made by replacing the second character of `"abc"` with `"e"`, may be the sequence: the first character of `"abc"`, `"e"`, the third character of `"abc"`.

There are conditions to keep.

- **Validity of UTF-8**: align the boundaries of parts with the boundaries of Unicode scalar values. In any representation, `Str` stays valid UTF-8.
- **Equality and order**: whatever the representation, values with the same content are equal, and the comparison of strings stays in the dictionary order of UTF-8 bytes.
- **Normalization at the boundary**: when handing over to the C ABI (NUL-terminated `PnStr`) or to WIT's `string` / `list<A>`, gather into a flat representation.
- **Graphemes and normalization**: implement `nfc` and `graphemes` on the assumption that they cross the boundaries of parts.

This is a rule that allows freedom of implementation, and it does not change the notation or the types. Proposals and trade-offs for implementation are in `sara2c/TODO.md` of cotta.

## The 7 atoms of the minimal core

| # | Atom | Role |
|---|---|---|
| 1 | sequential composition `->` | flow |
| 2 | parallel bundle `( A \| B )` and `()` | vertical product |
| 3 | exclusive branch `{ A ; B }` and tests | split a sum; a test chooses one arm from a bundle |
| 4 | projection `#1` `#2` | take a component |
| 5 | boxes and recursion | closure creation, `(!)`, `rec` |
| 6 | constants and primitives | |
| 7 | list `< a, b >` | horizontal product (added 2026-12-10) |

A list is not a sum but a horizontal product. Where the parallel bundle `( )` is a vertical product (things that exist at the same time and flow in parallel, with a length decided by the type), the list `< >` is a horizontal product (things in order, with a length not decided by the type, and components of the same type). It is finite, and all of it is there at once. When an infinite sequence is needed, put the rest in `[ ]` (a lazy box), or handle it with a stream at the I/O boundary. What splits a list is the test `uncons` (one is called from the bundle of arms `( fn [ (head | rest) |-> … ] | fn [ () |-> … ] )`). A sum appears only when made into a value in std by `(:)? := uncons (Up | Down)` (`A* => u'(A | A*) +| d'()`). Before, a list was represented by `up (head | rest)` / `down ()`, and `(:)?` was a mechanism that did nothing, but it confused a value of success with the list (`up (1 | <>)` looks like `<1>`), so it was put into the core. The four kinds of brackets `()` `{}` `[]` `<>` each have one job in the core too.

The core has no booleans (2026-12-10). Comparing is also a test like `uncons`: it does not make the result a value, and calls one from a bundle of arms. `Up` / `Down` are names in std, and the core does not know them. When you want a two-rail value, std passes `(Up | Down)` as the arms. See "Two-way splits and tests" in the [language specification](language-spec.md) for details.

All syntactic sugar expands into this form.

The correspondence with the compiler's CoreNode ([lexical-and-ir.md](lexical-and-ir.md)) is as follows.

- Sequential composition `->`: `KLet`, `KApp`, `KVar` (a reference to a bound name)
- Parallel bundle `( A | B )` and `()`: `KTuple`, `KUnit`
- Exclusive branch `{ A ; B }`: `KInject` (attaches which side), `KSwitch` (splits)
- Tests: `KGuard` (a list of arms and `else`). The tests (`Eq`, `Lt`, `Uncons`) are placed only in the arms of `KGuard`, and choose one arm without making a value. The arms are parallel and unordered, and if two or more hold, it stops at runtime. `(:)?` and the sensor `(condition)?` only wrap in `Up` / `Down` inside the arm (2026-12-10; implemented in cotta)
- Projection: `KProj` (take one by position), `KOpen` (open a bundle and give names to all its components. The identity of `(h | t) |->` and `Up(h | t) |->`. If the number of components differs from the number of names, it stops)
- Boxes and recursion: `KLam`. Recursion is not put in Core expressions but expressed as a property of the program (a sequence of groups of definitions). The definitions of a group call each other by name (simultaneous equations). Anonymous recursion `rec [ self |-> … ]` is lifted to a group of definitions in expansion (the captured name is added to the arguments)
- Constants and primitives: `KConst`, `KPrim`
- Lists: `KList` (`<a, b>`), the primitive `Cons` (`(:)`), and the test `Uncons` (`uncons`; `(:)?` is `uncons (Up | Down)` in std)

## Types of Core (2026-12-10)

Core is a typed language. A Core that does not pass the check is not Core. Type annotations are written only in the signatures of functions, and the types elsewhere are read off uniquely from the signatures (bidirectional type checking with local type inference; ML-style type inference is not used).

- A function definition needs a signature. A definition of a value does not, because the type is decided from the expression (2026-12-10). Named functions keep their signatures; inference will not let them be left out (2026-12-13).
- Comparing values of different types with `=` is a compile error (comparing has no meaning in the typed semantics; 2026-12-10).
- The type of `x` in `fn [ x |-> … ]` is the one decided from outside, if there is one (the signature if it is at the head of a definition, and `(head | rest)` and `()` if it is an arm of `uncons`). If it is not decided from outside, sara2core fills it in from how it is used inside that definition (2026-12-13). An `fn` whose type is still undecided at the end of the definition is a compile error. The filled-in type is written into Core's `KLam`, and the Core side only checks against the written type (Core stays check-only).
- This filling-in is not called ML type inference (2026-12-13). It does not generalize the types of names (no let-polymorphism), so it does not use the core of ML inference. It is close to Rust: a function's type is written, and the types of closures inside it are decided from how they are used. The name is not decided yet. Progress is in `TODO.md` at the top of the repository.
- Where a function with type variables is used, the type variables are filled in from the type at that place. The only type variables left undecided are those that do not affect the meaning (parametricity).
- **What the type can decide, the type decides (static dispatch; 2026-12-12).** When one name has several definitions for different types, and the type at that place narrows them to one, that one is chosen at compile time. If it does not narrow to one, it is a compile error. Choosing by looking at a value's type at runtime (dynamic dispatch) is not done. Examples: a bare constructor `.Red` is decided by the expected type, and `x -> in r?` and `x -> in xs?` choose the definition of `in?` by whether the setting is a range or a list. On 2026-12-13, it was decided not to call the filling-in above ML, and not to put an SMT solver in for now (item 10 of the Japanese open-issues.md, on guard overlaps).

The meaning is typed (Church style), and execution does not look at types (Curry style). The execution systems of Core (the evaluator and sara2c) guarantee the following two.

- **Type safety**: a Core that passed the check does not get stuck. The runtime errors that correspond to getting stuck (calling a value that is not a function, splitting a value with no tag, a bundle with the wrong number of components, opening a value that is not a bundle, no matching arm, comparing functions, using `uncons` / `(:)` on something that is not a list) do not occur in a Core that passed the check. Division by 0, overflow of a fixed-width integer, two conditions of a guard holding at the same time, and stack overflow are defined errors, and can occur even when the types match.
- **Correctness of type erasure**: running without looking at types does not deviate from the typed meaning. Core has no form whose behavior changes by type (cases of a sum are told by tags, and the types to compare are split by the shape of values), so this property follows from how Core is built. When a form whose behavior changes by type (such as choosing the implementation by the result type) is put into Core, this guarantee must be reviewed.

## The distributive law

The automatic insertion of `(X | A +| B) ≅ (X | A) +| (X | B)` that existed in v3.1 was removed from the notation on 8 December 2026. A value you carry into a branch gets a name.

## The arrow that connects by skipping failure

On 8 December 2026 the arrows were put together into one, `->?` (on paper, →✓). The `->??` of v3.1 is not used. The rules are in "01 Paper notation" of sara-notation ([docs/en/01-paper-notation.md](https://github.com/sara-panna/sara-notation/blob/main/docs/en/01-paper-notation.md)) and in the [language specification](language-spec.md).

## What to put on the upper rail

Without changing the rule that Yes goes up and No goes down, you choose how to ask.

- **Early-return type**: put the terminating condition or base case above (`<>?`, `= 0?`). Suited to the entrance of recursion.
- **Normal-path-main type**: put the success data above (`(:)?`). Suited to chaining many steps.
- **Visual balance**: put the one that ends short above.

## Loops and iteration

A `-> loop` at the end of an arm of a branch returns to the head of the innermost branch (on paper, ↻). `f^` is dynamic iteration, and `f^3` is iteration a fixed number of times.

## Guidelines for sharing operators across types

We recommend using the same symbol for several types only among types where the meaning and the laws (commutativity, identity element, etc.) agree (Int, Float, numeric vectors). Do not mix list concatenation into `+`, do not set a default value of a list for comparison, and pass how to compare as an argument. Keep type definitions (`type`) and function definitions (`:=`) separate.

## Assumptions of reference counting

If the use count is 0, release at the entrance; if 1, move; if 2 or more, increase. In an arm that does not use it, release at the head. A list cell with a single reference is reused in place.

There are two assumptions for not making cycles.

1. Recursion is expressed by definitions (global names) calling each other, and closures do not capture definitions (they are looked up by name when called).
2. Lazy boxes do not memoize by writing the result back.

## Parallel execution

A dedicated parallel-fold symbol `/|` is not added; the direction was to make the parallel bundle `( A | B )` the unit of parallelization. The hope is that it can be used without being aware of the OS.
