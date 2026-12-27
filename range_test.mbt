///|
test "off-grid end limits are snapped down without losing the lattice" {
  let s = @reelspan.span(-5, 6, step=3)
  assert_eq(s.format(), "-5..4x3")
  assert_eq(s.count(), 4L)
  assert_eq(s.index_of(0), None)
  assert_eq(s.index_of(-2), Some(1L))
  assert_eq(s.frame_at(-1L), None)
  assert_eq(s.frame_at(4L), None)
  assert_eq(s.frame_at(3L), Some(4))
}

///|
test "frame boundaries do not overflow when the span exceeds Int32" {
  let all = @reelspan.span(-2147483648, 2147483647)
  assert_eq(all.count(), 4294967296L)
  assert_eq(all.index_of(0), Some(2147483648L))
  assert_eq(all.frame_at(4294967295L), Some(2147483647))
  let wide = @reelspan.span(-2147483648, 2147483647, step=2147483647)
  assert_eq(wide.count(), 3L)
  assert_eq(wide.frame_at(1L), Some(-1))
  assert_eq(wide.last, 2147483646)
}

///|
test "steps and endpoints are checked" {
  assert_true(
    (Ok(@reelspan.span(4, 1)) catch { e => Err(e) })
    is Err(@reelspan.Descending(4, 1)),
  )
  assert_true(
    (Ok(@reelspan.span(2, 3, step=0)) catch { e => Err(e) })
    is Err(@reelspan.BadStep(0)),
  )
  assert_eq(@reelspan.span(9, 9, step=100).format(), "9")
}

///|
test "ordinal and frame address are inverse" {
  for first in -12..<13 {
    for step in 1..<9 {
      let range = @reelspan.span(first, 25, step~)
      for f in -14..<31 {
        match range.index_of(f) {
          None => assert_true(f < first || f > 25 || (f - first) % step != 0)
          Some(i) => assert_eq(range.frame_at(i), Some(f))
        }
      }
    }
  }
}
