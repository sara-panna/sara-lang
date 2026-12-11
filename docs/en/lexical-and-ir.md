# Lexing and Intermediate Representation

## Types for lexing (Lexer)

```
type Trivia := Comment Str +| BlankLine;

type Token := (
    kind: TokenKind
  | span: Span
  | raw: Str             (* keeps the original notation: for the Formatter *)
  | gapBefore: Gap
  | gapAfter: Gap
  | leading: Trivia*     (* the comments and blank lines right before *)
);

(* The tree as written (CST). Used by the Formatter and the Transformer *)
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

## Design of the intermediate representation (annotated Surface AST and Core IR)

So that the normalizing step and type checking can share the same tree of meaning, the annotation type is parameterized, as in `Expr Ann`. In the expansion step it is lowered to the Core of 7 atoms, and `KLet` makes bindings evaluated in order explicit so that Perceus's use-count analysis is simple.

```
(* The annotations swapped from normalizing to type checking *)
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

(* The tree of meaning. The normalizing step makes it from the CST. TypeExpr is the tree for how a type is written *)
type Decl Ann :=
    DSig ( name: Str | ty: TypeExpr )
  +| DDef ( name: Str | isRec: Bool | params: (Pat Ann)* | body: Expr Ann )
  +| DRecGroup Str*        (* the names of the members of a group that call each other, declared with rec a : type and b : type. The signatures are DSig, and the definitions are DDef below *)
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
  +| EAscribe TypeExpr       (* the type memo -> : type. Disappears in expansion *)
  +| EHigher ( op: HigherOp | init: Opt (Expr Ann) | body: Expr Ann )
  +| ETranspose (Expr Ann)
  +| ESensorCond (Expr Ann)
  +| ESensorIn (Expr Ann)   (* the set only. The value to test is received from the flow *)
  +| EFn ( pat: Pat Ann | body: Expr Ann )
  +| ERec ( self: Str | body: Expr Ann )
  +| EBranchTwo ( tArm: Expr Ann | fArm: Expr Ann )
  +| EBranchSum ( pat: Pat Ann | body: Expr Ann )*
  +| EBranchGuard ( guards: ( cond: Expr Ann | body: Expr Ann )* | fallback: Expr Ann );

(* Core IR of the minimal core's 7 atoms. Recursion is not put in expressions but expressed as a property of the program (a sequence of groups of definitions, CoreGroup*) *)
type Core := ( ty: Type | node: CoreNode );

type CoreNode :=
    KVar Str
  +| KLet ( name: Str | val: Core | body: Core )
  +| KApp ( func: Core | arg: Core )
  +| KUnit
  +| KTuple Core*
  +| KList Core*                                         (* <a, b>. A horizontal product. Not a sum *)
  +| KInject ( sum: Int | tag: Int | payload: Core )   (* the number of the sum (in place of the type's name) and the position inside it *)
  +| KSwitch ( scrut: Core | arms: CoreArm* )
  +| KGuard ( arms: GuardArm* | fallback: Core )     (* choose one arm by tests. The arms are parallel and unordered *)
  +| KProj ( idx: Int | target: Core )
  +| KOpen ( names: Str* | target: Core | body: Core )   (* open a bundle: t -> (x | y) |-> body. If the number of components differs from the number of names, it stops *)
  +| KLam ( param: Str | body: Core )
  +| KConst CoreConst
  +| KPrim ( op: CorePrim | args: Core* );            (* only operations that make values (arithmetic, Cons) *)

(* Core has no booleans. Comparing, and asking whether a list is non-empty, are "tests" that do not make values, and are placed only inside KGuard.
   After evaluating the arguments of all the arms, all the tests are examined. If exactly one arm holds, that arm (binding what it receives to name);
   if none, fallback; if two or more, it stops at runtime *)
type GuardArm := ( test: CoreTest | args: Core* | name: Str | body: Core );
type CoreTest := Eq +| Lt +| Uncons;    (* the arms of Eq and Lt receive (), and the arm of Uncons receives (head | rest) *)

(* A group of definitions. The definitions of a recursive group can call each other (and themselves) by name (simultaneous equations). Their values are KLam *)
type CoreGroup := ( recursive: Bool | defs: ( name: Str | value: Core )* );
```
