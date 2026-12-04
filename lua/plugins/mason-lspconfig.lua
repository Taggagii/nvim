return {
    "mason-org/mason-lspconfig.nvim",
    opts = {},
    dependencies = {
        {
            "mason-org/mason.nvim",
            opts = {
                registries = {
                    "github:mason-org/mason-registry",
                    "github:Crashdummyy/mason-registry", -- provides roslyn
                },
                ensure_installed = {
                    "prettier",
                    "js-debug-adapter"
                }
            }
        },
        "neovim/nvim-lspconfig",
    },
    config = function()
        local eslint_root_dir = vim.lsp.config.eslint.root_dir
        vim.lsp.config("eslint", {
            root_dir = function(bufnr, on_dir)
                local root
                eslint_root_dir(bufnr, function(dir)
                    root = dir
                end)

                if not root and not vim.fs.root(bufnr, { "deno.json", "deno.jsonc", "deno.lock" }) then
                    -- A nested lockfile can hide a shared ESLint config at the Git root.
                    local git_root = vim.fs.root(bufnr, ".git")
                    if git_root and vim.fn.filereadable(vim.fs.joinpath(git_root, ".eslintrc.js")) == 1 then
                        root = git_root
                    end
                end

                if root then
                    on_dir(root)
                end
            end,
        })

        local config = require('mason-lspconfig')
        config.setup {
            ensure_installed = { "eslint" }
        }

        -- Copilot LSP powers Sidekick's Next Edit Suggestions. Mason's registry
        -- currently pins a pulled npm version, so install it manually instead:
        --   npm install -g @github/copilot-language-server
        vim.lsp.enable('copilot')
    end

}
