return {
  "danielsp45/brief.nvim",
  dev = true,
  cmd = "Brief",
  keys = {
    { "<M-c>", "<cmd>Brief chat<cr>", desc = "Toggle the Claude popup" },
    { "<M-c>", "<cmd>Brief send<cr>", mode = "x", desc = "Send the selection to Claude" },
    { "<M-CR>", "<cmd>Brief terminal<cr>", desc = "Toggle the terminal popup" },
    { "<leader>C", "<cmd>Brief edit<cr>", mode = "x", desc = "Edit the selection with AI" },
    { "<leader>T", "<cmd>Brief task<cr>", mode = { "n", "x" }, desc = "Run a project task with AI" },
    { "<leader>O", "<cmd>Brief change<cr>", desc = "Pick the OpenSpec change" },
  },
  opts = {},
}
