-- NOTE
-- https://github.com/catppuccin/nvim/releases/tag/v2.0.0

local colors = require("colors/colors")

return {
  -- nvim
  Include = { fg = colors.pink },
  Exception = { fg = colors.red },
  Repeat = { fg = colors.maroon },

  -- lsp
  ["@lsp.type.comment"] = { link = "@lsp" }, -- disable lsp comments, use tree-sitter instead

  -- tree-sitter
  ["@keyword.return"] = { fg = colors.red },
  ["@keyword.export"] = { fg = colors.pink },
  ["@keyword.operator"] = { fg = colors.stealth },
  ["@keyword.coroutine"] = { fg = colors.stealth },
  ["@constant.builtin"] = { fg = colors.pink },

  -- rust
  ["@lsp.typemod.keyword.async.rust"] = { fg = colors.stealth },
  ["@lsp.typemod.keyword.await.rust"] = { fg = colors.stealth },

  -- dotnet tree-sitter
  ["@type.c_sharp"] = { fg = colors.trick }, -- type names/refs: `MyClass`, `List<T>`
  ["@module.c_sharp"] = { fg = colors.peach }, -- namespaces: `MyApp.Services`
  ["@attribute.c_sharp"] = { fg = colors.mocha.yellow }, -- attributes: `[HttpGet]`
  ["@constructor.c_sharp"] = { fg = colors.peach }, -- constructors: `public User()`
  ["@keyword.type.c_sharp"] = { fg = colors.red }, -- type keywords: `class`, `record`, `interface`
  ["@keyword.import.c_sharp"] = { fg = colors.mauve }, -- `using`, `global using`
  ["@keyword.nameof.c_sharp"] = { fg = colors.softpink }, -- custom query: `nameof(...)`
  ["@keyword.modifier.c_sharp"] = { fg = colors.blue }, -- `public`, `static`, `readonly`, etc.
  ["@keyword.operator.c_sharp"] = { fg = colors.yellow }, -- `new`, `typeof`, `is`, `as`, `ref`
  ["@keyword.coroutine.c_sharp"] = { fg = colors.yellow }, -- `async`, `await`

  -- dotnet lsp semantic tokens
  -- Clear noisy LSP tokens (`@lsp`) so highlighting falls back to tree-sitter
  ["@lsp.type.class.cs"] = { link = "@lsp" }, -- disable styling attributes as classes
  ["@lsp.type.keyword.cs"] = { link = "@lsp" }, -- disable "keyword" since everything is a "keyword" and uses only 1 color
  ["@lsp.type.namespace.cs"] = { link = "@lsp" }, -- disable to use tree-sitter `@module`/namespace captures over the broad LSP namespace token

  -- dotnet lsp semantic tokens
  ["@lsp.type.enum.cs"] = { fg = colors.flamingo }, -- enum types: `Color`
  ["@lsp.type.struct.cs"] = { fg = colors.peach }, -- struct types: `Point`
  ["@lsp.type.constant.cs"] = { fg = colors.darkpink }, -- constants: `MaxSize`
  ["@lsp.type.interface.cs"] = { fg = colors.rosewater }, -- interfaces: `IUserService`
  ["@lsp.type.recordClass.cs"] = { fg = colors.stealth }, -- record classes: `UserRecord`
  ["@lsp.typemod.class.static.cs"] = { fg = colors.softcyan }, -- static classes: `MathHelpers`
  ["@lsp.type.xmlDocCommentName.cs"] = { fg = colors.mocha.yellow }, -- XML doc tag names: `summary`, `param`, `returns`

  -- css
  ["cssPseudo"] = { fg = colors.mauve },
  ["cssBoxProp"] = { link = "@property" },
  ["cssFontProp"] = { link = "@property" },
  ["cssTextProp"] = { link = "@property" },
  ["cssColorProp"] = { link = "@property" },
  ["cssVisualProp"] = { link = "@property" },
  ["cssBorderProp"] = { link = "@property" },
  ["cssAdvancedProp"] = { link = "@property" },
  ["cssBackgroundProp"] = { link = "@property" },

  -- stylus
  ["stylusId"] = { fg = colors.pink },
  ["stylusClass"] = { fg = colors.red },
  ["stylusImport"] = { fg = colors.pink },
  ["stylusVariable"] = { fg = colors.green },
  ["stylusProperty"] = { link = "@property" },

  -- xml
  ["xmlAttrib"] = { fg = colors.peach },
}
