return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
        -- On the main branch, `setup` no longer takes `ensure_installed`;
        -- parsers are installed explicitly (no-op when already present).
        require("nvim-treesitter").install({
            "c", "cpp", "cmake", "make", "lua", "vim", "vimdoc", "query",
            "elixir", "heex", "javascript", "html", "nix",
            "markdown", "markdown_inline",
            "qmljs", "json", "hyprlang", "ini", "bash", "python", "rust",
            "toml", "yaml", "typescript", "tsx", "css", "typst",
        })

        vim.api.nvim_create_autocmd("FileType", {
            -- Starting treesitter disables the built-in syntax highlighting, so
            -- only do it for languages that have highlight queries.
            callback = function(args)
                local lang = vim.treesitter.language.get_lang(args.match)
                if lang and vim.treesitter.query.get(lang, "highlights") then
                    pcall(vim.treesitter.start, args.buf)
                end
            end,
        })
    end
}
