# sara-lang

The specification of **sara**, a pipeline-first language written in sara notation.
(sara-lang is an implementation of sarasara notation.)

```
xs -> keep (_ mod 2 = 0)?          (* keep the even ones *)
xs -> at? (.start + i)             (* i-th item, 1-based, or nothing *)
x  -> ∈ [0, 10)?                   (* is x in [0, 10)? *)
```

These lines are from the spec. The reference implementation does not cover all of it yet.

## What the spec covers

- Syntax and lexing, types and the standard library
- The core language and the execution model (values behave as copies, implementations may share)
- Runtime and WASI boundary, compiler structure
- Open issues

Read it in English at [docs/en/index.md](docs/en/index.md), or in Japanese (the original, with open issues) at [docs/index.md](docs/index.md). Both are set up for GitHub Pages; not published yet.

## Related

- [sara-notation](https://github.com/sara-panna/sara-notation): the notation, design thoughts, requirements
- [cotta](https://github.com/sara-panna/cotta): interpreter `isara`, compiler `sara2c`, typesetter `sara2typst`
- [saralib-std](https://github.com/sara-panna/saralib-std): libraries for sara, written in sara

Made w/ sarang ♥
