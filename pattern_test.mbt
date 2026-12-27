///|
test "versions in prefixes, non-BMP text and negative padding are literal" {
  let p = @reelspan.pattern("特效/🌙.v020.left.####.exr")
  let printf = @reelspan.pattern("特效/🌙.v020.left.%04d.exr")
  assert_eq(p, printf)
  assert_eq(p.filename(-7), "特效/🌙.v020.left.-007.exr")
  assert_eq(p.filename(12345), "特效/🌙.v020.left.12345.exr")
  for n in [-2147483648, -10000, -1, 0, 1, 999, 1000, 2147483647] {
    assert_eq(p.classify(p.filename(n)), Canonical(n))
  }
}

///|
test "classify widths and foreign rows without borrowing digits" {
  let p = @reelspan.pattern("shot2.%04d.exr")
  assert_eq(p.classify("shot2.0003.exr"), Canonical(3))
  assert_eq(p.classify("shot2.003.exr"), WrongWidth(3))
  assert_eq(p.classify("shot2.-000.exr"), WrongWidth(0))
  assert_eq(p.classify("shot2.00003.exr"), WrongWidth(3))
  assert_eq(p.classify("shot2..exr"), Malformed)
  assert_eq(p.classify("shot2.12x.exr"), Malformed)
  assert_eq(p.classify("shot2.2147483648.exr"), Malformed)
  assert_eq(p.classify("shot3.0003.exr"), Foreign)
  assert_eq(p.classify("shot2.0003.exr.tmp"), Foreign)
  assert_eq(@reelspan.pattern("ab#bc").classify("abc"), Foreign)
}

///|
test "empty literals, wide decimal tokens and exact suffixes" {
  let plain = @reelspan.pattern("%d")
  assert_eq(plain.classify("-800"), Canonical(-800))
  assert_eq(plain.classify("002"), WrongWidth(2))
  assert_eq(@reelspan.pattern("%032d").filename(3).length(), 32)
  assert_eq(@reelspan.pattern("%03d.deep.exr").filename(8), "008.deep.exr")
}

///|
test "reject ambiguous fields, invalid widths and percent flags" {
  for
    template in [
      "abc",
      "a%04d.#",
      "##.##",
      "%.2d",
      "%i",
      "%4d",
      "%00d",
      "%0001d",
      "%033d",
      "%01d%d",
      "#".repeat(33),
    ] {
    let r = Ok(@reelspan.pattern(template)) catch { e => Err(e) }
    assert_true(r is Err(_), msg=template)
  }
}
