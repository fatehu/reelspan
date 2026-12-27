///|
/// A compact subset of a grid, sorted and coalesced. Every stored run
/// is aligned with the grid, even when only one member is present.
#derive(Debug, Eq, ToJson)
pub struct Selection {
  grid : Span
  runs : ReadOnlyArray[Span]
  count : Int64
}

///|
/// A source run was outside the grid or had a different stride.
#derive(Debug, Eq)
pub suberror GridError {
  Misaligned(Int32)
  DifferentGrid
}

///|
fn Span::slice(self : Span, lo : Int64, hi : Int64) -> Span {
  // Internal half-open ordinal interval. Callers maintain 0 <= lo < hi <= count.
  let base = self.first.to_int64()
  let step = self.step.to_int64()
  {
    first: (base + lo * step).to_int(),
    last: (base + (hi - 1L) * step).to_int(),
    step: self.step,
  }
}

///|
fn Span::ordinal(self : Span, frame : Int32) -> Int64 {
  (frame.to_int64() - self.first.to_int64()) / self.step.to_int64()
}

///|
/// Input is sorted by first frame. Merge adjacency using widened arithmetic.
fn compact(grid : Span, sorted : Array[Span]) -> Selection {
  let out : Array[Span] = []
  for run in sorted {
    let n = out.length()
    if n == 0 ||
      run.first.to_int64() > out[n - 1].last.to_int64() + grid.step.to_int64() {
      out.push(run)
    } else if run.last > out[n - 1].last {
      out[n - 1] = { first: out[n - 1].first, last: run.last, step: grid.step, }
    }
  }
  let mut count = 0L
  for r in out {
    count += r.count()
  }
  { grid, runs: ReadOnlyArray::from_array(out), count, }
}

///|
/// Construct from arbitrary order and overlap without expanding frame IDs.
/// A singleton inherits the grid stride.
pub fn Span::select(
  self : Span,
  runs : ArrayView[Span],
) -> Selection raise GridError {
  let copy : Array[Span] = []
  for i, r in runs {
    if self.index_of(r.first) is None ||
      self.index_of(r.last) is None ||
      (r.first != r.last && r.step != self.step) {
      raise Misaligned(i)
    }
    copy.push({ ..r, step: self.step, })
  }
  copy.sort_by(fn(a, b) { a.first.compare(b.first) })
  compact(self, copy)
}

///|
/// Membership lookup is logarithmic in the number of runs.
pub fn Selection::contains(self : Selection, frame : Int32) -> Bool {
  if self.grid.index_of(frame) is None {
    return false
  }
  let mut lo = 0
  let mut hi = self.runs.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    let r = self.runs[mid]
    if frame < r.first {
      hi = mid
    } else if frame > r.last {
      lo = mid + 1
    } else {
      return true
    }
  }
  false
}

///|
/// Return all grid frames outside this selection. No frame expansion.
pub fn Selection::complement(self : Selection) -> Selection {
  let mut cursor = 0L
  let result = []
  for run in self.runs {
    let a = self.grid.ordinal(run.first)
    if cursor < a {
      result.push(self.grid.slice(cursor, a))
    }
    cursor = self.grid.ordinal(run.last) + 1L
  }
  if cursor < self.grid.count() {
    result.push(self.grid.slice(cursor, self.grid.count()))
  }
  compact(self.grid, result)
}

///|
/// Compact text, suitable for audit logs. The empty set prints as "".
pub fn Selection::format(self : Selection) -> String {
  self.runs.iter().map(r => r.format()).join(",")
}
