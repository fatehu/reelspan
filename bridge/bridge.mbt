///|
/// Serialize errors explicitly at the JS boundary.
fn failure(e : Error) -> String {
  let obj : Json = { "error": e.to_string() }
  obj.stringify()
}

///|
/// Audit a JSON manifest and return a compact report with one page of jobs.
#export_name("scan")
pub fn scan(text : String) -> String {
  let request = @seq.parse_request(text) catch { e => return failure(e) }
  let report = request.run() catch { e => return failure(e) }
  ToJson::to_json(report).stringify()
}

///|
/// Portable sample data for callers and browser demos.
#export_name("example")
pub fn example() -> String {
  ToJson::to_json(@seq.example()).stringify(indent=2)
}
