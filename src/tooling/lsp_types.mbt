///|
#derive(Eq, Show, Debug)
pub struct ToolingPosition {
  line : Int32
  character : Int32
}

///|
#derive(Eq, Show, Debug)
pub struct ToolingRange {
  start : ToolingPosition
  end_ : ToolingPosition
}

///|
#derive(Eq, Show, Debug)
pub struct ToolingLocation {
  filename : String
  span : @compiler.SourceSpan
  range : ToolingRange
}

///|
#derive(Eq, Show)
pub struct ToolingDiagnostic {
  severity : String
  message : String
  location : ToolingLocation
}

///|
#derive(Eq, Show, Debug)
pub struct ToolingHover {
  contents : String
  location : ToolingLocation
}

///|
pub extend ToolingHover with Show::{to_string}

///|
#derive(Eq, Show)
pub struct ToolingDefinition {
  name : String
  location : ToolingLocation
}

///|
pub extend ToolingDefinition with Show::{to_string}

///|
#derive(Eq, Show)
pub struct ToolingCompletionItem {
  label : String
  kind : String
  detail : String
  insert_text : String
}

///|
#derive(Eq, Show, Debug)
pub struct ToolingTextEdit {
  range : ToolingRange
  new_text : String
}
