# Language Specification: Lexing and Syntax (SPEC v3.3)

Types and the standard library, runtime and WASI, the core and the execution model, compiler structure, and lexing and intermediate representation are in the child files.

- [types-and-stdlib.md](types-and-stdlib.md)
- [runtime-and-wasi.md](runtime-and-wasi.md)
- [core-and-execution-model.md](core-and-execution-model.md)
- [compiler-architecture.md](compiler-architecture.md)
- [lexical-and-ir.md](lexical-and-ir.md)

## Files

The extension of a source file is `.sara` (it used to be `.pn`). The compiler does not look at the extension, so old `.pn` files can still be read.

### The mark at the head of a file

`(*# core #*)` is a mark that can be placed only at the head of a file (before any code). It is separate from the ordinary comment `(* … *)`, and the compiler reads it. `(*# core #*)` means "this file is Core, written by the compiler"; only in a file with this mark can you write names the compiler gave (names beginning with `%`, such as `%in`). When the compiler outputs Core, it writes this mark at the head. You rarely write it by hand, but you can (2026-12-10). A mark with a word the compiler does not know is a compile error.

The word in the mark is the name of the place that defines the language. `core` means the language defined by `core/` of sarari (saralib-std). It has the same shape as Racket's `#lang racket/base` pointing at the module that defines the file's language (2026-12-10).

Core is a part of sara, and every form of Core has a way to be written in sara. So the aim is that Core output by the compiler can be compiled and run as sara as it is.

### use (2026-12-11)

The standard (the files directly under `std/` of sarari) is read without being written. Other modules are read with `use`.

```
use std.lang;
use core.types;
```

The `.` in the name separates places inside sarari (`core.types` is `types` in `core/`). The current implementation (cotta) allows `use` only at the head of a file (before code), and looks for `a/b.sara`, then `a/b/b.sara`. Where to look, and what happens when two definitions have the same name, are not yet decided in the spec.

### export (2026-12-19)

The definitions a module shows to the outside are listed with `export` as the last statement of the file. `use` takes things in at the top; `export` shows things at the bottom.

```
use core.types;

sumTo : Int => Int;
…
loop : Int => Int => Int;
…

export sumTo, loop;
```

- `export` can be written only at the end of a file (after the definitions, and after `main` if there is one). Following the top-to-bottom property that names are defined above where they are used, the listed names are already defined above. It may be split into several statements, but a definition after it is an error.
- Names are written exactly as defined, including the question mark of a question (`export same?;`). A listed name must be defined in that file, and listing the same name twice is an error.
- If there is at least one `export`, the definitions not listed belong to the module alone. They are not visible to a file that `use`s it, and defining the same name there does not clash (inside the module, its own definitions keep using each other).
- A file without `export` shows all its definitions, as before.
- Only value definitions are shown or hidden. `type` declarations and constructors are always visible for now.
- When writing a library (cotta's `sara2c --lib`), the definitions listed in `export` are exposed to the outside language (such as Haskell) in the listed order. Each listed definition needs a signature whose types can be passed to the outside.

Background: three forms were compared: listing names, putting `pub` before a definition, and changing the signature symbol to `:>`. Listing was chosen because it shows the module's face in one place. Names are written twice, but the compiler reports any mismatch. The list was first placed next to `use` at the head of the file, but that meant listing names not yet defined, which breaks the top-to-bottom property, so it was moved to the end. This also matches writing on paper, where the steps come first and the conclusion last (2026-12-19).

## Symbols

| Symbol | Meaning |
|---|---|
| `->` | pipeline composition |
| `=>` | function arrow of types |
| `\|->` | receive a pattern (arms of a branch, inside `fn [ ]`) |
| `-> : type` | type memo (the value passes unchanged and the type is checked) |
| `_` | hole |
| `()` | the empty value |
| `( ... \| ... )` | parallel bundle, tuple, labeled record; each lane is evaluated independently |
| `⊤` / `transpose` | from `Aⁿ` to `A*`; on `(A*)*` it transposes a matrix |
| `{ ... ; ... }` | exclusive branch |
| `[ ... ]` / `「 ... 」` | lazy box (runs when put on an arrow). With `fn` in front it is a function that takes input; with `*`, `/`, `\` it is a higher-order gate |
| `< a, b, c >` | list; empty `<>`, one element `<a>`; no trailing comma |
| `:=` | definition |
| `=` / `=.` | equality of discrete values / of decimals (there is no `==`) |
| `.IDENT` | leading-dot notation |

> [!IMPORTANT]
> There is no symbol for discarding a value, and silently discarding a value mid-flow is a compile error (except at the head of a lane and of a branch arm).
> The comparison `<` needs whitespace on both sides, so a `<` with no whitespace after it starts a list (`rev <1, 2>`).

## Numbers and literals

- **Integers**: `Int` is an integer with no upper bound (the same as integers on paper). The fixed-width integers are `Int8`, `Int16`, `Int32`, `Int64` and `UInt8` (also `Byte`), `UInt16`, `UInt32`, `UInt64`. `42`, `1_000_000`, `0xFF`, `0b1010`, `0o755`. A literal with no suffix is an `Int`; the width is decided by a suffix such as `42u8` or `7i64` (`i8` to `i64`, `u8` to `u64`) or by the expected type.
  - Operations on `Int` do not overflow. They stop only when memory runs out.
  - For fixed-width integers, an out-of-range literal is a compile error, and overflow in an operation is a runtime error.
  - Background: `Int` used to be `int64_t`, and the widths were named `I8`–`I64` and `U8`–`U64`. To remove the gap where a hand-written formula overflows on a machine, `Int` became unbounded and 64 bits is written by name as `Int64`. The names follow the same form as Haskell and Swift (2026-12-19).
- **Decimals**: `Float` (double), `F32`, `F64`. Digits are needed before and after the decimal point; `.5` and `5.` are syntax errors.
- **Decimal operators**: `+.` `-.` `*.` `/.` `=.` `!=.` `<.` `>.` `<=.` `>=.`
- **Strings**: `"..."`, `r#"..."#`, `f"..."`. `\n` `\t` `\"` `\\` `\u{HEX}` are expanded. A character is `'a'`, with type `Char`. To write a curly brace itself inside `f"..."`, double it, `&#123;&#123;` and `&#125;&#125;` (the description of v3.2).

## Precedence (strongest first)

| # | Form | Assoc. |
|---|---|---|
| 1 | atoms: literals, identifiers, `_`, brackets, `.ident`, `u.field`, `u.1`, ①–⑳, ⓐ–ⓩ | left |
| 2 | postfix `?` | none |
| 3 | juxtaposition application `f x` | left |
| 4 | `⊤` | right |
| 5 | `*` `/` `*.` `/.` `mod` | left |
| 6 | `+` `-` `+.` `-.` | left |
| 7 | `++` | right |
| 8 | `..=` `..<` | none |
| 9 | `in` `∈` and comparisons | none (no chaining) |
| 10 | `->` | left |
| 11 | `pat \|-> body` | right |
| 12 | `:=`, `rec name :=` | none |

- In one dimension, map and folds are the named functions `map`, `fold_left`, `fold_right` (the paper roofs such as `*┌──` are paper-only; 2026-12-11; their types are in "Map and folds" of [Types and the Standard Library](types-and-stdlib.md)).
- `mod`, `++`, and comparisons need whitespace on both sides.
- No negative literals and no unary `-`. Write `0 - 1` and `0.0 -. 1.5`.
- The end of an index is `.end`; the one before it is `.end - 1`.
- Membership is `x -> ∈ interval?` or `x -> in xs?` (it also works on lists; 2026-12-12). The `?` of other conditions goes on a bracketed expression. The `?` of a question name goes at the end of the call (see "Marks on names" below). `x ∈ (0 ..< 10)?` with a left side is an error.

## Application

`x -> f` and `f x` are both the application `App(f, x)`. But `f x` can be written only when the result is still a function, and the last piece of data is flowed with `->` (checked by the type checker). Tags too are built by flowing the content, as in `( head: n | tail: t ) -> Cons`. A higher-order function with several arguments is curried, as `A => B => C`.

```
i -> Index.of          (* Index.of i is an error *)
pair -> maxBy k   ==>  App(App(maxBy, k), pair)
xs -> keep pred?  ==>  App(App(keep, pred?), xs)
```

### The signature's [ data => result ] (2026-12-11)

The rightmost part of a signature can be written as `[ data => result ]`. The meaning is the same as `=>`; the writer shows where to flow in with `->`. Outside the brackets are the settings (passed by putting them after the name), and inside are the data that flows in and the result.

```
lookup : A* => [k'(A*) => A]      (* key -> lookup table *)
map    : (A => B) => [A* => B*]   (* xs -> map f *)
rev    : [A* => A*]               (* no settings *)
(++)   : [(A* | A*) => A*]        (* data of equal standing is made a bundle *)
add     : Int => [Int => Int]     (* use it by flowing: x -> add 1 *)
adderOf : Int => (Int => Int)     (* receives the function itself as a value *)
```

- There is exactly one `=>` inside the brackets. If two or more pieces of data flow in, make them a bundle.
- Put exactly one pair of brackets, at the rightmost.
- You may write it (or not). A definition that has it checks the following.
  - Settings are passed by putting them after the name. `add 1 2` is an error (write `2 -> add 1`).
  - The incoming value goes inside the brackets, so the settings must be complete before it. `1 -> add` is an error.
  - `_` can be placed only at a position inside the brackets (`7 -> add 1 _` is fine, `1 -> add _ 2` is an error).
- The type inside the brackets (the type `Int => Int` of `add 1`) is the type of the function you put after `->`.

A definition without it checks nothing yet (the rule above, "`f x` can be written only when the result is still a function", is also not yet checked in stage0).

## Parallel bundle

An implicit insertion of `_ ->` into `( f | g )` is not done. A lane that takes input needs `_` written.

### Taking out components

The components of a bundle (tuples and labeled records) can be taken out by position or by name.

- **By position**: `_.1`, `_.2`, …, `_.n` (1-based). On paper they are also written with the circled numbers ①–⑳, with the same meaning. Position can be used even when the bundle has labels, and also for a named bundle (a type with one tag). The order is the order declared in `type` (2026-12-12). With `type Arm := Arm ( sum: Int | tag: Int | bind: Str | body: Core );`, `_.1` is sum and `_.4` is body. A position out of range is a type-check error.
- **By name**: `_.name`. On paper, the hole subscript `◦_name`.
- **Circled letters**: for a one-letter name, `ⓐ`–`ⓩ` and `Ⓐ`–`Ⓩ` can be used, with the same meaning as `_.a`. They can be used only when the input type has a component labeled `a`, and otherwise are a type-check error (for example when the signature binds `a` to the input, as in `(a: Float | b: Float | c: Float) => …`). A variable `a` is accessed by writing `a`, and a hole is always about the input, so `ⓐ` is never mixed up with a variable.

A position depends on the order of declaration of a labeled bundle. If you swap the order of labels, a reference by position between components of the same type silently points to a different component, so use it only where the order has meaning.

### Receiving by name

`v -> (a | b) |-> body` opens the incoming bundle and gives names to its components. `v -> x |-> body` names the incoming value `x` as it is, without opening it (same as `(x) |->`; 2026-12-10). A name can be used only inside the body. A name of a standard constructor (such as `上`) cannot be used as a name.

### Applying the same function to each lane: eachLane (2026-12-11)

`(a | b | c) -> eachLane f` is the same as `(a -> f | b -> f | c -> f)`. It applies the same function to each lane of a bundle, and the number of lanes and their labels stay as they are. It has a name different from `map`, which applies to each element of a list (the lanes of a bundle are parallel components, not elements of a list).

```
(c | lo | hi) -> eachLane codePoint -> (x | l | h) |-> …
```

It can be used only where the number of lanes is known from the shape of the bundle.

## fn and rec

`fn [ pattern |-> expr ]` and `fn [ expression that uses _ ]` are anonymous functions. A self-recursive definition requires `rec`, and a circular reference in a definition without `rec` is a compile error. For mutually calling functions, first declare the group as `rec even : Int => Str and odd : Int => Str;` (connect signatures with `and`), then define them one by one as `even := ...;` and `odd := ...;`. `rec` is not put on the members' definitions. Names and types (meanings) are declared above where they are used, and only the contents are below; this keeps the property of reading from top to bottom. Members may be defined anywhere below the declaration, with helper definitions in between (a member can use helpers above itself). From a definition outside the group, you cannot use a member until all of them are defined. If there is no definition for a declared member, it is an error. Only the outermost function definitions can be made a group. Tail calls inside a group do not grow the stack either. If a group cannot be formed, rewrite it as one recursive function that holds, as an argument, which one to run. Anonymous recursion is `rec [ self |-> expr ]`. A self-call in tail position (including the end of each arm of a branch) becomes a while loop.

When `fn [ … ]` is put as an argument of a function, wrap it in parentheses (`xs -> map (fn [ _ + 1 ])`). `map fn [ … ]` would read as `map fn` (2026-12-11).

A function that receives the pipeline's input starts its right side with `_`. This is not needed for `fn [ x |-> ... ]`, which receives by name, or for a definition that takes everything it needs as arguments on the left.

```
addWeighted := fn [ (x | y) |-> (x * 2) + y ];

reverse : A* => A*;
reverse := _ -> rev <>;
rec rev : A* => A* => A*;
rec rev acc := _ -> (:)? -> { Up(h | t) |-> t -> rev ((h | acc) -> (:)) ; Down |-> acc };
```

## Lazy boxes

`[ expr ]` wraps expr without evaluating it, and its type is `() => A`. A box that takes input is written `fn [ ... ]`, and using the input `_` in a box without a marker is an error (boxes of `*`, `/`, and `\` do not take `fn`). Putting it on an arrow as in `() -> box` evaluates it. If you do not put it on an arrow, it can be carried around as a value. The result is not remembered.

```
type Stream A := Empty +| Cons ( head: A | tail: (() => Stream A) );

rec from : Int => Stream Int;
rec from n := ( head: n | tail: [ (n + 1) -> from ] ) -> Cons;

head2? : Stream A => u'A +| d'();
head2? := _ -> {
  Empty |-> _ -> inD;
  Cons(head: _ | tail: t) |-> (() -> t) -> {
    Empty |-> _ -> inD;
    Cons(head: h2 | tail: _) |-> h2 -> inU
  }
};
```

Success and failure are always returned wrapped in `inU` / `inD`.

`inU` / `inD` can be written `上` / `下` in Japanese-text notation (a different word from the swap `上下` of a 2-element bundle).

`上` / `下` are defined in std with the type written, as in `上 := 二択.Up;`. A definition whose right side is only a constructor name (`赤 := Red;`) is an error; write `色.Red` with the type. A bare constructor name gets its type from the position where it is placed, and the right side of a definition has no such position. `Up` is not treated specially either (2026-12-12).

## where

At the end of the right side of a definition you can write exactly one `where ( name := expr | ... )`. It cannot be nested. In the normalizing step it is rearranged into a form where it is defined first, so Core does not change. Each row is independent, as with the lanes of a bundle; the definition's arguments and outer definitions can be used, but names of other rows cannot. As with a bundle, a row that uses the input has `_` written (`_` is the input the definition received; for a labeled one, take it out as `_.a`). The contents of `where` are all computed first, even if there are arms of the body that do not use them. A computation guarded by a condition (such as `sqrt` of a negative value) goes inside the arm.

## Branches

In `{ Up |-> a ; Down |-> b }`, the content of each rail is passed to its arm. The condition `?` gives the input itself to both sides, and the extracting `?` gives the extracted value to the T side and `()` to the F side. The content of `u'A +| d'E` cannot be used until it is opened with `{ }`. `->?` advances the success side keeping the two rails (if the next processing carries the question mark `?` or the attempt mark `try`, success or failure is returned by that processing; otherwise it is wrapped in `inU`; see "Marks on names" below). The `_` in `Tag(pat) |-> rhs` is the content with one tag peeled off. The content does not flow by itself, so to flow it, write `_ ->`. A note for humans can be attached to the `Up` / `Down` markers with `#` (`Up#List`), and the compiler does not check it. Whitespace before `#` and `(` does not change the meaning. A branch that ends with `else` is a condition guard. An arm that uses the input receives it with one of `_`, ①②, or a pattern, and a form that puts only a function (such as `Down |-> inD`) is an error.

### Two-way splits and tests (2026-12-10)

A two-way split is two lanes drawn above and below on paper. On paper you do not write `Up` / `Down`; you draw them by position, above and below, and with 𝕋 / 𝔽. One dimension has no position, so std gave names to those positions (`type 二択 A B := Up A +| Down B;`; 二択 means "two-way choice"). It rides on the common understanding that positive things go above and things that are not go below. The core of the language (parser, Core, runtime) has neither `Up` / `Down` nor booleans.

**A test chooses one from a bundle of arms.** Processing that branches by looking at a value (comparing, looking at whether a list is empty) is called a test. A test receives a bundle of two arms stacked vertically, `( fn [ upper arm ] | fn [ lower arm ] )`, calls only one of them, and returns what that arm returned. The arms are boxes, so an arm that was not called does not run even when they are lined up. The layout is the same as a parallel bundle, but unlike a parallel bundle, which computes all rows, only one runs. The `{` on paper is read as shorthand for putting the boxes of the arms stacked at its upper right and lower right.

What is passed to the called arm:

| Test | Upper arm | Lower arm |
| --- | --- | --- |
| `uncons` (split a list) | `(head \| rest)` | `()` |
| Comparing (`=`, `<`, etc.) | `()` | `()` |
| Sensor `(condition)?` (std) | the input | the input |

The names of tests do not carry `?`. They do not return success or failure as a value; they return what the arm returned, as it is.

**The form with `?` is the bundle of arms `(Up | Down)` passed in.** When you want to receive a two-rail as a value, pass `Up` and `Down` themselves as the arms.

```
(:)? : A* => u'(A | A*) +| d'();
(:)? := uncons (Up | Down);
```

Writing `xs -> (:)? -> { Up(h | t) |-> a ; Down |-> b }` makes the compiler expand std and fold it into `xs -> uncons ( fn [ (h | t) |-> a ] | fn [ () |-> b ] )`. No boxes of `Up` / `Down` are made. When returning a two-rail as a value or connecting with `->?`, use the form with `?`. The `?` of a name is the mark of "returns a two-rail as a value". A function whose lower lane carries a reason for failure gets the `try` mark instead of `?` (see "Marks on names" below).

**Comparison only inside guards and sensors.** `a = b` and `a < b` can be written only in the condition of a condition guard `{ (a = b)? -> … ; else -> … }` or inside a sensor `(◦ < 10)?`. Writing them anywhere else is a compile error (there is no boolean to hold the result of the comparison). When you want to keep the answer of a comparison as a value, make it a two-rail with a sensor (`(◦ = b)?` is `A => u'A +| d'A`).

**There is no test that asks an open type at runtime.** "Is this a list?" is decided by the type at compile time (`(:)?` can ask only a list, and asking anything else is a compile error). For an `A` that can hold anything, there is no mechanism (like `instanceof`) to inspect the type of the content at runtime. It would break what the signature promised about `A` (that the content of `A` is not touched). Which case of a sum it is can be told by the tag stamped when the value was made. A lower lane with type names lined up (`d'ParseErr +| d'EvalErr`) is a closed list in which every possible type is listed in the signature, so it is allowed to be split by type names (see "Partial pattern matching" below).

### Marks on names: the question `?` and the attempt `try` (2026-12-12)

A function that returns a two-rail as a value gets one of two marks, depending on what comes in its lower lane.

| Mark | What comes in the lower lane | Examples |
| --- | --- | --- |
| question `?` | the input itself, or `()`. The answer was only "no"; it is not a failure | `same?`, `nth?`, `lookup?`, `in?`, `(:)?`, sensors `(condition)?` |
| attempt `try` | a reason for failure (`ParseErr`, `Fault`, ...) | `tryParse`, `tryEval`, `tryLookup` |

- **A question is treated like a sensor.** It answers in the form of the condition `?` (the input on both sides) or the extracting `?` (the extracted value up, `()` down).
- **The `?` of a question goes at the end of the call.** The declaration is `same? : A => A => u'A +| d'A;`, and a use is written `x -> same y?`, read as "is x the same as y?". With no settings, write the name as it is, as in `xs -> (:)?`. `nth 3?`, `lookup k?` and `in xs?` have the same shape.
- **Telling them apart**: when the head name of a call is not found without `?` but is found with `?`, the `?` at the end of the call is that name's mark. `keep even?` passes `even?` to `keep`, because `keep` exists. Defining the same name both with and without `?` is an error.
- **The `try` mark**: a name that starts with `try` and whose next character is not a lowercase ASCII letter (`tryEval`, `try読む`, and `try` itself). `trying` has no mark.
- **A function that always goes down gets no mark** (`fail`). Placed after `->?` it would be wrapped in `inU` and the types would not fit, so return it from an arm of `{ }`.
- After `->?`, a question (a call ending in `?`) or an attempt (a `try` name) is left to decide success or failure itself (flat); without a mark it is wrapped in `inU` (lift).
- **Marking a nameless function.** A `fn [ ]` has no name, so it carries no mark. To pass a `fn` that returns success or failure to `->?`, wrap it in std's `try`. `try` only returns the function it receives, and `try (fn [ ])` is a call whose name is `try`, so it carries the attempt mark (2026-12-12). Arms that only pass the lower lane along (`Down(m) |-> m -> inD`) then need not be written.

```
(* before *)
closedBy? sep close item := _ -> sepBy? sep item -> {
  Up(xs | st) |-> st -> expect? close -> { Up(st2) |-> (xs | st2) -> inU ; Down(m) |-> m -> inD } ;
  Down(m) |-> m -> inD
};

(* after: "read them separated, and if that works, try closing with close, and if that works, return xs and the rest" *)
closedBy? sep close item := _ -> sepBy? sep item
  ->? try (fn [ (xs | st) |-> st -> expect? close ->? fn [ st2 |-> (xs | st2) ] ]);
```

Background: before, both functions that can fail and questions were marked by one `?` in the name (`same?`, `fail?`, the evaluator's `lookup?`). Things whose lower lane carries a reason and things whose lower lane does not had the same mark, and read aloud, "ask" and "try" were mixed. A `!` on the name was also floated, but following Julia's `tryparse`, things that can fail were split off as `try`.

### Rules of `->?`

1. If the left side is not a two-rail, it is a compile error.
2. What can be placed after it is only a function (a name, a call, or `fn [ ]`); anything else is an error. An unmarked `fn [ ]` is wrapped in `inU` (lift). To leave success or failure to the `fn`, write `try (fn [ ])` (see "Marks on names" above; 2026-12-12).
3. The `+|` of types is a sum (any one), and has no order (`A +| B` and `B +| A` are the same type). What decides the upper and lower lanes is not the arrangement of `+|` but the marks. `u'T` is the upper lane and `d'T` is the lower lane (declared in std as `typealias u'T := Up T;`). A sum without marks (`type 色 := Red +| Green +| Blue;`) has neither an upper nor a lower. To make a two-rail, write the marks. There is one upper; two is a compile error. The set of reasons for failure is lined up in the lower lane by name (type). The inside of the lower lane is an unordered `{ }`, split by type names (see "Partial pattern matching" below; exhaustiveness is checked). When two or more types are lined up in the lower lane, use only types declared with `type` (`d'Str +| d'Int` cannot be written). A value of a declared type carries the tag stamped when it was made (the number of the sum and the tag), so the number of the sum serves as the name of the type as it is, and no new tag is needed (2026-12-10). The set of failures is written only in a flat form. The `Down` type is added to the lower lane for each link of the chain (example: `run : Str => u'Str +| d'ParseErr +| d'EvalErr +| d'ShowErr`). The same name in the same lane is merged into one (`d'Str +| d'Str` is `d'Str`), and it is a compile error only when the same name has a different content type. Upper and lower are not merged even if the content type is the same. `u'() +| d'()` is two values, and even if the element type is `()` with `at?`, you can tell whether it was inside or outside the range (to avoid the collapse of undefined and null into one in JSON). The sum in a signature is not omitted but written explicitly. The IDE shows it in a flat form with marks. `|` is parallel (product), and `+|` is a sum (one or the other). `mapDown : (E => F) => (u'A +| d'E) => (u'A +| d'F)` is an arbitrary tool that changes only the content of `Down`, and `f` is a function that does not fail (the name is provisional).

The `a ..= b` (both ends included) and `a ..< b` (upper end not included) after `in` / `∈` become a `Range` (`x -> in (0 ..< 10)?`). The bracket forms such as `[a, b)` and `(a, b]` are an old form and are not used (2026-12-17). If what follows `in` / `∈` is a list, it is membership in the list (`x -> in <"リンゴ", "ミカン">?`; it replaces the former `oneOf?`; 2026-12-12).

### Partial pattern matching (2026-12-10)

A pattern may stop partway. `Down(_)`, that is, `Down`, accepts both `Down(ParseErr …)` and `Down(EvalErr …)`. However many types are lined up in the lower lane, you can look only at the lane and receive them all with one arm. This is called partial pattern matching.

```
s -> run -> { Up(out) |-> out ;
              Down    |-> "失敗しました" }
```

(The string means "failed".)

To split the received content further, open `{ }` again inside the arm.

```
s -> run -> { Up(out) |-> out ;
              Down |-> _ -> { ParseErr(p) |-> … ;
                              EvalErr(e)  |-> … } }
```

Lining up an arm of the upper lane and type names of the lower lane in the same `{ }` without writing `Down` (`{ Up(out) |-> … ; ParseErr(p) |-> … }`) is an error. It would be a special case that silently discards `Down`.

Instead, the type's mark can be used as it is for an arm's marker. `d'ParseErr(p) |->` is a short way to write `Down(ParseErr(p)) |->`, the same shape as the type `d'ParseErr` (and `u'T(x) |->` likewise means `Up(T(x)) |->`). The name written in an arm is always a constructor. `ParseErr(p)` is a pattern of the constructor `ParseErr`, so `p` is its content. Even if constructors of different types are lined up in the lower lane, they are told apart by the identity of the constructor (the number of the sum and the tag). The form `d'ParseErr(p)` and the form of receiving with `Down` and opening `{ }` inside the arm have the same meaning.

```
s -> run -> { Up(out)       |-> out ;
              d'ParseErr(p) |-> … ;
              d'EvalErr(e)  |-> … }
```

Exhaustiveness is checked by whether you wrote all the type names lined up in the lower lane, or received the whole lower lane with `Down |->` (`Down(e) |->`).

### The order of arms and `else` (2026-12-10)

`{ }` has no order. The arms of patterns must not overlap, and the meaning is the same however you reorder them. The arms are lined up by a person in the order they want to show (the main cases on top, for example). Writing `Down |->` and `d'ParseErr(p) |->` in the same `{ }` is a compile error as an overlap, because `ParseErr` hits both.

To receive everything other than the arms you named, write `else |->`. `else` is a special marker that receives "none of the other arms", and only one is allowed in one `{ }`, placed last. Placing it anywhere but last is a compile error. The order of the other arms is decided by a person, but only `else` is last so that it can be read as "other than what has been listed so far". `else` does not peel a tag; it receives the value as it is. The type of `_` narrows to what the other arms did not receive.

```
s -> run -> { Up(out)       |-> out ;
              d'ParseErr(p) |-> … ;
              else          |-> … }        (* _ : d'EvalErr +| d'ShowErr *)
```

To pass the remainder on as it is, write `else |-> _`.

The `else` of a condition guard also means "none of the others", and is placed last.

**The conditions of a guard are parallel.** Since the arms do not overlap, the answer is the same whichever condition is asked first. The conditions of a guard have no order, and all but `else` are asked in parallel. All the conditions are computed, so, as with `where`, you cannot guard one condition with another. When you need the earlier answer (asking `n / d` only when `d` is not 0, for example), write a nested `{ }` inside `else`. Nesting appears only where there is a dependency.

```
{ (d = 0)? -> … ;
  else -> { (n / d > 1)? -> … ; else -> … } }
```

**If two or more conditions hold at the same time, stop.** At runtime it stops with "two conditions held at the same time". The compiler finds overlaps it can find at compile time as much as possible (conditions that compare the same value with a constant, intervals such as `in (0 ..< 10)` and `in (10 ..< 20)`, and so on). The ideal is that all overlaps can be found by types alone. To write so that they do not overlap, the interval membership `x -> in (10 ..< 20)?` can be used.

In Core, a test has only two arms, so a guard is built by stacking two-way tests. The order of stacking has no meaning, and the implementation may choose (as-if). The display (`isara --core`) shows it returned to a flat guard.

## Paper and text

How to write on paper is in sara-notation's [paper notation guide](https://github.com/sara-panna/sara-notation/blob/main/docs/en/01-paper-notation.md). That page uses paper forms only, so the one-dimensional forms you type are collected here (moved from the guide's side notes on 2026-12-13).

| Paper | Text | Role |
|---|---|---|
| `→` | `->` | data pipeline |
| `⇒` | `=>` | function arrow in types |
| `↦` | `\|->` | take on the left, map to the expression on the right |
| hole `◦` | `_` | seat for the value flowing in |
| ①, ②, …, ⑳ (`◦_1`, `◦_2`) | `_.1`, `_.2`, …, `_.n` | take a bundle component by position |
| `◦_name`, `ⓐ` for one letter | `_.name`, `_.a` | take a bundle component by name |
| stacked in `( )` | `( … \| … )` | parallel bundle |
| arms stacked in `{ }` | `{ … ; … }` | branch |
| `⟨ ⟩` | `< >` (elements separated by commas) | list |
| roof `┌──` (or `「 」`) | `[ ]` | lazy box, `fn` function |
| `*┌──`, `↗┌──`, `↖┌──` | `map`, `fold_left`, `fold_right` | map and folds (see the note under precedence) |
| 𝕋 at top right, 𝔽 at bottom right of a two-way branch | `Up`, `Down` | arms of a two-way branch |
| `(h \| t)` right after 𝕋 | `Up(h \| t)` | name the contents in an arm |
| a memo in place of 𝕋 / 𝔽 | `Up#List`, `Down#Empty` | memo for people |
| a box placed on an arrow | `() -> b` | run the box |
| `→✓` | `->?` | move only the success side, keeping two rails |
| `→ 上` / `→ 下` | `-> inU` / `-> inD` | close an arm, keeping two rails |
