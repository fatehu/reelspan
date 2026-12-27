///|
test "compact range syntax is unambiguous for pre-roll frames" {
  assert_eq(@reelspan.parse_span("-15..-3x4").format(), "-15..-3x4")
  assert_eq(
    @reelspan.parse_span("-2147483648..2147483647").count(),
    4294967296L,
  )
  assert_eq(@reelspan.parse_span("0006").first, 6)
  assert_eq(@reelspan.parse_span("1001..1008x2").format(), "1001..1007x2")
}

///|
test "reject malformed, descending and unrepresentable ranges" {
  for
    s in [
      "",
      "-",
      "..",
      "1..",
      "1..2x",
      "1..2x0",
      "1..2x-1",
      "1.2",
      "1-4",
      "1..2..3",
      "1..2x2x3",
      "-2147483649",
      "2147483648",
      "1..2147483648",
      "4..3",
      " 1",
      "９",
      "9".repeat(5000),
    ] {
    let result = Ok(@reelspan.parse_span(s)) catch { e => Err(e) }
    assert_true(result is Err(_), msg=s)
  }
}

///|
test "formatted spans round trip their members" {
  for i in -25..<26 {
    for stride in 1..<17 {
      let grid = @reelspan.span(i, i + 20, step=stride)
      let restored = @reelspan.parse_span(grid.format())
      assert_eq(grid, restored)
    }
  }
}
