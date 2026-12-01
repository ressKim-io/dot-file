-- ~/.config/nvim/init.lua  (repo/nvim/init.lua 로의 심볼릭 링크)
-- DevOps + Rust/Go 중심 Neovim 설정 (모듈 구조)

-- ============================================================================
-- 기본 설정 로드
-- ============================================================================
require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.devops")

-- ============================================================================
-- rust-analyzer 설정 (rustaceanvim)
--
-- 반드시 lazy.setup() *이전*, 그리고 after/ftplugin/rust.lua 가 아닌 여기에
-- 둬야 한다. ftplugin 은 플러그인 초기화 이후에 source 되므로 무시된다.
--
-- 설정 키는 `rust-analyzer --print-config-schema` 로 검증한 것만 쓴다.
-- rust-analyzer 는 모르는 키를 조용히 무시하므로(경고조차 없음) 오타나 옛날 키를
-- 넣으면 "설정했는데 아무 일도 안 일어나는" 상태가 된다.
--
-- 스키마에 존재하지 않는 키 (rust-analyzer 1.96.0 기준, 쓰지 말 것):
--   cargo.allFeatures           → cargo.features = "all"
--   files.excludeDirs           → files.exclude
--   cargo.loadOutDirsFromCheck  → 제거됨. 대체 키 없음
--   checkOnSave.command         → check.command
--
-- 명시하지 않은 것들 (기본값이 이미 원하는 값):
--   cargo.buildScripts.enable = true   (build.rs 생성 코드 인식)
--   procMacro.enable          = true   (derive 매크로)
-- ============================================================================
vim.g.rustaceanvim = {
  tools = {
    -- neotest 를 이미 쓰므로 테스트 실행 경로를 하나로 통일한다.
    test_executor = "neotest",
    float_win_config = { border = "rounded" },
  },
  server = {
    default_settings = {
      ["rust-analyzer"] = {
        -- checkOnSave 는 boolean, 실행할 커맨드는 check.command 다.
        -- (구버전 문서의 checkOnSave.command 는 존재하지 않는 키)
        checkOnSave = true,
        check = { command = "clippy" },

        -- files.exclude 는 워크스페이스 루트 기준 상대 경로다. glob 은 지원 안 됨.
        files = { exclude = { ".git", "target", ".direnv", "node_modules" } },

        -- cargo.features: 기본값 [] = default feature 만. cargo build 와 동일하게
        -- 동작하므로 터미널에서 보는 진단과 어긋나지 않는다.
        -- feature gate 뒤의 코드까지 분석하고 싶으면 "all" 로 바꾼다. 단
        -- 상호 배타적인 feature 를 가진 crate 에서는 분석이 깨질 수 있다.
        -- cargo = { features = "all" },
      },
    },
  },
}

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
  -- clone 직후 lazy-lock.json 의 lazy.nvim 커밋으로 맞춘다.
  -- 부트스트랩 clone 은 lazy 의 install 파이프라인 밖이라 lockfile 이 적용되지 않는데,
  -- 첫 실행 자동 설치가 끝나면 Lock.update() 가 설치된 모든 플러그인(lazy.nvim 포함)의
  -- "현재" 커밋을 lock 에 기록한다 (lua/lazy/manage/lock.lua). 그래서 새 PC 에서는
  -- stable 태그 커밋이 lock 을 덮어썼고(install.sh 의 `Lazy! restore` 보다 먼저),
  -- 이 디렉토리가 심볼릭 링크라 레포가 더러워졌다 (2026-12-01 WSL 에서 확인).
  -- --filter=blob:none clone 도 모든 브랜치 커밋을 받으므로 main 의 커밋으로 checkout 된다.
  local ok, lock = pcall(function()
    local lines = vim.fn.readfile(vim.fn.stdpath("config") .. "/lazy-lock.json")
    return vim.json.decode(table.concat(lines, "\n"))
  end)
  local commit = ok and type(lock) == "table" and lock["lazy.nvim"] and lock["lazy.nvim"].commit
  if commit then
    vim.fn.system({ "git", "-C", lazypath, "checkout", "--quiet", commit })
    if vim.v.shell_error ~= 0 then
      vim.notify("lazy.nvim: lock 의 커밋 " .. commit .. " 으로 checkout 실패, stable 로 진행", vim.log.levels.WARN)
    end
  end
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
