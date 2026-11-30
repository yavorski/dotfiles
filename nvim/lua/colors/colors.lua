-- stylua: ignore
local mocha = {
	rosewater = "#f5e0dc",
	flamingo  = "#f2cdcd",
	pink      = "#f5c2e7",
	mauve     = "#cba6f7",
	red       = "#f38ba8",
	maroon    = "#eba0ac",
	peach     = "#fab387",
	yellow    = "#f9e2af",
	green     = "#a6e3a1",
	teal      = "#94e2d5",
	sky       = "#89dceb",
	sapphire  = "#74c7ec",
	blue      = "#89b4fa",
	lavender  = "#b4befe",
	surface2  = "#585b70",
	surface1  = "#45475a",
	surface0  = "#313244",
}

-- stylua: ignore
local colors = {
  mocha     = mocha,
  none      = "NONE",
  white     = "#ffffff", -- [*] White
  rosewater = "#f5e0dc", -- Winbar
  flamingo  = "#f2cdcd", -- Target word
  pink      = "#ff1493", -- [!] Just pink
  softpink  = "#f94ba6", -- [*] Soft pink
  darkpink  = "#f40064", -- [*] Dark pink
  mauve     = "#c678dd", -- [!] Tag
  purple    = "#bd5eff", -- [*]
  magenta   = "#ff5ef1", -- [*]
  red       = "#e95678", -- [!] Error
  maroon    = "#d16d9e", -- [!] Lighter red
  peach     = "#f5a97f", -- [!] Number
  yellow    = "#faf76e", -- [!] Warning
  green     = "#4bf99e", -- [!] Diff add
  teal      = "#94e2d5", -- Hint
  sky       = "#89dceb", -- Operator
  sapphire  = "#36d0e0", -- Constructor
  blue      = "#4ba6f9", -- [!] Diff changed
  lavender  = "#89b4fa", -- [!] CursorLine Nr
  text      = "#cdd6f4", -- Default FG
  subtext1  = "#bac2de", -- Indicator
  subtext0  = "#a6adc8", -- Float title
  overlay2  = "#9399b2", -- Popup FG
  overlay1  = "#7f849c", -- Conceal color
  overlay0  = "#6c7086", -- Fold color
  surface2  = "#585b70", -- Default comment
  surface1  = "#45475a", -- Darker comment
  surface0  = "#313244", -- Darkest comment
  trick     = "#1abc9c", -- [*] Trick
  stealth   = "#14ff80", -- [*] Type
  skyblue   = "#54b9f7", -- [*] Sky blue
  softcyan  = "#4bf9f5", -- [*] Soft cyan
  mantle    = "#181825", -- [!] Dark 13
  coal      = "#161622", -- [*] Dark 12
  slate     = "#14141f", -- [!] Dark 11
  crust     = "#11111b", -- [!] Dark 10
  dusk      = "#0f0f17", -- [*] Dark 9
  night     = "#0d1011", -- [*] Dark 8
  base      = "#0b0b10", -- [!] Dark 7 -- Default BG
  dark      = "#0a0a0f", -- [*] Dark 6
  darky     = "#07070c", -- [*] Dark 5
  matter    = "#050509", -- [*] Dark 4
  abyss     = "#030306", -- [*] Dark 3
  cosmic    = "#020204", -- [*] Dark 2
  void      = "#010102", -- [*] Dark 1
  black     = "#000000", -- [*] Dark 0 -- Just Black
}

return colors
