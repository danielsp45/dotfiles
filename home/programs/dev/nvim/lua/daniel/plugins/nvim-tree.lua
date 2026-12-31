return {
  "nvim-tree/nvim-tree.lua",
  version = "*",
  lazy = false,
  dependencies = {
    "nvim-tree/nvim-web-devicons",
  },
  config = function()
    require("nvim-tree").setup {
      view = {
        side = "right",
      },
    }

    vim.keymap.set("n", "<S-n>", "<cmd>NvimTreeToggle<CR>", { desc = "Toggle file tree" })
    vim.keymap.set("n", "<leader>n", "<cmd>NvimTreeFindFile!<CR>", { desc = "Show current file in tree" })
  end,
}
