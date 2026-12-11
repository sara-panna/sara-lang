# sara-lang (docs, English)

[日本語](../index.md) · [Repository README](https://github.com/sara-panna/sara-lang#readme)

The specification of **sara**, a pipeline-first language written in sara notation. It covers lexing and syntax, types and the standard library, the runtime, the core and the execution model, and the compiler structure.

The notation itself (design thoughts, the paper notation, requirements) is in `sara-notation`.

| File | What it is |
|---|---|
| [language-spec.md](language-spec.md) | Lexing and syntax (SPEC v3.3) |
| [types-and-stdlib.md](types-and-stdlib.md) | Types and the standard library |
| [runtime-and-wasi.md](runtime-and-wasi.md) | Runtime and WASI (C23 ABI, WIT boundary) |
| [core-and-execution-model.md](core-and-execution-model.md) | The core and the execution model (from v3.1) |
| [compiler-architecture.md](compiler-architecture.md) | Compiler architecture |
| [lexical-and-ir.md](lexical-and-ir.md) | Types for lexing and the intermediate representation |

Not translated (Japanese only): [open-issues](../open-issues.md) (working notes on undecided points) and [pipec-status](../pipec-status.md) (the state of the old compiler).

Made w/ sarang ♥
