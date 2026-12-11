# Runtime and WASI

## C23 ABI

The standard target is ISO C23 (little-endian: x86_64 / arm64 / wasm32). Compatibility macros for C11 and wasi-sdk are gathered in the headers. Functions that return ownership get `[[nodiscard]]`.

`PnStr` 16 B (SSO needs no allocation, slices are shared by RC), `PnSpan` 16 B, `PnIndex` 16 B, `PnRangeI64` 24 B, `PnIndexRange` 40 B.

## pn_str.h

```c
typedef char32_t PnChar;
typedef struct { int64_t start; int64_t end; } PnSpan;

typedef struct {
  uint32_t rc;
  uint32_t cap;
  char8_t  data[]; /* NUL-terminated immutable UTF-8 (cap + 1) */
} PnStrBuf;

typedef struct {
  PnStrBuf *buf;
#if UINTPTR_MAX == 0xFFFFFFFFu
  uint32_t  _pad;
#endif
  uint32_t  off;
  uint32_t  len_tagged; /* bit31=Slice, bit30=ASCII, bit0..29=len */
} PnStrSlice;

typedef struct {
  char8_t bytes[15]; /* at most 14 B + '\0' */
  uint8_t tag_len;   /* bit7=0(SSO), bit6=ASCII, bit0..3=len */
} PnStrInline;

typedef union { PnStrInline inl; PnStrSlice slc; } PnStr;

_Static_assert(sizeof(PnStr) == 16, "PnStr must be exactly 16 bytes");
_Static_assert(offsetof(PnStrInline, tag_len) == 15, "tag_len at byte 15");
_Static_assert(offsetof(PnStrSlice, len_tagged) == 12, "len_tagged at byte 12");

bool pn_str_from_utf8(const char8_t *src, size_t len, PnStr *out);
PnStr pn_str_dup(PnStr s);
void pn_str_drop(PnStr s);
bool pn_str_slice_span(PnStr s, PnSpan span, PnStr *out);
PnStr pn_str_join_borrowed(const PnStr *parts, size_t count, PnStr sep);
PnStr pn_str_concat_many_borrowed(const PnStr *parts, size_t count);
PnUnconsScalarRes pn_str_uncons_scalar(PnStr s);
int pn_str_cmp(PnStr a, PnStr b);
```

## pn_index.h

```c
enum PnIndexAnchor : uint8_t { PN_IDX_INVALID = 0, PN_IDX_FROM_START = 1, PN_IDX_FROM_END = 2 };
typedef struct { int64_t offset; uint8_t anchor; uint8_t _pad[7]; } PnIndex;

enum PnRangeOpen : uint8_t { PN_RANGE_LO_OPEN = 1, PN_RANGE_HI_OPEN = 2 };
typedef struct { PnIndex lo; PnIndex hi; uint8_t open; uint8_t _pad[7]; } PnIndexRange;
typedef struct { int64_t lo; int64_t hi; uint8_t open; uint8_t _pad[7]; } PnRangeI64;

_Static_assert(sizeof(PnIndex) == 16, "PnIndex must be 16 bytes");
_Static_assert(sizeof(PnRangeI64) == 24, "PnRangeI64 must be 24 bytes");
_Static_assert(sizeof(PnIndexRange) == 40, "PnIndexRange must be 40 bytes");

PnIndex pn_idx_start(void);
PnIndex pn_idx_end(void);
PnIndex pn_idx_ordinal(int64_t n);
PnIndex pn_idx_add(PnIndex idx, int64_t delta);
PnIndex pn_idx_sub(PnIndex idx, int64_t delta);
bool pn_idx_resolve_at(PnIndex idx, size_t len, size_t *out);
bool pn_idx_range_resolve(PnIndexRange r, size_t len, size_t *out_start, size_t *out_end);
bool pn_range_i64_contains(PnRangeI64 r, int64_t x);
```

If the addition or subtraction of an index overflows, it becomes `PN_IDX_INVALID`.

## The WASI 0.3 boundary

The core is OS-independent synchronous C23, and only `std.io` and `std.lang.*` are connected through the WIT boundary.

- `Str` is `string`. `A*` is `list<A>`. `Stream A` is `stream<A>`. A labeled bundle is a `record`. `A +| B` is a `variant`.

```wit
package pn:corpus@0.3.0;

interface pipeline {
  /* Receives a stream of source text and streams out analysis results or Typst code */
  run: async func(input: stream<string>) -> stream<string>;
}
```

## Order of implementation

- **Phase 1**: integrate `pn_str.h` and `pn_index.h`. Live = 0 tests for the precedence parser, `f x`, `fn`, `rec`, running `[...]`, `_`, `⊤`, box gates, `in` / `∈`, and `.IDENT`.
- **Phase 2**: `nfc`, `nfd`, `graphemes`, `uncons?`.
- **Phase 3**: `std.lang`, the WIT boundary, and external morphological analysis (`std.lang.ja` / Sudachi).
