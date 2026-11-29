--- @brief
--- Render Markdown

local Lazy = require("core/lazy")

local function show_link()
  local line = vim.api.nvim_get_current_line()
  local col = vim.fn.col(".")
  for start, url, finish in line:gmatch("()%[.-%]%((.-)%)()") do
    if col >= start and col <= finish then
      local source = vim.api.nvim_get_current_win()
      local bufnr = vim.lsp.util.open_floating_preview({ url }, "plaintext", { title = " Link ", focus_id = "link-popup" })
      vim.keymap.set("n", "K", function()
        vim.api.nvim_set_current_win(source)
      end, { buffer = bufnr, nowait = true, silent = true })
      return
    end
  end
end

local function add_link_keymap(buf)
  if vim.b[buf].md_link_hover_keymap then
    return
  end
  vim.keymap.set("n", "K", show_link, { buffer = buf, desc = "Show markdown link" })
  vim.b[buf].md_link_hover_keymap = true
end

local function del_link_keymap(buf)
  if not vim.b[buf].md_link_hover_keymap then
    return
  end
  pcall(vim.keymap.del, "n", "K", { buffer = buf })
  vim.b[buf].md_link_hover_keymap = nil
end

--- @module "render-markdown"
--- @type render.md.UserConfig
local options = {
  anti_conceal = { enabled = false },
  render_modes = { "n", "c", "t", "v", "V", "\22" },
  on = {
    clear = function(ctx)
      del_link_keymap(ctx.buf)
    end,
    render = function(ctx)
      add_link_keymap(ctx.buf)
    end,
  },
  bullet = {
    enabled = true,
    icons = { "▪", "▫" },
  },
  code = {
    enabled = true,
    style = "language",
    width = "block",
    min_width = 80,
    above = "-",
    below = "-",
    border = "thin",
    language_border = "-",
  },
  heading = {
    enabled = true,
    border = true,
    border_virtual = true,
    width = "block",
    icons = {},
    right_pad = 2,
  },
  latex = {
    enabled = false,
  },
  pipe_table = {
    enabled = true,
    preset = "round",
    style = "full",
    cell = "padded",
    alignment_indicator = "━",
    border_virtual = true,
  },
}

Lazy.use {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { { "nvim-treesitter/nvim-treesitter", version = "main" } },
  ft = { "markdown" },
  cmd = { "RenderMarkdown" },
  keys = { { "<leader>R", "<cmd>RenderMarkdown toggle<cr>", desc = "Render Markdown" } },
  opts = options,
}
