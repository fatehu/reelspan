///|
/// Inclusive, increasing frame progression. The stored last frame is
/// always a real member, even when an input limit is off the grid.
#derive(Eq, Debug, ToJson)
pub struct Span {
  first : Int32
  last : Int32
  step : Int32
}

///|
/// Invalid grid parameters are reported before any range arithmetic.
#derive(Eq, Debug)
pub suberror RangeError {
  Descending(Int32, Int32)
  BadStep(Int32)
}

///|
/// Construct the progression first, first + step, ... up to limit.
pub fn span(
  first : Int32,
  limit : Int32,
  step~ : Int32 = 1,
) -> Span raise RangeError {
  guard step > 0 else { raise BadStep(step) }
  guard first <= limit else { raise Descending(first, limit) }
  let start = first.to_int64()
  let width = limit.to_int64() - start
  let stride = step.to_int64()
  let last = (start + width / stride * stride).to_int()
  { first, last, step, }
}

///|
/// Count the frames in constant space, including the full signed 32-bit range.
pub fn Span::count(self : Span) -> Int64 {
  (self.last.to_int64() - self.first.to_int64()) / self.step.to_int64() + 1L
}

///|
/// Get the frame at a zero-based position without expanding the sequence.
pub fn Span::frame_at(self : Span, ordinal : Int64) -> Int32? {
  if ordinal < 0L || ordinal >= self.count() {
    return None
  }
  Some((self.first.to_int64() + ordinal * self.step.to_int64()).to_int())
}

///|
/// Inverse of frame_at. Off-grid values have no ordinal.
pub fn Span::index_of(self : Span, frame : Int32) -> Int64? {
  guard self.first <= frame && frame <= self.last else { return None }
  let offset = frame.to_int64() - self.first.to_int64()
  if offset % self.step.to_int64() != 0L {
    return None
  }
  Some(offset / self.step.to_int64())
}

///|
/// Render an unambiguous signed range for logs and retry records.
pub fn Span::format(self : Span) -> String {
  if self.first == self.last {
    return self.first.to_string()
  }
  let range = self.first.to_string() + ".." + self.last.to_string()
  if self.step == 1 {
    range
  } else {
    range + "x" + self.step.to_string()
  }
}
