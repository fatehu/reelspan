///|
test "set operations match a six-frame truth table for every pair of subsets" {
  let g = @reelspan.span(-5, 5, step=2)
  let subsets = Array::makei(64, mask => {
    let parts = []
    for i in 0..<6 {
      let f = 2 * i - 5
      if (mask & (1 << i)) != 0 {
        parts.push(@reelspan.span(f, f))
      }
    }
    g.select(parts)
  })
  for i, a in subsets {
    for j, b in subsets {
      assert_eq(a.union(b), subsets[i | j])
      assert_eq(a.intersection(b), subsets[i & j])
      assert_eq(a.difference(b), subsets[i & (63 - j)])
    }
  }
}

///|
test "grid mismatch is reported even for empty spans" {
  let a = @reelspan.span(-1, 9, step=2).select([])
  let b = @reelspan.span(-1, 9).select([])
  let u = Ok(a.union(b)) catch { e => Err(e) }
  let v = Ok(a.intersection(b)) catch { e => Err(e) }
  assert_true(u is Err(@reelspan.DifferentGrid))
  assert_true(v is Err(@reelspan.DifferentGrid))
}
