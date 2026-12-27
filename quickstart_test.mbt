///|
test "a missing frame and a short file share one retry" {
  let grid = @reelspan.parse_span("101..105")
  let name = @reelspan.pattern("a.####.exr")
  let files : Array[@reelspan.File] = [
    { path: "a.0101.exr", bytes: Some(7000L), },
    { path: "a.0103.exr", bytes: Some(20L), },
    { path: "a.0104.exr", bytes: None, },
    { path: "a.0105.exr", bytes: Some(5000L), },
  ]
  let audit = @reelspan.audit(name, grid, files, min_bytes=1024L)
  assert_eq(audit.missing.format(), "102")
  assert_eq(audit.small.format(), "103")
  assert_eq(audit.held.format(), "104")
  assert_eq(audit.retry.format(), "102..103")
  let jobs = audit.retry.jobs(8)
  assert_eq(jobs.count, 1L)
  assert_eq(jobs.owner(104), None)
}
