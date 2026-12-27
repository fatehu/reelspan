///|
test "sparse jobs have exact forward and inverse lookup" {
  let g = @reelspan.span(-9, 23, step=2)
  let selection = g.select([
    @reelspan.span(-9, -5, step=2),
    @reelspan.span(1, 17, step=2),
    @reelspan.span(21, 21),
  ])
  let jobs = selection.jobs(4)
  assert_eq(jobs.count, 5L)
  let truth = ["-9..-5x2", "1..7x2", "9..15x2", "17", "21"]
  for i, text in truth {
    guard jobs.at(i.to_int64()) is Some(run) else { fail("missing job") }
    assert_eq(run.format(), text)
    for f in -10..<=25 {
      if run.index_of(f) is Some(_) {
        assert_eq(jobs.owner(f), Some(i.to_int64()))
      }
      if !selection.contains(f) {
        assert_eq(jobs.owner(f), None)
      }
    }
  }
  assert_eq(jobs.at(-1), None)
  assert_eq(jobs.at(5), None)
}

///|
test "query the last job of a 32-bit frame domain in bounded space" {
  let g = @reelspan.span(-2147483648, 2147483647)
  let single = g.select([g]).jobs(1)
  assert_eq(single.count, 4294967296L)
  assert_eq(single.owner(2147483647), Some(4294967295L))
  assert_eq(
    single.at(4294967295L),
    Some(@reelspan.span(2147483647, 2147483647)),
  )
  let huge = g.select([g]).jobs(2147483647)
  assert_eq(huge.count, 3L)
  assert_eq(huge.at(2L), Some(@reelspan.span(2147483646, 2147483647)))
}

///|
test "no jobs for an empty selection and no implicit replacement for a bad cap" {
  let empty = @reelspan.span(0, 10).select([])
  let jobs = empty.jobs(5)
  assert_eq(jobs.count, 0L)
  assert_eq(jobs.at(0), None)
  assert_eq(jobs.owner(4), None)
  let r = Ok(empty.jobs(0)) catch { e => Err(e) }
  assert_true(r is Err(@reelspan.InvalidLimit))
}
