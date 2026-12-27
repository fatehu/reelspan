///|
test "normalize unordered and overlapping stepped runs without expansion" {
  let g = @reelspan.span(-9, 15, step=3)
  let s = g.select([
    @reelspan.span(6, 12, step=3),
    @reelspan.span(-6, 0, step=3),
    @reelspan.span(-3, -3),
    @reelspan.span(15, 15),
  ])
  assert_eq(s.format(), "-6..0x3,6..15x3")
  assert_eq(s.complement().format(), "-9,3")
  assert_eq(s.count, 7L)
  assert_true(s.contains(-3))
  assert_false(s.contains(3))
  assert_false(s.contains(8))
  assert_eq(s.complement().complement(), s)
}

///|
test "full signed domain, empty selection and the end sentinel" {
  let g = @reelspan.span(-2147483648, 2147483647)
  let empty = g.select([])
  assert_eq(empty.complement().count, 4294967296L)
  assert_eq(empty.complement().complement(), empty)
  let edge = g.select([
    @reelspan.span(-2147483648, -2147483648),
    @reelspan.span(2147483647, 2147483647),
  ])
  assert_eq(edge.complement().format(), "-2147483647..2147483646")
  assert_eq(edge.complement().count, 4294967294L)
}

///|
test "misaligned subsets never silently change a job's stride" {
  let g = @reelspan.span(1, 15, step=2)
  for
    invalid in [
      @reelspan.span(0, 1),
      @reelspan.span(4, 4),
      @reelspan.span(1, 9, step=4),
      @reelspan.span(17, 17),
    ] {
    let r = Ok(g.select([invalid])) catch { e => Err(e) }
    assert_true(r is Err(@reelspan.Misaligned(0)))
  }
}
