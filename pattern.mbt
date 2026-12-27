///|
/// One numeric field. Prefix and suffix are literal Unicode strings.
#derive(Debug, Eq, Hash, ToJson)
pub struct Pattern {
  prefix : String
  suffix : String
  width : Int32
}

///|
/// Reject multiple fields and unsupported percent expressions.
#derive(Debug, Eq)
pub suberror PatternError {
  MissingField
  MultipleFields
  InvalidWidth
  BadPercent
}

///|
/// Each '#' contributes one column. %d and %0Nd use printf minimum
/// width, including the sign. Width is bounded to 32 columns.
pub fn pattern(template : String) -> Pattern raise PatternError {
  let hash = template.find("#")
  let percent = template.find("%")
  match (hash, percent) {
    (None, None) => raise MissingField
    (Some(_), Some(_)) => raise MultipleFields
    (Some(i), None) => {
      let mut j = i + 1
      while j < template.length() && template[j].to_int() == 35 {
        j += 1
      }
      if template[j:].find("#") is Some(_) {
        raise MultipleFields
      }
      if j - i > 32 {
        raise InvalidWidth
      }
      {
        prefix: template[:i].to_owned(),
        suffix: template[j:].to_owned(),
        width: j - i,
      }
    }
    (None, Some(i)) => {
      let tail = template[i + 1:]
      if tail.find("%") is Some(_) {
        raise MultipleFields
      }
      guard tail.split_once("d") is Some((spec, suffix)) else {
        raise BadPercent
      }
      let width = if spec.is_empty() {
        1
      } else {
        guard spec.strip_prefix("0") is Some(digits) else { raise BadPercent }
        guard decimal(digits) is Some(w) &&
          w > 0 &&
          w <= 32 &&
          !digits.has_prefix("0") else {
          raise InvalidWidth
        }
        w
      }
      { prefix: template[:i].to_owned(), suffix: suffix.to_owned(), width, }
    }
  }
}

///|
/// Produce a canonical filename. Larger numbers are never truncated.
pub fn Pattern::filename(self : Pattern, frame : Int32) -> String {
  let sign = if frame < 0 { "-" } else { "" }
  let digits = frame.to_int64().abs().to_string()
  let zeros = (self.width - sign.length() - digits.length()).max(0)
  self.prefix + sign + "0".repeat(zeros) + digits + self.suffix
}

///|
/// Distinguish a different pass, a damaged numeric field, and a valid
/// frame number printed with non-canonical padding.
#derive(Debug, Eq, ToJson)
pub(all) enum Filename {
  Foreign
  Malformed
  WrongWidth(Int32)
  Canonical(Int32)
}

///|
/// Match the entire path. A non-canonical match cannot satisfy a delivery.
pub fn Pattern::classify(self : Pattern, path : String) -> Filename {
  guard path.strip_prefix(self.prefix) is Some(tail) &&
    tail.strip_suffix(self.suffix) is Some(field) else {
    return Foreign
  }
  guard decimal(field) is Some(frame) else { return Malformed }
  if self.filename(frame) == path {
    Canonical(frame)
  } else {
    WrongWidth(frame)
  }
}
