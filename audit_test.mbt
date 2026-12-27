///|
test "classify the whole delivery without overwriting ambiguous frames" {
  let name = @reelspan.pattern("v03.####.exr")
  let grid = @reelspan.span(1, 13, step=2)
  let files : Array[@reelspan.File] = [
    { path: "v03.0001.exr", bytes: Some(10L), },
    { path: "v03.0003.exr", bytes: Some(9L), },
    { path: "v03.0005.exr", bytes: None, },
    { path: "v03.0007.exr", bytes: Some(10L), },
    { path: "v03.0007.exr", bytes: Some(8L), },
    { path: "v03.09.exr", bytes: Some(100L), },
    { path: "v03.0008.exr", bytes: Some(15L), },
    { path: "v03.0015.exr", bytes: Some(15L), },
    { path: "v03.00X5.exr", bytes: None, },
    { path: "other.0009.exr", bytes: None, },
    { path: "v03.0013.exr", bytes: Some(10L), },
  ]
  let a = @reelspan.audit(name, grid, files, min_bytes=10)
  assert_eq(a.good.format(), "1,13")
  assert_eq(a.missing.format(), "9..11x2")
  assert_eq(a.small.format(), "3")
  assert_eq(a.held.format(), "5..7x2")
  assert_eq(a.retry.format(), "3,9..11x2")
  assert_eq(a.ignored, 1)
  assert_false(a.ready())
  assert_eq(a.issues.map(i => i.row), [1, 2, 4, 5, 6, 7, 8])
  assert_eq(a.issues.map(i => i.problem), [
    TooSmall,
    UnknownSize,
    DuplicateOf(3),
    Padding(9),
    OffStep(8),
    Outside(15),
    InvalidField,
  ])
}

///|
test "presence-only allows an unknown size but known negative sizes are invalid" {
  let p = @reelspan.pattern("x#")
  let g = @reelspan.span(-1, -1)
  let good = @reelspan.audit(p, g, [{ path: "x-1", bytes: None, }], min_bytes=0)
  assert_true(good.ready())
  assert_eq(good.retry.count, 0L)
  let bad = Ok(
    @reelspan.audit(p, g, [{ path: "x-1", bytes: Some(-1L), }], min_bytes=0),
  ) catch {
    e => Err(e)
  }
  let bad_min = Ok(@reelspan.audit(p, g, [], min_bytes=-1)) catch {
    e => Err(e)
  }
  assert_true(bad is Err(@reelspan.NegativeBytes(0)))
  assert_true(bad_min is Err(@reelspan.NegativeMinimum))
}

///|
test "two inputs and over four billion missing frames stay compressed" {
  let p = @reelspan.pattern("x%d")
  let grid = @reelspan.span(-2147483648, 2147483647)
  let a = @reelspan.audit(
    p,
    grid,
    [{ path: "x0", bytes: None, }, { path: "x-1", bytes: None, }],
    min_bytes=0,
  )
  assert_eq(a.good.format(), "-1..0")
  assert_eq(a.retry.count, 4294967294L)
  assert_eq(a.retry.format(), "-2147483648..-2,1..2147483647")
}

///|
test "duplicates dominate byte status regardless of row order" {
  let name = @reelspan.pattern("f.##")
  let expected = @reelspan.span(1, 1)
  let files : Array[@reelspan.File] = [
    { path: "f.01", bytes: Some(0L), },
    { path: "f.01", bytes: Some(25L), },
  ]
  for order in [files, files.rev()] {
    let r = @reelspan.audit(name, expected, order, min_bytes=1)
    assert_eq(r.held.count, 1L)
    assert_eq(r.retry.count, 0L)
    assert_eq(r.issues[0].problem, DuplicateOf(0))
    assert_false(r.ready())
  }
}
