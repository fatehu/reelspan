///|
/// A complete request. The wire format uses decimal strings for Int64
/// quantities to preserve byte sizes in JavaScript and JSON tooling.
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Request {
  pattern : String
  frames : String
  min_bytes : Int64
  files : Array[File]
  job_size : Int32
  offset : Int64
  limit : Int32
}

///|
#derive(Debug, Eq)
pub suberror PageError {
  BadOffset
  BadPageSize
}

///|
/// A deterministic page, including the next cursor when more jobs remain.
#derive(Debug, Eq, ToJson)
pub struct Page {
  total : Int64
  offset : Int64
  jobs : ReadOnlyArray[Span]
  next : Int64?
}

///|
/// Select at most 1024 jobs. End-of-list is a valid empty page.
pub fn Jobs::page(
  self : Jobs,
  offset : Int64,
  limit : Int32,
) -> Page raise PageError {
  guard offset >= 0L && offset <= self.count else { raise BadOffset }
  guard limit > 0 && limit <= 1024 else { raise BadPageSize }
  let end = (offset + limit.to_int64()).min(self.count)
  let out = []
  let mut index = offset
  while index < end {
    guard self.at(index) is Some(item) else { raise BadOffset }
    out.push(item)
    index += 1L
  }
  {
    total: self.count,
    offset,
    jobs: ReadOnlyArray::from_array(out),
    next: if end < self.count {
      Some(end)
    } else {
      None
    },
  }
}

///|
#derive(Debug, Eq, ToJson)
pub struct Report {
  ready : Bool
  audit : Audit
  work : Page
}

///|
/// Run the audit before selecting a page. Only retryable frames are scheduled.
pub fn Request::run(self : Request) -> Report raise {
  let grid = parse_span(self.frames)
  let output = audit(
    pattern(self.pattern),
    grid,
    self.files,
    min_bytes=self.min_bytes,
  )
  let work = output.retry.jobs(self.job_size).page(self.offset, self.limit)
  { ready: output.ready(), audit: output, work, }
}

///|
/// Decode a strict JSON request. Duplicate keys are errors.
pub fn parse_request(text : StringView) -> Request raise {
  let raw = @json.parse(text, reject_duplicate_keys=true)
  let parsed : Request = @json.from_json(raw)
  guard ToJson::to_json(parsed) == raw else {
    fail("unexpected Request field or encoding")
  }
  parsed
}

///|
/// A small render with a missing pair, a partial file, and an ambiguous row.
pub fn example() -> Request {
  {
    pattern: "pass.####.exr",
    frames: "1001..1008",
    min_bytes: 1024L,
    files: [
      { path: "pass.1001.exr", bytes: Some(4500L), },
      { path: "pass.1004.exr", bytes: Some(220L), },
      { path: "pass.1005.exr", bytes: Some(4500L), },
      { path: "pass.1006.exr", bytes: None, },
      { path: "pass.1007.exr", bytes: Some(4300L), },
      { path: "pass.1008.exr", bytes: Some(4500L), },
    ],
    job_size: 2,
    offset: 0L,
    limit: 16,
  }
}
