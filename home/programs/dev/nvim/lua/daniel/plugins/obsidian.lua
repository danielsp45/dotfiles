return {
  "obsidian-nvim/obsidian.nvim",
  version = "*",
  lazy = true,
  -- Load only for notes in the vault: the vault lives on the NAS, and setup()
  -- would hang every markdown buffer while the NAS is unreachable.
  event = {
    "BufReadPre /mnt/nas/Documents/Obsidian/MentalOS/*.md",
    "BufNewFile /mnt/nas/Documents/Obsidian/MentalOS/*.md",
  },
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  config = function()
    require("obsidian").setup {
      legacy_commands = false,
      workspaces = {
        {
          name = "MentalOS",
          path = "/mnt/nas/Documents/Obsidian/MentalOS//",
        },
      },
      notes_subdir = nil,
      new_notes_location = "current_dir",
      daily_notes = {
        folder = "daily",
        date_format = "%Y-%m-%d",
      },
      templates = {
        folder = "templates",
        date_format = "%Y-%m-%d",
        time_format = "%H:%M",
      },
      completion = {
        min_chars = 2,
      },
      picker = {
        name = "telescope.nvim",
      },
      ui = {
        enable = true,
      },
    }
  end,
}
