///|
test "manifest bridge preserves diagnostics and offsets" {
  let req = @bridge.example()
  assert_true(@bridge.scan(req).find("\"ready\":false") is Some(_))
  assert_true(@bridge.scan("null").has_prefix("{\"error\":"))
  assert_true(
    @bridge.scan(req.replace(old="1001..1008", new="1001..1")).has_prefix(
      "{\"error\":",
    ),
  )
}
