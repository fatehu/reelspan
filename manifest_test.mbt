///|
test "requests preserve very large byte counts and gaps across JSON" {
  let req = @reelspan.example()
  req.files[0] = { path: req.files[0].path, bytes: Some(9007199254740993L), }
  let parsed = @reelspan.parse_request(ToJson::to_json(req).stringify())
  assert_eq(req, parsed)
  let report = parsed.run()
  assert_eq(report.audit.retry.format(), "1002..1004")
  assert_eq(report.audit.held.format(), "1006")
  assert_false(report.ready)
  assert_eq(report.work.total, 2L)
  assert_eq(report.work.jobs[1].first, 1004)
}

///|
test "job pagination over the entire frame domain is bounded" {
  let grid = @reelspan.span(-2147483648, 2147483647)
  let jobs = grid.select([grid]).jobs(1)
  let a = jobs.page(4294967293L, 2)
  assert_eq(a.next, Some(4294967295L))
  assert_eq(a.jobs.length(), 2)
  let b = jobs.page(4294967295L, 2)
  assert_eq(b.jobs[0].first, 2147483647)
  assert_eq(b.next, None)
  assert_eq(jobs.page(jobs.count, 10).jobs.length(), 0)
  let bad = Ok(jobs.page(jobs.count + 1L, 3)) catch { e => Err(e) }
  let wide = Ok(jobs.page(0, 1025)) catch { e => Err(e) }
  assert_true(bad is Err(@reelspan.BadOffset))
  assert_true(wide is Err(@reelspan.BadPageSize))
}

///|
test "required fields and duplicate keys reject invalid manifests" {
  for s in ["{}", "{\"limit\":1,\"limit\":2}", "[]", "bad"] {
    let r = Ok(@reelspan.parse_request(s)) catch { e => Err(e) }
    assert_true(r is Err(_))
  }
}
