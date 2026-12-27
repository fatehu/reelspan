///|
test "reject unrecognized JSON fields in nested objects" {
  let text = ToJson::to_json(@reelspan.example()).stringify()
  let bad = text.replace(old="\"path\":", new="\"typo_bytes\":0,\"path\":")
  assert_true(bad != text)
  let attempt = Ok(@reelspan.parse_request(bad)) catch { e => Err(e) }
  assert_true(attempt is Err(_))
}
