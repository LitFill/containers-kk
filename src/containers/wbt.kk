module wbt

import std/core/unsafe
import std/core/undiv

fun invariant(msg) : a
    with unsafe-total
    throw(msg)

abstract type tree<a>
    Leaf
    Node
        value: a
        left:  tree<a>
        right: tree<a>
        size:  int

fun (%^)(str: string, repls: list<string>): string
    list(1, repls.length)
    .map("%" ++ _.show)
    .zip(repls)
    .foldl(str) fn(z, (ix, x))
        z.replace-all(ix, x)

pub fun show(tree: tree<a>, ?a/show: a -> e string): e string
    match tree
        Leaf -> "Leaf"
        Node(x, l, r, s) ->
            "Node(value=%1, left=%2, right=%3, size=%4)"%^[
                x.show,
                l.show(), r.show(),
                s.show
            ]

pub fun pretty-by(tree: tree<a>, f: (a, int) -> e string): e string
    fun go(t: tree<a>, up: string, here: string, down: string, g: (a, int) -> e string): e list<string>
        match t
            Leaf -> []
            Node(x, l, r, s) ->
                go(r, up ++ "    ", up ++ "┌── ", up ++ "│   ", g)
                ++ [here ++ g(x, s)]
                ++ go(l, down ++ "│   ", down ++ "└── ", down ++ "    ", g)
    match tree
        Leaf -> "(kosong)"
        _    -> go(tree, "", "", "", f).join("\n")

pub fun pretty(tree: tree<a>, ?a/show: a -> e string): e string
    tree.pretty-by fn(x, _) x.show

pub fun pretty-sized(tree: tree<a>, ?a/show: a -> e string): e string
    tree.pretty-by fn(x, s) x.show ++ " [size=" ++ s.show ++ "]"

pub fun eq(t1: tree<a>, t2: tree<a>, ?a/(==): (a, a) -> e bool): e bool
    match t1
        Leaf -> match t2
            Leaf -> True
            Node(_) -> False
        Node(v1, l1, r1, s1) -> match t2
            Leaf -> False
            Node(v2, l2, r2, s2) ->
                s1 == s2
                && v1 == v2
                && eq(l1, l2)
                && eq(r1, r2)

pub fun (==)(t1, t2, ?a/(==))
    eq(t1, t2)

pub fun size(tree: tree<a>): int
    match tree
        Leaf -> 0
        Node(size = s) -> s

pub fun weight(tree) tree.size + 1

pub fun node(value: a, left: tree<a> = Leaf, right: tree<a> = Leaf): tree<a>
    Node( value, left, right
        , size = 1 + left.size + right.size)

pub fun single(value: a): tree<a>
    node(value, Leaf, Leaf)

// :: Tree a -> a -> Tree a -> a -> Tree a -> Tree a
fun rot1-left(a, x, b, y, c)
    y.node(left=x.node(a, b), right=c)

fun rot1-right(a, x, b, y, c)
    x.node(left=a, right=y.node(b, c))

fun rot2(a, x, b, z, c)
    match b
        Node(y, b1, b2, _) -> y.node(left=x.node(a, b1), right=z.node(b2, c))
        Leaf -> invariant("rot2: argument b should not be a Leaf")

pub struct params
    delta1: int
    delta2: int
    gamma1: int
    gamma2: int

pub fun params/show(pa__derived_show : params)
  "Params("
  ++ "delta1=" ++ pa__derived_show.delta1.show ++ ", "
  ++ "delta2=" ++ pa__derived_show.delta2.show ++ ", "
  ++ "gamma1=" ++ pa__derived_show.gamma1.show ++ ", "
  ++ "gamma2=" ++ pa__derived_show.gamma2.show
  ++ ")"

pub fun param/is-valid(Params(d1, d2, g1, g2): params): bool
    d1 * 2 < d2 * 9                                                   // <Delta> < 4.5
    && g1 * d2 + g2 * d2 <= g2 * d1                                   // <Gamma> + 1 <= <Delta>
    && g1 * d1 >= g2 * (d1 + d2)                                      // <Gamma> >= (<Delta>+1)/<Delta>
    && (not(5 * d2 <= 2 * d1 && d1 < 3 * d2)     || g1 * 2 <= g2 * 3) // 2.5 <= <Delta> < 3
    && (not(3 * d2 <= d1     && 2 * d1 < 7 * d2) || g1 * 2 <= g2 * 4) // 3   <= <Delta> < 3.5
    && (not(7 * d2 <= 2 * d1 && d1 < 4 * d2)     || g1 * 3 <= g2 * 4) // 3.5 <= <Delta> < 4
    && (not(4 * d2 <= d1     && 2 * d1 < 9 * d2) || g1 * 3 <= g2 * 5) // 4   <= <Delta> < 4.5

pub val afp/params      = Params(25, 10, 14, 10)
pub val hirayama/params' = Params( 3,  1,  2,  1)

pub fun balanced1(t1, t2, ?params)
    params.delta1 * t1.weight
    >= params.delta2 * t2.weight

pub fun needs-double-rot(t1, t2, ?params)
    params.gamma2 * t1.weight
    >= params.gamma1 * t2.weight

pub fun is-valid(tree: tree<a>, ?params: params): bool
    match tree
        Leaf -> True
        Node(left=l, size=n, right=r) ->
            n == 1 + l.size + r.size
            && balanced1(l, r)
            && balanced1(r, l)
            && l.is-valid()
            && r.is-valid()

pub fun rotate-left(x, a, z, ?params)
    match z
        Node(y, b, c) ->
            if needs-double-rot(b, c)
            then rot2(a, x, b, y, c)
            else rot1-left(a, x, b, y, c)
        Leaf -> invariant("rotate-left: the left subtree (z) should not be a Leaf")

pub fun balance-left(x, l, r, ?params)
    if balanced1(l, r)
    then x.node(l, r)
    else rotate-left(x, l, r)

pub fun rotate-right(y, z, c, ?params)
    match z
        Node(x, a, b) ->
            if needs-double-rot(b, a)
            then rot2(a, x, b, y, c)
            else rot1-right(a, x, b, y, c)
        Leaf -> invariant("rotate-right: the right subtree (z) should not be a Leaf")

pub fun balance-right(x, l, r, ?params)
    if balanced1(r, l)
    then node(x, l, r)
    else rotate-right(x, l, r)

pub val empty = Leaf

pub fun member(x : b, tree : tree<a>, ?cmp : (b, a) -> e order) : e bool
    match tree
        Leaf -> False
        Node(y, l, r) -> match cmp(x, y)
            Lt -> x.member(l)
            Gt -> x.member(r)
            Eq -> True

// lookup: the element that compares `Eq` to `x`, or `Nothing`. O(log n).
pub fun lookup(x : b, tree : tree<a>, ?cmp : (b, a) -> e order) : e maybe<a>
    match tree
        Leaf -> Nothing
        Node(y, l, r) -> match cmp(x, y)
            Lt -> x.lookup(l)
            Gt -> x.lookup(r)
            Eq -> Just(y)

pub fun insert(x: a, tree: tree<a>, ?cmp: (a, a) -> e order, ?params): e tree<a>
    match tree
        Leaf -> node(x)
        Node(y, l, r) -> match cmp(x, y)
            Lt -> y.balance-right(x.insert(l), r)
            Gt -> y.balance-left(l, x.insert(r))
            Eq -> x.node(l, r)

pub fun insert'(tree: tree<a>, x: a, ?cmp: (a, a) -> e order, ?params): e tree<a>
    insert(x, tree)

pub fun insert-with(x: a, tree: tree<a>, f : (old : a, new : a) -> e a, ?cmp: (a, a) -> e order, ?params): e tree<a>
    match tree
        Leaf -> node(x)
        Node(y, l, r) -> match cmp(x, y)
            Lt -> y.balance-right(insert-with(x, l, f), r)
            Gt -> y.balance-left(l, insert-with(x, r, f))
            Eq -> f(y, x).node(l, r)

pub fun split-min(tree, ?params)
    match tree
        Leaf -> invariant("split-min: found a Leaf")
        Node(x, Leaf, r) -> (x, r)
        Node(x, l, r) ->
            val (x', l') = split-min(l)
            (x', balance-left(x, l', r))

pub fun split-max(tree, ?params)
    match tree
        Leaf -> invariant("split-max: found a Leaf")
        Node(x, l, Leaf) -> (x, l)
        Node(x, l, r) ->
            val (x', r') = split-max(r)
            (x', balance-right(x, l, r'))

// glue: the classic combine. Valid only when t1 and t2 are already within
// the balance ratio (siblings of a valid node). Used by delete.
fun glue(t1: tree<a>, t2: tree<a>, ?params): tree<a>
    if   t1.is-leaf         then t2
    elif t2.is-leaf         then t1
    elif t1.size > t2.size
    then val (x, l) = split-max(t1) in balance-left(x, l, t2)
    else val (x, r) = split-min(t2) in balance-right(x, t1, r)

fun insert-min(x: a, t: tree<a>, ?params): tree<a>
    match t
        Leaf          -> single(x)
        Node(y, l, r) -> balance-right(y, insert-min(x, l), r)

fun insert-max(x: a, t: tree<a>, ?params): tree<a>
    match t
        Leaf          -> single(x)
        Node(y, l, r) -> balance-left(y, l, insert-max(x, r))

// link: all of l < x < all of r, ANY sizes. Walk down the spine of the
// heavier tree until sizes are comparable, then rebuild.
pub fun link(x: a, l: tree<a>, r: tree<a>, ?params): tree<a>
    match (l, r)
        (Leaf, _) -> insert-min(x, r)
        (_, Leaf) -> insert-max(x, l)
        (Node(y, ly, ry, _), Node(z, lz, rz, _)) ->
            if not(balanced1(l, r))
            then balance-right(z, link(x, l, pretend-decreasing(lz)), rz)
            elif not(balanced1(r, l))
            then balance-left(y, ly, link(x, pretend-decreasing(ry), r))
            else node(x, l, r)

// merge: all of l < all of r, ANY sizes.
pub fun merge(l: tree<a>, r: tree<a>, ?params): tree<a>
    match (l, r)
        (Leaf, _) -> r
        (_, Leaf) -> l
        (Node(y, ly, ry, _), Node(z, lz, rz, _)) ->
            if not(balanced1(l, r))
            then balance-right(z, merge(l, pretend-decreasing(lz)), rz)
            elif not(balanced1(r, l))
            then balance-left(y, ly, merge(pretend-decreasing(ry), r))
            else glue(l, r)

// combine: alias of merge, so external callers get the correct behaviour.
pub fun combine(t1: tree<a>, t2: tree<a>, ?params): tree<a>
    merge(t1, t2)

// split: split t at x into (<x, found?, >x).
pub fun split(t: tree<a>, x: a, ?cmp: (a, a) -> e order, ?params): e (tree<a>, bool, tree<a>)
    match t
        Leaf -> (Leaf, False, Leaf)
        Node(y, l, r) -> match cmp(x, y)
            Lt ->
                val (ll, f, lr) = split(l, x)
                (ll, f, link(y, lr, r))
            Gt ->
                val (rl, f, rr) = split(r, x)
                (link(y, l, rl), f, rr)
            Eq -> (l, True, r)

// union: t1 wins on conflicts.
pub fun union(t1 : tree<a>, t2 : tree<a>, ?cmp : (a, a) -> e order, ?params : params) : e tree<a>
    match (t1, t2)
        (Leaf, _) -> t2
        (_, Leaf) -> t1
        (Node(x, l1, r1, _), _) ->
            val (l2, _, r2) = split(t2, x)
            link(x, union(pretend-decreasing(l1), l2), union(pretend-decreasing(r1), r2))

// intersection: on `Eq` the element from `t1` is kept, so the result draws its
// values from the left-hand tree (mirrors `set/intersection`).
pub fun intersection(t1 : tree<a>, t2 : tree<a>, ?cmp : (a, a) -> e order, ?params : params) : e tree<a>
    match (t1, t2)
        (Leaf, _) -> Leaf
        (_, Leaf) -> Leaf
        (Node(x, l1, r1, _), _) ->
            val (l2, found, r2) = split(t2, x)
            val l = intersection(pretend-decreasing(l1), l2)
            val r = intersection(pretend-decreasing(r1), r2)
            if found then link(x, l, r) else merge(l, r)

// difference: the elements of `t1` that are not in `t2`.
pub fun difference(t1 : tree<a>, t2 : tree<a>, ?cmp : (a, a) -> e order, ?params : params) : e tree<a>
    match (t1, t2)
        (Leaf, _) -> Leaf
        (_, Leaf) -> t1
        (_, Node(y, l2, r2, _)) ->
            val (l1, _, r1) = split(t1, y)
            merge(difference(pretend-decreasing(l1), l2), difference(pretend-decreasing(r1), r2))

// filter: the elements satisfying `f`, rebuilt bottom-up with `link`/`merge`
// rather than by re-inserting into an empty tree. O(n) expected.
pub fun filter(tree: tree<a>, f: a -> e bool, ?params): e tree<a>
    match tree
        Leaf -> Leaf
        Node(x, l, r, _) ->
            val l' = filter(l, f)
            val r' = filter(r, f)
            if f(x) then link(x, l', r') else merge(l', r')

pub fun union-with(
    t1 : tree<a>, t2 : tree<a>,
    f  : (left : a, right : a) -> e a,
    ?cmp : (a, a) -> e order, ?params : params
) : e tree<a>
    t2.list.foldl(t1) fn(z, x) insert-with(x, z, f)

pub fun delete(x, tree, ?cmp, ?params)
    match tree
        Leaf -> Leaf
        Node(y, l, r) -> match cmp(x, y)
            Lt -> balance-left(y, delete(x, l), r)
            Gt -> balance-right(y, l, delete(x, r))
            Eq -> glue(l, r)

// at: the element at zero-based index `i` in ascending order, or `Nothing`
// when `i` is out of range. O(log n) -- it walks the spine using the sizes
// stored in each node.
pub fun at(tree: tree<a>, i: int): maybe<a>
    match tree
        Leaf -> Nothing
        Node(x, l, r, s) ->
            val ls = l.size
            if i < 0 || s <= i then Nothing
            elif i < ls then l.at(i)
            elif i == ls then Just(x)
            else r.at(i - ls - 1)

// take: the `n` smallest elements, as a tree. O(log n).
pub fun take(tree: tree<a>, n: int, ?params): tree<a>
    match tree
        Leaf -> Leaf
        Node(x, l, r, s) ->
            val ls = l.size
            if n <= 0 then Leaf
            elif s <= n then tree
            elif n <= ls then take(l, n)
            elif n == ls + 1 then link(x, l, Leaf)
            else link(x, l, take(r, n - ls - 1))

// drop: all but the `n` smallest elements, as a tree. O(log n).
pub fun drop(tree: tree<a>, n: int, ?params): tree<a>
    match tree
        Leaf -> Leaf
        Node(x, l, r, s) ->
            val ls = l.size
            if n <= 0 then tree
            elif s <= n then Leaf
            elif n <= ls then link(x, drop(l, n), r)
            elif n == ls + 1 then r
            else drop(r, n - ls - 1)

pub fun list(tree)
    fun go(t, acc) match t
        Leaf -> acc
        Node(x, l, r) -> go(l, Cons(x, go(r, acc)))
    go(tree, Nil)

pub fun foldl(tree : tree<a>, z : b, f : (b, a) -> e b) : e b
    match tree
        Leaf -> z
        Node(x, l, r) ->
            val z1 = l.foldl(z, f)
            val z2 = f(z1, x)
            r.foldl(z2, f)

pub fun foldr(tree : tree<a>, z : b, f : (a, b) -> e b) : e b
    match tree
        Leaf -> z
        Node(x, l, r) ->
            val z1 = r.foldr(z, f)
            val z2 = f(x, z1)
            l.foldr(z2, f)

pub fun list/tree(xs, ?cmp, ?params)
    list/foldl(xs, Leaf) fn(z, x)
        x.insert(z)

pub fun height(tree)
    match tree
        Leaf -> 0
        Node(left=l, right=r) -> 1 + max(l.height, r.height)

// balanced1R :: Rational -> Tree a -> Tree a -> Bool
// balanced1R d t1 t2 = fromInteger (size1 t1) <= d * fromInteger (size1 t2)
//
// -- | Isabelle: @WBT0.wbt@ (dengan <Delta> real).
// validR :: Rational -> Tree a -> Bool
// validR _ Leaf = True
// validR d (Node l _ _ r) =
//   balanced1R d l r && balanced1R d r l && validR d l && validR d r
//
// -- | <alpha> = 1/(<Delta>+1)
// alpha :: Rational -> Rational
// alpha d = 1 / (d + 1)
//
// -- | Batas atas tinggi: log2(size1 t) / log2(1 + 1/<Delta>).
// heightBound :: Rational -> Tree a -> Double
// heightBound d t =
//   logBase 2 (fromInteger (size1 t)) / logBase 2 (1 + 1 / fromRational d)

pub fun is-complete(tree)
    match tree
        Leaf -> True
        Node(left=l, right=r) -> l.height == r.height && l.is-complete && r.is-complete

pub fun map-monotonic(tree, f)
    match tree
        Leaf -> Leaf
        Node(x, l, r, s) -> Node(f(x), l.map-monotonic(f), r.map-monotonic(f), s)

pub fun maximum(tree : tree<a>) : maybe<a>
    match tree
        Leaf -> Nothing
        Node(x, _, Leaf) -> Just(x)
        Node(_, _, r) -> r.maximum

pub fun minimum(tree : tree<a>) : maybe<a>
    match tree
        Leaf -> Nothing
        Node(x, Leaf, _) -> Just(x)
        Node(_, l, _) -> l.minimum

pub fun find-lt(tree : tree<a>, x : b, ?cmp : (a, b) -> e order) : e maybe<a>
    match tree
        Leaf -> Nothing
        Node(a, l, r) ->
            if a < x
            then find-lt(r, x) || Just(a)
            else find-lt(l, x)

pub fun find-le(tree : tree<a>, x : b, ?cmp : (a, b) -> e order) : e maybe<a>
    match tree
        Leaf -> Nothing
        Node(a, l, r) ->
            if a <= x
            then find-le(r, x) || Just(a)
            else find-le(l, x)

pub fun find-gt(tree : tree<a>, x : b, ?cmp : (a, b) -> e order) : e maybe<a>
    match tree
        Leaf -> Nothing
        Node(a, l, r) ->
            if a > x
            then find-gt(l, x) || Just(a)
            else find-gt(r, x)

pub fun find-ge(tree : tree<a>, x : b, ?cmp : (a, b) -> e order) : e maybe<a>
    match tree
        Leaf -> Nothing
        Node(a, l, r) ->
            if a >= x
            then find-ge(l, x) || Just(a)
            else find-ge(r, x)

pub fun is-empty(t : tree<a>) : bool
    t.is-leaf

// Heterogenous Eq and Ord

// Generic heterogenous inequality
fun default/het/(!=)(x : a, y : b, ?(==) : (a, b) -> e bool ) : e bool
  not(x==y)

// Generic heterogenous equality if `cmp` exists
fun default/het/(==)(x : a, y : b, ?cmp : (a, b) -> e order ) : e bool
  match cmp(x,y)
    Eq -> True
    _  -> False

// Generic heterogenous greater than
fun default/het/(>)(x : a, y : b, ?cmp : (a, b) -> e order ) : e bool
  cmp(x,y) == Gt

// Generic heterogenous lower than
fun default/het/(<)(x : a, y : b, ?cmp : (a, b) -> e order ) : e bool
  cmp(x,y) == Lt

// Generic heterogenous greater than or equal
fun default/het/(>=)(x : a, y : b, ?cmp : (a, b) -> e order ) : e bool
  not(x < y)

// Generic heterogenous lower than or equal
fun default/het/(<=)(x : a, y : b, ?cmp : (a, b) -> e order ) : e bool
  not(x > y)

fun either/cmp(
    e1 : either<a, b>,
    e2 : either<a, b>,
    ?a/cmp : (a, a) -> e order,
    ?b/cmp : (b, b) -> e order
) : e maybe<order>
    match (e1, e2)
        (Left(x),  Left(y))  -> Just(cmp(x, y))
        (Right(x), Right(y)) -> Just(cmp(x, y))
        _ -> Nothing
