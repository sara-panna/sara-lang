# sara-lang

![spec](https://img.shields.io/badge/spec-v3.3-blue) ![status](https://img.shields.io/badge/status-experimental-orange)

> **sara: a pipeline-first language.** Write left to right. Run it, compile it to C, or convert it to Typst.
> This is the place to start.

```
xs -> keep (_ mod 2 = 0)?     (* keep the even ones *)
xs -> at? (.start + i)        (* i-th item, 1-based, or nothing *)
x  -> ∈ [0, 10)?              (* is x in [0, 10)? *)
```

## Try it

The tools are in [cotta](https://github.com/sara-panna/cotta). You need OCaml 4.14+ and dune.

```bash
git clone https://github.com/sara-panna/cotta && cd cotta
dune build
./_build/default/stage0/isara.exe stage0/example.sara
```

```
main = (<3, 2, 1> | "奇数")
```

## What works today

| Status | What | Tool |
|---|---|---|
| runs | interpreter and REPL | `isara` |
| runs | compile to ISO C23 (the first target; others are being considered) | `sara2c` |
| runs | convert to Typst, which renders the paper notation | `sara2typst` |
| not yet | type checker: signatures are read, not checked | |
| considering | `sara2rust`, `sara2go`, ... | |

> [!NOTE]
> Early and experimental. The tools do not cover the whole spec yet.

## The repositories

```mermaid
flowchart LR
  N["sara-notation<br/>the paper notation"] --> L["sara-lang<br/>start here: spec"]
  L --> C["cotta<br/>the tools"]
  S["saralib-std<br/>libraries in sara"] --> C
```

## Syntax at a glance

| Symbol | Meaning |
|---|---|
| `->` | flow data into a function |
| `=>` | function type |
| `\|->` | receive a pattern (branch arm, `fn`) |
| `_` | hole: the value flowing in |
| `( a \| b )` | parallel bundle (tuple, record) |
| `{ A ; B }` | exclusive branch |
| `[ ... ]` | lazy box (`fn [ ... ]` takes input) |
| `< a, b >` | list |
| `A +\| E` | two rails: success or failure |

## From source to output

```mermaid
flowchart LR
  A["Source"] --> B["Lexer"] --> C["Parser"] --> D["Normalize"] --> E["Type check"] --> F["Lowering"] --> G["Core<br/>7 atoms"] --> H["Backend<br/>C23 for now"]
  C --> X["Formatter"]
  C --> Y["Transformer"]
```

## The spec

| | English | 日本語 |
|---|---|---|
| Syntax | [language-spec](docs/en/language-spec.md) | [language-spec](docs/language-spec.md) |
| Types and stdlib | [types-and-stdlib](docs/en/types-and-stdlib.md) | [types-and-stdlib](docs/types-and-stdlib.md) |
| Runtime and WASI | [runtime-and-wasi](docs/en/runtime-and-wasi.md) | [runtime-and-wasi](docs/runtime-and-wasi.md) |
| Core and execution | [core-and-execution-model](docs/en/core-and-execution-model.md) | [core-and-execution-model](docs/core-and-execution-model.md) |
| Compiler | [compiler-architecture](docs/en/compiler-architecture.md) | [compiler-architecture](docs/compiler-architecture.md) |
| Lexing and IR | [lexical-and-ir](docs/en/lexical-and-ir.md) | [lexical-and-ir](docs/lexical-and-ir.md) |
| Requirements | [requirements](docs/en/requirements.md) | [requirements](docs/requirements.md) |
| Formatter and IDE | [formatter-and-ide](docs/en/formatter-and-ide.md) | [formatter-and-ide](docs/formatter-and-ide.md) |
| Open issues | | [open-issues](docs/open-issues.md) |
| Research notes | | [research-notes](docs/research-notes.md) |
| Trial: spec as sara formulas | | [spec-in-sara](docs/spec-in-sara.md) |
| Technical inspirations | [inspirations](docs/en/inspirations.md) | [inspirations](docs/inspirations.md) |

How to write it on paper: [sara-notation](https://github.com/sara-panna/sara-notation). Both doc sets are ready for GitHub Pages (not published yet).

*Made w/ sarang ♥*

## License / ライセンス

© NyanRus

| What / 対象 | License |
|---|---|
| Text and figures / 文章と図 | [CC BY 4.0](LICENSE) ([summary](https://creativecommons.org/licenses/by/4.0/)) |
| Code examples / コード例 | [CC0 1.0](LICENSE-CC0) ([summary](https://creativecommons.org/publicdomain/zero/1.0/)) |

Third-party libraries keep their own licenses.
外部のライブラリは、それぞれのライセンスに従います。
