module tests/containers-tests

import containers/list
import containers/map
import containers/set

// Fails with a descriptive message instead of a bare divide-by-zero.
fun assert-eq( name : string, actual : a, expected : a,
               ?(==) : (a, a) -> bool, ?show : a -> string ) : exn ()
  if actual == expected then ()
  else throw("FAIL [" ++ name ++ "]: expected " ++ expected.show ++ ", got " ++ actual.show)

// Keys that differ by a multiple of 10 are the same key.
fun mod10(a : int, b : int) : order { cmp(a % 10, b % 10) }

fun main()
  // Basic insert/delete/member/find tests against known values.
  val s = (empty : set<int>).insert(1).insert(2).insert(3).insert(2)

  assert-eq("set: member 2",   s.member(2),  True)
  assert-eq("set: size",       s.size,       3)
  assert-eq("set: find-lt 2",  s.find-lt(2), Just(1))
  assert-eq("set: find-le 2",  s.find-le(2), Just(2))
  assert-eq("set: find-gt 2",  s.find-gt(2), Just(3))
  assert-eq("set: find-ge 2",  s.find-ge(2), Just(2))
  assert-eq("set: is-valid",   s.is-valid,   True)
  assert-eq("set: list",       s.list,       [1, 2, 3])

  // delete
  val s2 = s.delete(2)
  assert-eq("delete: member 2", s2.member(2), False)
  assert-eq("delete: size",     s2.size,      2)
  assert-eq("delete: is-valid", s2.is-valid,  True)

  // map: values mapped, keys and shape preserved
  val m : map<int, string> = [(3, "c"), (1, "a"), (2, "b")].of-list/map
  val m2 = m.map fn(v) v ++ "!"
  assert-eq("map: values",   m2.list, [(1, "a!"), (2, "b!"), (3, "c!")])
  assert-eq("map: is-valid", m2.is-valid, True)
  val m3 = m.map-with-key fn(k, v) k.show ++ v
  assert-eq("map-with-key",  m3.list, [(1, "1a"), (2, "2b"), (3, "3c")])
  val m4 = m.bimap fn(k, v) (k * 10, v)
  assert-eq("bimap",         m4.list, [(10, "a"), (20, "b"), (30, "c")])

  // lookup: hits, misses, index syntax, and that `update` sees the value
  assert-eq("lookup: hit",    m.lookup(1), Just("a"))
  assert-eq("lookup: miss",   m.lookup(9), Nothing)
  assert-eq("lookup: index",  m[2],        Just("b"))
  assert-eq("update: remove", m.update(1, fn(_) Nothing).lookup(1), Nothing)

  // lookup compares with `cmp`, not `(==)`: 11 is the same key as 1 here.
  // `?cmp` is per call, so the lookups must pass the same comparison.
  val m10 : map<int, string> = [(1, "one"), (2, "two")].of-list/map(?cmp = mod10)
  assert-eq("cmp: lookup 11", m10.lookup(11, ?cmp = mod10), Just("one"))
  assert-eq("cmp: has 11",    m10.has(11, ?cmp = mod10),    True)
  assert-eq("cmp: lookup 9",  m10.lookup(9, ?cmp = mod10),  Nothing)

  // frequency: counts per key, empty list, and a custom comparison
  assert-eq("frequency: empty", ([] : list<int>).frequency, (empty : map<int, int>))
  assert-eq("frequency: list",  [1, 2, 1, 3, 1].frequency.list,
    [(1, 3), (2, 1), (3, 1)])
  assert-eq("frequency: cmp",
    [1, 11, 2].frequency(?cmp = mod10).list,
    [(11, 2), (2, 1)])

  // tally: insert at 1, then increment; `?cmp` decides the match
  assert-eq("tally: new", (empty : map<int, int>).tally(6).list, [(6, 1)])
  assert-eq("tally: inc", (empty : map<int, int>).tally(6).tally(6).list, [(6, 2)])
  assert-eq("tally: cmp",
    (empty : map<int, int>).tally(1).tally(11, ?cmp = mod10).list,
    [(11, 2)])

  // sort-by-value: ordered by value; ties keep the key order of `list`
  val mv : map<int, string> = [(1, "b"), (2, "a"), (3, "c")].of-list/map
  assert-eq("sort-by-value", mv.sort-by-value, [(2, "a"), (1, "b"), (3, "c")])
  assert-eq("sort-by-value: empty",
    (empty : map<int, int>).sort-by-value, ([] : list<(int, int)>))
  assert-eq("sort-by-value: ties",
    [(1, 0), (2, 0), (3, 1)].of-list/map.sort-by-value,
    [(1, 0), (2, 0), (3, 1)])

  // list sort: ascending, stable, and by a key function
  assert-eq("sort: empty", ([] : list<int>).sort, ([] : list<int>))
  assert-eq("sort: sorted", [3, 1, 2].sort, [1, 2, 3])
  assert-eq("sort: dups", [2, 1, 2, 1].sort, [1, 1, 2, 2])
  assert-eq("sort: cmp", [10, 2, 1].sort(?cmp = mod10), [10, 1, 2])
  assert-eq("sort-by: length",
    [[3], [1, 1], [2]].sort-by(fn(xs : list<int>) xs.length),
    [[3], [2], [1, 1]])
  assert-eq("sort-by: stable",
    [(1, "b"), (2, "a"), (3, "a")].sort-by(fn(p : (int, string)) p.snd),
    [(2, "a"), (3, "a"), (1, "b")])

  // take-largest / take-smallest: default n = 1, explicit n, and n <= 0
  val mt : map<int, string> = [(1, "b"), (2, "a"), (3, "c")].of-list/map
  assert-eq("take-largest: default", mt.take-largest, [(3, "c")])
  assert-eq("take-largest: 2",      mt.take-largest(2), [(3, "c"), (1, "b")])
  assert-eq("take-smallest: default", mt.take-smallest, [(2, "a")])
  assert-eq("take-smallest: 2",       mt.take-smallest(2), [(2, "a"), (1, "b")])
  assert-eq("take-largest: 0", mt.take-largest(0), ([] : list<(int, string)>))
  assert-eq("take-largest: > size", mt.take-largest(9).length, 3)

  // invert: value -> list of keys, each list in reversed key order
  val mi : map<int, string> = [(1, "a"), (2, "b"), (3, "a")].of-list/map
  assert-eq("invert", mi.invert.list, [("a", [3, 1]), ("b", [2])])
  assert-eq("invert: empty",
    (empty : map<int, string>).invert.list, ([] : list<(string, list<int>)>))

  println("all property tests passed")
