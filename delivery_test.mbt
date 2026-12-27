///|
test "a duplicate on one eye prevents coupled rerender and missing pairs stay compact" {
  let g = @reelspan.span(1, 6)
  let left = @reelspan.audit(
    @reelspan.pattern("L.#"),
    g,
    [
      { path: "L.1", bytes: Some(7L), },
      { path: "L.2", bytes: Some(4L), },
      { path: "L.3", bytes: Some(5L), },
      { path: "L.5", bytes: Some(0L), },
    ],
    min_bytes=1,
  )
  let right = @reelspan.audit(
    @reelspan.pattern("R.#"),
    g,
    [
      { path: "R.1", bytes: Some(5L), },
      { path: "R.3", bytes: Some(2L), },
      { path: "R.3", bytes: Some(8L), },
      { path: "R.4", bytes: Some(7L), },
    ],
    min_bytes=1,
  )
  let pair = @reelspan.combine([left, right])
  assert_eq(pair.ready.format(), "1")
  assert_eq(pair.held.format(), "3")
  assert_eq(pair.retry.format(), "2,4..6")
  assert_eq(pair.partial.format(), "2..4")
  assert_eq(pair.absent_everywhere.format(), "6")
  assert_eq(@reelspan.combine([right, left]), pair)
}

///|
test "compare a subsequent scan with both recovery and regression" {
  let g = @reelspan.span(1, 4)
  let p = @reelspan.pattern("p#")
  let before = @reelspan.audit(
    p,
    g,
    [{ path: "p1", bytes: None, }, { path: "p2", bytes: None, }],
    min_bytes=0,
  )
  let after = @reelspan.audit(
    p,
    g,
    [{ path: "p2", bytes: None, }, { path: "p3", bytes: None, }],
    min_bytes=0,
  )
  let delta = after.since(before)
  assert_eq(delta.recovered.format(), "3")
  assert_eq(delta.regressed.format(), "1")
  assert_eq(delta.still_blocked.format(), "4")
}

///|
test "empty, aliased and unrelated deliveries are not silently mixed" {
  let g = @reelspan.span(1, 4)
  let a = @reelspan.audit(@reelspan.pattern("x.####"), g, [], min_bytes=0)
  let b = @reelspan.audit(@reelspan.pattern("x.%04d"), g, [], min_bytes=0)
  let c = @reelspan.audit(@reelspan.pattern("y.%04d"), g, [], min_bytes=0)
  let empty = Ok(@reelspan.combine([])) catch { e => Err(e) }
  let duplicate = Ok(@reelspan.combine([a, b])) catch { e => Err(e) }
  let unrelated = Ok(a.since(c)) catch { e => Err(e) }
  assert_true(empty is Err(@reelspan.NoPasses))
  assert_true(duplicate is Err(@reelspan.RepeatedPass(1)))
  assert_true(unrelated is Err(@reelspan.DifferentPattern))
}
