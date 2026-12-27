///|
/// Strict ASCII signed decimal. Accumulate in Int64 and reject overflow
/// before the next digit, including very long untrusted filename components.
fn decimal(text : StringView) -> Int32? {
  if text.is_empty() {
    return None
  }
  let minus = text[0].to_int() == 45
  let begin = if minus { 1 } else { 0 }
  if begin == text.length() {
    return None
  }
  let cutoff = if minus { 2147483648L } else { 2147483647L }
  let mut value = 0L
  for i in begin..<text.length() {
    let digit = text[i].to_int() - 48
    if digit < 0 || digit > 9 {
      return None
    }
    value = value * 10L + digit.to_int64()
    if value > cutoff {
      return None
    }
  }
  Some(if minus { (-value).to_int() } else { value.to_int() })
}

///|
/// The failing token is preserved exactly.
#derive(Debug, Eq)
pub suberror SyntaxError {
  BadNumber(String)
  BadRange(String)
}

///|
fn number(text : StringView) -> Int32 raise SyntaxError {
  guard decimal(text) is Some(n) else { raise BadNumber(text.to_owned()) }
  n
}

///|
/// Parse a single frame, start..end, or start..endxstep. No whitespace,
/// implicit sign, thousands separator or fractional frame is accepted.
pub fn parse_span(text : StringView) -> Span raise {
  match text.split_once("..") {
    None => {
      let n = number(text)
      span(n, n)
    }
    Some((left, right)) => {
      if right.find("..") is Some(_) {
        raise BadRange(text.to_owned())
      }
      let start = number(left)
      match right.split_once("x") {
        None => span(start, number(right))
        Some((last, stride)) => span(start, number(last), step=number(stride))
      }
    }
  }
}
