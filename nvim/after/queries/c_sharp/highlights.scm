; extends

(invocation_expression
  function: (identifier) @keyword.nameof
  (#eq? @keyword.nameof "nameof")
  (#set! priority 111))
