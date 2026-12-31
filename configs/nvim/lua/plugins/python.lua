local function project_python(root)
  for _, env in ipairs({ vim.env.VIRTUAL_ENV or "", vim.env.CONDA_PREFIX or "", root .. "/.venv" }) do
    if env ~= "" and vim.fn.executable(env .. "/bin/python") == 1 then
      return env .. "/bin/python"
    end
  end

  local pyenv = vim.fn.exepath("pyenv")
  if pyenv == "" then
    pyenv = (vim.env.PYENV_ROOT or vim.fn.expand("~/.pyenv")) .. "/bin/pyenv"
  end
  if vim.fn.executable(pyenv) == 1 then
    local result = vim.system({ pyenv, "which", "python3" }, { cwd = root, text = true }):wait(1000)
    if result.code == 0 then
      return vim.trim(result.stdout)
    end
  end
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        pyright = {
          root_markers = {
            "pyrightconfig.json",
            "pyproject.toml",
            "setup.py",
            "setup.cfg",
            "requirements.txt",
            "Pipfile",
            ".python-version",
            ".git",
          },
          before_init = function(_, config)
            local python = config.settings.python
            python.pythonPath = python.pythonPath or project_python(config.root_dir or vim.fn.getcwd())
          end,
        },
      },
    },
  },
  {
    "linux-cultist/venv-selector.nvim",
    cond = function()
      return vim.fn.executable("fd") == 1 or vim.fn.executable("fdfind") == 1
    end,
  },
}
