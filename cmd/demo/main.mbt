///|
/// Run a presence and minimum-size audit without any filesystem effects.
fn main {
  let report = @seq.example().run() catch { e => abort(e.to_string()) }
  let a = report.audit
  println("Ready: " + a.good.format())
  println("Missing: " + a.missing.format())
  println("Small: " + a.small.format())
  println("Hold: " + a.held.format())
  for job in report.work.jobs {
    println("Retry: " + job.format())
  }
}
