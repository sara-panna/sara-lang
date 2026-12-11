# sara-lang

![spec](https://img.shields.io/badge/spec-v3.3-blue) ![status](https://img.shields.io/badge/status-experimental-orange)

> **The specification of sara**, a pipeline-first language written in sara notation.

## ✨ Syntax at a glance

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

```
xs -> keep (_ mod 2 = 0)?     (* keep the even ones *)
xs -> at? (.start + i)        (* i-th item, 1-based, or nothing *)
x  -> ∈ [0, 10)?              (* is x in [0, 10)? *)
```

## 🏗️ From source to output

```mermaid
flowchart LR
  A["Source"] --> B["Lexer"] --> C["Parser"] --> D["Normalize"] --> E["Type check"] --> F["Lowering"] --> G["Core<br/>7 atoms"] --> H["Backend<br/>C23 for now"]
  C --> X["Formatter"]
  C --> Y["Transformer"]
```

## 📚 The spec

| | English | 日本語 |
|---|---|---|
| Syntax | [language-spec](docs/en/language-spec.md) | [language-spec](docs/language-spec.md) |
| Types and stdlib | [types-and-stdlib](docs/en/types-and-stdlib.md) | [types-and-stdlib](docs/types-and-stdlib.md) |
| Runtime and WASI | [runtime-and-wasi](docs/en/runtime-and-wasi.md) | [runtime-and-wasi](docs/runtime-and-wasi.md) |
| Core and execution | [core-and-execution-model](docs/en/core-and-execution-model.md) | [core-and-execution-model](docs/core-and-execution-model.md) |
| Compiler | [compiler-architecture](docs/en/compiler-architecture.md) | [compiler-architecture](docs/compiler-architecture.md) |
| Lexing and IR | [lexical-and-ir](docs/en/lexical-and-ir.md) | [lexical-and-ir](docs/lexical-and-ir.md) |
| Open issues | | [open-issues](docs/open-issues.md) |

> [!NOTE]
> The reference implementation ([cotta](https://github.com/sara-panna/cotta)) does not cover the whole spec yet. Both doc sets are ready for GitHub Pages (not published yet).

## 🔗 Related

[sara-notation](https://github.com/sara-panna/sara-notation) · [cotta](https://github.com/sara-panna/cotta) · [saralib-std](https://github.com/sara-panna/saralib-std)

*Made w/ sarang ♥*
