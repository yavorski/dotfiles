--- @brief
--- split/join code blocks, fn args, arrays, tables - [n,v] <sj>

local Lazy = require("core/lazy")

-- FIX: re-split and join when a bracket shares a line with an argument
-- otherwise mini.splitjoin misses comma spaces and skips pad_brackets / del_trailing_separator
local function split_join()
  local splitjoin = require("mini.splitjoin")
  local result = splitjoin.toggle()
  if not result or #result == 0 then
    return
  end

  local first, last = result[1], result[#result]
  if first.line ~= last.line then
    return
  end

  local line = vim.api.nvim_buf_get_lines(0, first.line - 1, first.line, true)[1]
  local ch1, ch2 = line:sub(first.col, first.col), line:sub(last.col, last.col)
  if not ((ch1 == "(" and ch2 == ")") or (ch1 == "[" and ch2 == "]") or (ch1 == "{" and ch2 == "}")) then
    splitjoin.split()
    splitjoin.join()
  end
end

local function init_split_join()
  local splitjoin = require("mini.splitjoin")
  splitjoin.setup({
    mappings = {
      toggle = "sj",
    },
    join = {
      hooks_post = {
        splitjoin.gen_hook.pad_brackets({ brackets = { "%b{}", "%b[]" } }),
        splitjoin.gen_hook.del_trailing_separator(),
      },
    },
  })
end

Lazy.use {
  "nvim-mini/mini.splitjoin",
  keys = {
    { "sj", split_join, silent = true, desc = "Split/Join" },
    { "sJ", split_join, silent = true, desc = "Split/Join" },
  },
  config = init_split_join,
}
