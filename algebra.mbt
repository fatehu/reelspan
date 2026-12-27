///|
/// Linear merge of two selections over exactly the same expected grid.
pub fn Selection::union(
  self : Selection,
  other : Selection,
) -> Selection raise GridError {
  guard self.grid == other.grid else { raise DifferentGrid }
  let a = self.runs
  let b = other.runs
  let mut i = 0
  let mut j = 0
  let merged = []
  while i < a.length() || j < b.length() {
    if j == b.length() || (i < a.length() && a[i].first <= b[j].first) {
      merged.push(a[i])
      i += 1
    } else {
      merged.push(b[j])
      j += 1
    }
  }
  compact(self.grid, merged)
}

///|
/// Linear intersection, retaining only frames present in both inputs.
pub fn Selection::intersection(
  self : Selection,
  other : Selection,
) -> Selection raise GridError {
  guard self.grid == other.grid else { raise DifferentGrid }
  let mut i = 0
  let mut j = 0
  let common : Array[Span] = []
  while i < self.runs.length() && j < other.runs.length() {
    let a = self.runs[i]
    let b = other.runs[j]
    let first = a.first.max(b.first)
    let last = a.last.min(b.last)
    if first <= last {
      common.push({ first, last, step: self.grid.step, })
    }
    if a.last <= b.last {
      i += 1
    }
    if b.last <= a.last {
      j += 1
    }
  }
  compact(self.grid, common)
}

///|
/// Frames in the first selection which are absent from the second.
pub fn Selection::difference(
  self : Selection,
  other : Selection,
) -> Selection raise GridError {
  self.intersection(other.complement())
}
