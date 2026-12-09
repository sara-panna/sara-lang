# ランタイムと WASI

## C23 ABI

標準ターゲットは ISO C23(リトルエンディアン: x86_64 / arm64 / wasm32)。C11 と wasi-sdk の互換マクロはヘッダに集めます。所有権を返す関数には `[[nodiscard]]` を付けます。

`PnStr` 16B(SSO は確保なし、スライスは RC 共有)、`PnSpan` 16B、`PnIndex` 16B、`PnRangeI64` 24B、`PnIndexRange` 40B。

## pn_str.h

```c
typedef char32_t PnChar;
typedef struct { int64_t start; int64_t end; } PnSpan;

typedef struct {
  uint32_t rc;
  uint32_t cap;
  char8_t  data[]; /* NUL 終端済み不変 UTF-8 (cap + 1) */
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
  char8_t bytes[15]; /* 最大 14B + '\0' */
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

インデックスの加減算があふれたら `PN_IDX_INVALID` にします。

## WASI 0.3 の境界

コアは OS 非依存の同期 C23 とし、`std.io` と `std.lang.*` だけを WIT 境界でつなぎます。

- `Str` は `string`。`A*` は `list<A>`。`Stream A` は `stream<A>`。ラベル付き束は `record`。`A +| B` は `variant`。

```wit
package pn:corpus@0.3.0;

interface pipeline {
  /* 原文ストリームを受け、解析結果か Typst コードを流す */
  run: async func(input: stream<string>) -> stream<string>;
}
```

## 実装の順序

- **Phase 1**: `pn_str.h` と `pn_index.h` を統合。優先順位パーサー、`f x`、`fn`、`rec`、`[...]` の実行、`_`、`⊤`、箱ゲート、`in` / `∈`、`.IDENT` の live = 0 テスト。
- **Phase 2**: `nfc`、`nfd`、`graphemes`、`uncons?`。
- **Phase 3**: `std.lang`、WIT 境界、外部形態素解析(`std.lang.ja` / Sudachi)。
