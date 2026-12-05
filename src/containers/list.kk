module list

// Sort a list in ascending order using `?cmp`. The sort is stable: elements
// that compare `Eq` keep their relative order. O(n^2) time, O(1) extra space.
//
// ```koka
// fun example()
//   [3, 1, 2].sort.println       // prints: [1,2,3]
//   ["b", "a", "c"].sort.println // prints: ["a","b","c"]
// ```
pub fun sort(xs : list<a>, ?cmp : (a, a) -> e order) : e list<a>
    xs.foldl(Nil, insert)

// Sort a list in ascending order of the key `f(x)` using `?cmp`. The sort is
// stable: elements with equal keys keep their relative order. O(n^2) time.
//
// ```koka
// fun example()
//   ["bbb", "a", "cc"].sort-by(_.length).println // prints: ["a","cc","bbb"]
// ```
pub fun sort-by(
    xs   : list<a>,
    f    : a -> e b,
    ?cmp : (b, b) -> e order
) : e list<a>
    xs.map fn(x)
        (f(x), x)
    .sort fn((k1, _), (k2, _))
        cmp(k1, k2)
    .map(_.snd)

// Insert `x` after any equal elements, so the sort is stable.
fun insert(xs : list<a>, x : a, ?cmp : (a, a) -> e order) : e list<a>
    match xs
        Nil -> [x]
        Cons(y, yy) ->
            if   x >= y
            then Cons(y, insert(yy, x))
            else Cons(x, xs)
