# 字句と中間表現

## 字句の型(Lexer)

```
type Trivia := Comment Str +| BlankLine;

type Token := (
    kind: TokenKind
  | span: Span
  | raw: Str             (* 元の表記を保持: Formatter 用 *)
  | gapBefore: Gap
  | gapAfter: Gap
  | leading: Trivia*     (* 直前のコメントと空行 *)
);

(* 書いたままの木(CST)。Formatter と Transformer が使う *)
type CstElem := Node Cst +| Leaf Token;
type Cst := ( kind: CstKind | span: Span | children: CstElem* );

type LexMode :=
    ModeCode ( braceDepth: Int )
  +| ModeFStr;

type LexState := (
    src: Str
  | rest: Str
  | offset: Int
  | gapBefore: Gap
  | modes: LexMode*
  | acc: Token*
);
```

## 中間表現の型設計(注釈付き Surface AST と Core IR)

「そろえる」段と型検査で同じ意味の木を共有できるよう、`Expr Ann` のように注釈型をパラメータ化します。展開の段で 7 原子の Core へ落とし、Perceus の使用回数解析を単純にするため `KLet` で順評価の束縛を明示します。

```
(* そろえる -> 型検査で差し替える注釈 *)
type ParsedAnn := ( span: Span );

type Resolved :=
    DotConst ( typeName: Str | member: Str )
  +| DotCtor ( typeName: Str | tag: Int )
  +| FieldOffset ( idx: Int )
  +| TransposeTuple ( arity: Int )
  +| TransposeMatrix
  +| IndexLit ( idx: Index )
  +| RailLift
  +| RailFlat;

type TypedAnn := (
    span: Span
  | ty: Type
  | resolved: Opt Resolved
);

(* 意味の木。そろえる段が CST から作る。TypeExpr は型の書き方を表す木 *)
type Decl Ann :=
    DSig ( name: Str | ty: TypeExpr )
  +| DDef ( name: Str | isRec: Bool | params: (Pat Ann)* | body: Expr Ann )
  +| DRecGroup Str*        (* rec a : 型 and b : 型 で宣言した、呼び合う組の仲間の名前。シグネチャは DSig、定義は下の DDef *)
  +| DType ( name: Str | params: Str* | body: TypeExpr );

type Expr Ann := ( ann: Ann | node: ExprNode Ann );

type ExprNode Ann :=
    EHole +| EUnit +| ELit Lit +| EVar Str +| EDotIdent Str
  +| EProj ( idx: Int | target: Expr Ann )
  +| EField ( name: Str | target: Expr Ann )
  +| EApp ( func: Expr Ann | arg: Expr Ann )
  +| EPipeRail ( lhs: Expr Ann | rhs: Expr Ann )
  +| ETuple (Expr Ann)*
  +| ERecord ( name: Str | val: Expr Ann )*
  +| EList (Expr Ann)*
  +| ERange ( lo: Bound (Expr Ann) | hi: Bound (Expr Ann) )
  +| EInterpol (Expr Ann)*
  +| EBox (Expr Ann)
  +| EAscribe TypeExpr       (* 型のメモ -> : 型。展開で消える *)
  +| EHigher ( op: HigherOp | init: Opt (Expr Ann) | body: Expr Ann )
  +| ETranspose (Expr Ann)
  +| ESensorCond (Expr Ann)
  +| ESensorIn (Expr Ann)   (* 集合だけ。調べる値は流れから受ける *)
  +| EFn ( pat: Pat Ann | body: Expr Ann )
  +| ERec ( self: Str | body: Expr Ann )
  +| EBranchTwo ( tArm: Expr Ann | fArm: Expr Ann )
  +| EBranchSum ( pat: Pat Ann | body: Expr Ann )*
  +| EBranchGuard ( guards: ( cond: Expr Ann | body: Expr Ann )* | fallback: Expr Ann );

(* 最小コア 7 原子の Core IR。再帰は式には置かず、プログラム(定義の組の列 CoreGroup*)の性質で表す *)
type Core := ( ty: Type | node: CoreNode );

type CoreNode :=
    KVar Str
  +| KLet ( name: Str | val: Core | body: Core )
  +| KApp ( func: Core | arg: Core )
  +| KUnit
  +| KTuple Core*
  +| KList Core*                                         (* <a, b>。横の積。和ではない *)
  +| KInject ( tag: Int | payload: Core )
  +| KSwitch ( scrut: Core | arms: CoreArm* )
  +| KProj ( idx: Int | target: Core )
  +| KOpen ( names: Str* | target: Core | body: Core )   (* 束を開く t -> (x | y) |-> body。成分の数が名前の数と違えば止まる *)
  +| KLam ( param: Str | body: Core )
  +| KConst CoreConst
  +| KPrim ( op: CorePrim | args: Core* );

(* 定義の組。recursive の組の定義は、たがいに(自分も)名前で呼べる(連立方程式)。その値は KLam *)
type CoreGroup := ( recursive: Bool | defs: ( name: Str | value: Core )* );
```
