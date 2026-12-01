///|
fn component_source() -> String {
  let source =
    #|<script setup>
    #|struct Props {
    #|  title : String
    #|}
    #|
    #|struct Expose {
    #|  focus : Unit
    #|}
    #|
    #|let props : Props = defineProps()
    #|let expose : Expose = defineExpose()
    #|</script>
    #|
    #|<template>
    #|  <h1>{{ props.title }}</h1>
    #|</template>
  source
}

///|
fn invalid_props_source() -> String {
  let source =
    #|<script setup>
    #|struct Props {
    #|  title : String
    #|}
    #|
    #|let props : Props = defineProps()
    #|</script>
    #|
    #|<template>
    #|  <h1>{{ props.missing }}</h1>
    #|</template>
  source
}

///|
fn find_offset(source : String, needle : String) -> Int32 {
  let chars = source.to_array()
  let pattern = needle.to_array()
  let last = chars.length() - pattern.length()
  let mut cursor = 0
  while cursor <= last {
    let mut matched = true
    for index in 0..<pattern.length() {
      if chars[cursor + index] != pattern[index] {
        matched = false
        break
      }
    }
    if matched {
      return cursor
    }
    cursor += 1
  }
  0
}

///|
fn line_character_at(source : String, needle : String) -> (Int32, Int32) {
  let start = find_offset(source, needle)
  let chars = source.to_array()
  let mut line = 0
  let mut character = 0
  let mut cursor = 0
  while cursor < start {
    if chars[cursor] == '\n' {
      line += 1
      character = 0
    } else {
      character += if chars[cursor].to_int() > 0xFFFF { 2 } else { 1 }
    }
    cursor += 1
  }
  (line, character)
}

///|
fn open_request(uri : String, text : String) -> String {
  @lsp.stringify_json(
    @lsp.json_object([
      ("jsonrpc", @js.any("2.0")),
      ("method", @js.any("textDocument/didOpen")),
      (
        "params",
        @lsp.json_object([
          (
            "textDocument",
            @lsp.json_object([("uri", @js.any(uri)), ("text", @js.any(text))]),
          ),
        ]),
      ),
    ]),
  )
}

///|
fn change_request(uri : String, text : String) -> String {
  @lsp.stringify_json(
    @lsp.json_object([
      ("jsonrpc", @js.any("2.0")),
      ("method", @js.any("textDocument/didChange")),
      (
        "params",
        @lsp.json_object([
          ("textDocument", @lsp.json_object([("uri", @js.any(uri))])),
          (
            "contentChanges",
            @lsp.json_array([@lsp.json_object([("text", @js.any(text))])]),
          ),
        ]),
      ),
    ]),
  )
}

///|
fn close_request(uri : String) -> String {
  @lsp.stringify_json(
    @lsp.json_object([
      ("jsonrpc", @js.any("2.0")),
      ("method", @js.any("textDocument/didClose")),
      (
        "params",
        @lsp.json_object([
          ("textDocument", @lsp.json_object([("uri", @js.any(uri))])),
        ]),
      ),
    ]),
  )
}

///|
fn position_request(
  id : Int32,
  method_name : String,
  line : Int32,
  character : Int32,
) -> String {
  @lsp.stringify_json(
    @lsp.json_object([
      ("jsonrpc", @js.any("2.0")),
      ("id", @js.any(id)),
      ("method", @js.any(method_name)),
      (
        "params",
        @lsp.json_object([
          (
            "textDocument",
            @lsp.json_object([("uri", @js.any("file:///Component.mbtv"))]),
          ),
          (
            "position",
            @lsp.json_object([
              ("line", @js.any(line)),
              ("character", @js.any(character)),
            ]),
          ),
        ]),
      ),
    ]),
  )
}

///|
fn references_request(
  id : Int32,
  line : Int32,
  character : Int32,
  include_declaration : Bool,
) -> String {
  @lsp.stringify_json(
    @lsp.json_object([
      ("jsonrpc", @js.any("2.0")),
      ("id", @js.any(id)),
      ("method", @js.any("textDocument/references")),
      (
        "params",
        @lsp.json_object([
          (
            "textDocument",
            @lsp.json_object([("uri", @js.any("file:///Component.mbtv"))]),
          ),
          (
            "position",
            @lsp.json_object([
              ("line", @js.any(line)),
              ("character", @js.any(character)),
            ]),
          ),
          (
            "context",
            @lsp.json_object([
              ("includeDeclaration", @js.any(include_declaration)),
            ]),
          ),
        ]),
      ),
    ]),
  )
}

///|
fn formatting_request(id : Int32) -> String {
  @lsp.stringify_json(
    @lsp.json_object([
      ("jsonrpc", @js.any("2.0")),
      ("id", @js.any(id)),
      ("method", @js.any("textDocument/formatting")),
      (
        "params",
        @lsp.json_object([
          (
            "textDocument",
            @lsp.json_object([("uri", @js.any("file:///Component.mbtv"))]),
          ),
          (
            "options",
            @lsp.json_object([
              ("tabSize", @js.any(2)),
              ("insertSpaces", @js.any(true)),
            ]),
          ),
        ]),
      ),
    ]),
  )
}

///|
fn unformatted_source() -> String {
  let source =
    #|<script setup>
    #|let count = 1
    #|</script>
    #|<template><div><span>{{ count }}</span></div></template>
  source
}

///|
test "initialize advertises hover definition completion references and formatting" {
  let state = @lsp.ServerState::new()
  let result = @lsp.handle_message(
    state, "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{}}",
  )

  assert_eq(result.exit_code, None)
  assert_true(result.messages[0].contains("\"hoverProvider\":true"))
  assert_true(result.messages[0].contains("\"definitionProvider\":true"))
  assert_true(result.messages[0].contains("\"referencesProvider\":true"))
  assert_true(
    result.messages[0].contains("\"documentFormattingProvider\":true"),
  )
  assert_true(result.messages[0].contains("\"completionProvider\""))
  assert_true(result.messages[0].contains("\"renameProvider\""))
  assert_true(result.messages[0].contains("\"prepareProvider\":true"))
  assert_true(result.messages[0].contains("\"codeActionProvider\""))
  assert_true(result.messages[0].contains("\"quickfix\""))
  assert_true(result.messages[0].contains("\"positionEncoding\":\"utf-16\""))
  assert_true(
    result.messages[0].contains(
      "\"version\":\"" + @compiler_common.VERSION + "\"",
    ),
  )
}

///|
test "prepareRename, rename, and codeAction return graceful empty responses" {
  let state = @lsp.ServerState::new()
  let no_diagnostics : Array[@js.Any] = []
  ignore(
    @lsp.handle_message(
      state,
      open_request("file:///Component.mbtv", component_source()),
    ),
  )
  let prepare = @lsp.handle_message(
    state,
    position_request(10, "textDocument/prepareRename", 0, 0),
  )
  assert_true(prepare.messages[0].contains("\"result\":null"))
  let rename = @lsp.handle_message(
    state,
    @lsp.stringify_json(
      @lsp.json_object([
        ("jsonrpc", @js.any("2.0")),
        ("id", @js.any(11)),
        ("method", @js.any("textDocument/rename")),
        (
          "params",
          @lsp.json_object([
            (
              "textDocument",
              @lsp.json_object([("uri", @js.any("file:///Component.mbtv"))]),
            ),
            (
              "position",
              @lsp.json_object([("line", @js.any(0)), ("character", @js.any(0))]),
            ),
            ("newName", @js.any("renamed")),
          ]),
        ),
      ]),
    ),
  )
  assert_true(rename.messages[0].contains("\"changes\":{}"))
  let code_action = @lsp.handle_message(
    state,
    @lsp.stringify_json(
      @lsp.json_object([
        ("jsonrpc", @js.any("2.0")),
        ("id", @js.any(12)),
        ("method", @js.any("textDocument/codeAction")),
        (
          "params",
          @lsp.json_object([
            (
              "textDocument",
              @lsp.json_object([("uri", @js.any("file:///Component.mbtv"))]),
            ),
            (
              "range",
              @lsp.json_object([
                (
                  "start",
                  @lsp.json_object([
                    ("line", @js.any(0)),
                    ("character", @js.any(0)),
                  ]),
                ),
                (
                  "end",
                  @lsp.json_object([
                    ("line", @js.any(0)),
                    ("character", @js.any(0)),
                  ]),
                ),
              ]),
            ),
            (
              "context",
              @lsp.json_object([
                ("diagnostics", @lsp.json_array(no_diagnostics)),
              ]),
            ),
          ]),
        ),
      ]),
    ),
  )
  assert_true(code_action.messages[0].contains("\"result\":[]"))
}

///|
test "didOpen publishes diagnostics for unknown props members" {
  let state = @lsp.ServerState::new()
  let request = open_request("file:///Component.mbtv", invalid_props_source())
  let result = @lsp.handle_message(state, request)

  assert_eq(result.exit_code, None)
  assert_true(result.messages[0].contains("publishDiagnostics"))
  assert_true(result.messages[0].contains("unknown props member"))
}

///|
test "didChange replaces cached text and didClose clears diagnostics" {
  let state = @lsp.ServerState::new()
  ignore(
    @lsp.handle_message(
      state,
      open_request("file:///Component.mbtv", invalid_props_source()),
    ),
  )

  let changed = @lsp.handle_message(
    state,
    change_request("file:///Component.mbtv", component_source()),
  )
  assert_true(changed.messages[0].contains("\"diagnostics\":[]"))

  let closed = @lsp.handle_message(
    state,
    close_request("file:///Component.mbtv"),
  )
  assert_true(closed.messages[0].contains("\"diagnostics\":[]"))
}

///|
test "hover definition and completion use opened documents" {
  let state = @lsp.ServerState::new()
  let source = component_source()
  let did_open = open_request("file:///Component.mbtv", source)
  ignore(@lsp.handle_message(state, did_open))

  let (member_line, member_character) = line_character_at(
    source, "title }}</h1>",
  )
  let hover = @lsp.handle_message(
    state,
    position_request(2, "textDocument/hover", member_line, member_character),
  )
  let definition = @lsp.handle_message(
    state,
    position_request(
      3, "textDocument/definition", member_line, member_character,
    ),
  )
  let (definition_line, _) = line_character_at(source, "title : String")
  let (complete_line, complete_character) = line_character_at(
    source, "props.title",
  )
  let completion = @lsp.handle_message(
    state,
    position_request(
      4,
      "textDocument/completion",
      complete_line,
      complete_character + 6,
    ),
  )

  assert_true(hover.messages[0].contains("props title : String"))
  assert_true(
    definition.messages[0].contains("\"line\":" + definition_line.to_string()),
  )
  assert_true(completion.messages[0].contains("\"label\":\"title\""))
}

///|
test "position requests reject negative line and character" {
  let state = @lsp.ServerState::new()
  ignore(
    @lsp.handle_message(
      state,
      open_request("file:///Component.mbtv", component_source()),
    ),
  )

  let negative_line = @lsp.handle_message(
    state,
    position_request(8, "textDocument/hover", -1, 0),
  )
  let negative_character = @lsp.handle_message(
    state,
    position_request(9, "textDocument/definition", 0, -1),
  )

  assert_true(negative_line.messages[0].contains("\"code\":-32602"))
  assert_true(negative_character.messages[0].contains("\"code\":-32602"))
}

///|
test "server completion returns defineExpose members" {
  let state = @lsp.ServerState::new()
  let source =
    #|<script setup>
    #|struct Expose {
    #|  focus : Unit
    #|}
    #|
    #|let expose : Expose = defineExpose()
    #|let x = expose.
    #|</script>
    #|
    #|<template><div /></template>
  let did_open = open_request("file:///Component.mbtv", source)
  ignore(@lsp.handle_message(state, did_open))

  let (line, character) = line_character_at(source, "expose.")
  let completion = @lsp.handle_message(
    state,
    position_request(5, "textDocument/completion", line, character + 7),
  )

  assert_true(completion.messages[0].contains("\"label\":\"focus\""))
}

///|
test "completion returns template event candidates" {
  let state = @lsp.ServerState::new()
  let source =
    #|<template>
    #|  <button @></button>
    #|</template>
  let did_open = open_request("file:///Component.mbtv", source)
  ignore(@lsp.handle_message(state, did_open))

  let (line, character) = line_character_at(source, "@></button>")
  let completion = @lsp.handle_message(
    state,
    position_request(5, "textDocument/completion", line, character + 1),
  )

  assert_true(completion.messages[0].contains("\"label\":\"@click\""))
}

///|
test "server references return declaration and usage locations" {
  let state = @lsp.ServerState::new()
  let source = component_source()
  ignore(
    @lsp.handle_message(state, open_request("file:///Component.mbtv", source)),
  )

  let (member_line, member_character) = line_character_at(
    source, "title }}</h1>",
  )
  let (definition_line, _) = line_character_at(source, "title : String")
  let references = @lsp.handle_message(
    state,
    references_request(6, member_line, member_character, true),
  )

  assert_true(
    references.messages[0].contains("\"line\":" + definition_line.to_string()),
  )
  assert_true(
    references.messages[0].contains("\"line\":" + member_line.to_string()),
  )
}

///|
test "server formatting returns one full-document edit" {
  let state = @lsp.ServerState::new()
  let source = unformatted_source()
  ignore(
    @lsp.handle_message(state, open_request("file:///Component.mbtv", source)),
  )

  let formatting = @lsp.handle_message(state, formatting_request(7))

  assert_true(formatting.messages[0].contains("\"newText\":\"<script setup>"))
  assert_true(formatting.messages[0].contains("\\n\\n<template>\\n  <div>"))
  assert_true(formatting.messages[0].contains("<span>{{ count }}</span>"))
}
