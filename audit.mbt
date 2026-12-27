///|
/// A filename and optional known byte length. Paths are compared literally.
#derive(Debug, Eq, FromJson, ToJson)
pub(all) struct File {
  path : String
  bytes : Int64?
}

///|
/// A diagnostic is attached to a zero-based input row. DuplicateOf points
/// to the first canonical occurrence, independent of the reported sizes.
#derive(Debug, Eq, ToJson)
pub(all) enum Problem {
  InvalidField
  Padding(Int32)
  Outside(Int32)
  OffStep(Int32)
  DuplicateOf(Int32)
  UnknownSize
  TooSmall
}

///|
#derive(Debug, Eq, ToJson)
pub struct Finding {
  row : Int32
  path : String
  problem : Problem
}

///|
/// Exactly one of good, missing, small and held owns each expected frame.
/// retry = missing union small. Held frames require manual reconciliation.
#derive(Debug, Eq, ToJson)
pub struct Audit {
  expected : Span
  name : Pattern
  good : Selection
  missing : Selection
  small : Selection
  held : Selection
  retry : Selection
  ignored : Int32
  issues : ReadOnlyArray[Finding]
}

///|
#derive(Debug, Eq)
pub suberror AuditError {
  NegativeMinimum
  NegativeBytes(Int32)
}

///|
/// Delivery is ready only when every expected frame is known good.
/// Extraneous and noncanonical names are separate diagnostics.
pub fn Audit::ready(self : Audit) -> Bool {
  self.good.count == self.expected.count()
}

///|
priv struct Occurrence {
  first : Int32
  mut duplicate : Bool
}

///|
fn Span::singleton(self : Span, n : Int32) -> Span {
  { first: n, last: n, step: self.step, }
}

///|
/// Validate an unordered manifest. min_bytes=0 means presence-only.
/// The work depends on observed names and distinct canonical frame IDs,
/// never on the size of an unrendered tail.
pub fn audit(
  name : Pattern,
  expected : Span,
  files : ArrayView[File],
  min_bytes~ : Int64,
) -> Audit raise {
  if min_bytes < 0L {
    raise NegativeMinimum
  }
  let found : Map[Int32, Occurrence] = Map([])
  let issues : Array[Finding] = []
  let mut ignored = 0
  for row, file in files {
    if file.bytes is Some(n) && n < 0L {
      raise NegativeBytes(row)
    }
    let path = file.path
    let issue = fn(problem : Problem) { issues.push({ row, path, problem, }) }
    match name.classify(path) {
      Foreign => ignored += 1
      Malformed => issue(InvalidField)
      WrongWidth(f) => issue(Padding(f))
      Canonical(f) => {
        if f < expected.first || f > expected.last {
          issue(Outside(f))
          continue
        }
        if expected.index_of(f) is None {
          issue(OffStep(f))
          continue
        }
        match found.get(f) {
          Some(group) => {
            group.duplicate = true
            issue(DuplicateOf(group.first))
          }
          None => found[f] = { first: row, duplicate: false, }
        }
      }
    }
  }
  let frames = found.keys().to_array()
  frames.sort()
  let ok = []
  let held = []
  let small = []
  let present = []
  for f in frames {
    let state = found[f]
    let row = state.first
    let file = files[row]
    let run = expected.singleton(f)
    present.push(run)
    if state.duplicate {
      held.push(run)
    } else if file.bytes is Some(bytes) && bytes < min_bytes {
      small.push(run)
      issues.push({ row, path: file.path, problem: TooSmall, })
    } else if file.bytes is None && min_bytes > 0L {
      held.push(run)
      issues.push({ row, path: file.path, problem: UnknownSize, })
    } else {
      ok.push(run)
    }
  }
  issues.sort_by(fn(a, b) { a.row.compare(b.row) })
  let missing = compact(expected, present).complement()
  let undersized = compact(expected, small)
  {
    name,
    expected,
    missing,
    good: compact(expected, ok),
    small: undersized,
    held: compact(expected, held),
    retry: missing.union(undersized),
    ignored,
    issues: ReadOnlyArray::from_array(issues),
  }
}
