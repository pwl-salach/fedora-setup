return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      if opts.servers.gopls and vim.fn.executable("go") == 0 then
        opts.servers.gopls.mason = false
      end
    end,
  },
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      -- These installers invoke go on every startup until they succeed.
      if vim.fn.executable("go") == 0 then
        local needs_go = { goimports = true, ["golangci-lint"] = true, gofumpt = true, delve = true }
        opts.ensure_installed = vim.tbl_filter(function(tool)
          return not needs_go[tool]
        end, opts.ensure_installed)
      end
      table.insert(opts.ensure_installed, "debugpy")
    end,
  },
}
