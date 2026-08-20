-- ~/.config/nvim/init.lua  (repo/nvim/init.lua 로의 심볼릭 링크)
-- DevOps 친화적 Neovim 설정 (모듈 구조)

-- ============================================================================
-- 기본 설정 로드
-- ============================================================================
require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.devops")

-- ============================================================================
-- 패키지 매니저 (lazy.nvim) 부트스트랩
-- ============================================================================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- ============================================================================
-- 플러그인 로드 (lua/plugins/ 전체 자동 로드)
-- ============================================================================
require("lazy").setup({
  { import = "plugins" },
}, {
  install = { colorscheme = { "catppuccin" } },
  checker = { enabled = false },
  change_detection = { notify = false },
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})
