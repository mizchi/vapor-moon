///|
test "provide stores and returns the value unchanged" {
  @context.reset_for_tests()
  let returned = @context.provide("theme", "dark")
  assert_eq(returned, "dark")
}

///|
test "inject returns Some for a previously provided key" {
  @context.reset_for_tests()
  ignore(@context.provide("locale", "ja"))
  let value : String? = @context.inject("locale")
  assert_eq(value, Some("ja"))
}

///|
test "inject returns None for an unknown key" {
  @context.reset_for_tests()
  let value : String? = @context.inject("nonexistent")
  assert_eq(value, None)
}

///|
test "inject_or falls back to the default when nothing was provided" {
  @context.reset_for_tests()
  let value = @context.inject_or("missing", "fallback")
  assert_eq(value, "fallback")
}

///|
test "provide overwrites a previous value for the same key (Phase 1 flat scope)" {
  @context.reset_for_tests()
  ignore(@context.provide("counter", 1))
  ignore(@context.provide("counter", 2))
  let value : Int32? = @context.inject("counter")
  assert_eq(value, Some(2))
}

///|
test "different keys do not collide" {
  @context.reset_for_tests()
  ignore(@context.provide("a", 1))
  ignore(@context.provide("b", 2))
  let a : Int32? = @context.inject("a")
  let b : Int32? = @context.inject("b")
  assert_eq(a, Some(1))
  assert_eq(b, Some(2))
}
