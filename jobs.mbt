///|
/// An indexed list of retry jobs stored in O(number of runs) space.
/// A single job never crosses a frame outside the selection.
#derive(Debug, Eq)
pub struct Jobs {
  selection : Selection
  limit : Int32
  count : Int64
  priv ends : ReadOnlyArray[Int64]
}

///|
#derive(Debug, Eq)
pub suberror JobError {
  InvalidLimit
}

///|
/// Partition each run independently so no job needs to skip a good frame.
pub fn Selection::jobs(self : Selection, limit : Int32) -> Jobs raise JobError {
  guard limit > 0 else { raise InvalidLimit }
  let ends = []
  let mut count = 0L
  for r in self.runs {
    count += (r.count() - 1L) / limit.to_int64() + 1L
    ends.push(count)
  }
  { selection: self, limit, count, ends: ReadOnlyArray::from_array(ends), }
}

///|
fn Jobs::before(self : Jobs, i : Int32) -> Int64 {
  if i == 0 {
    0L
  } else {
    self.ends[i - 1]
  }
}

///|
/// Zero-based random access, including the final partial job in each run.
pub fn Jobs::at(self : Jobs, job : Int64) -> Span? {
  if job < 0L || job >= self.count {
    return None
  }
  let mut lo = 0
  let mut hi = self.ends.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    if self.ends[mid] <= job {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  let r = self.selection.runs[lo]
  let start = (job - self.before(lo)) * self.limit.to_int64()
  Some(r.slice(start, (start + self.limit.to_int64()).min(r.count())))
}

///|
/// Locate the job responsible for a reported frame, without expanding jobs.
pub fn Jobs::owner(self : Jobs, frame : Int32) -> Int64? {
  if self.selection.grid.index_of(frame) is None {
    return None
  }
  let mut lo = 0
  let mut hi = self.ends.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    let r = self.selection.runs[mid]
    if frame < r.first {
      hi = mid
    } else if frame > r.last {
      lo = mid + 1
    } else {
      return Some(self.before(mid) + r.ordinal(frame) / self.limit.to_int64())
    }
  }
  None
}
