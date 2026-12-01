-- lua/dotfile/health.lua
-- `:checkhealth dotfile` — 이 설정이 전제하는 버전 제약을 실제로 검사한다.
--
-- 왜 필요한가:
--   nvim 생태계에는 npm 의 peerDependencies 같은 중앙 호환성 레지스트리가 없다.
--   플러그인 README 는 절반 이상이 요구 버전을 안 적어놓고, lazy-lock.json 은
--   "무엇이 설치됐나" 의 기록이지 "무엇이 호환되나" 가 아니다.
--   그래서 확인된 제약을 여기 명시하고 실행 가능하게 만든다.
--
-- 갱신 방법:
--   플러그인을 올린 뒤 이 파일의 min_nvim 값을 해당 README 와 대조할 것.
--   출처를 주석에 남겨야 나중에 재확인이 가능하다.

local M = {}

local h = vim.health

-- ---------------------------------------------------------------------------
-- 1. nvim 버전 제약 (각 플러그인 README 에서 확인한 값)
-- ---------------------------------------------------------------------------
local NVIM_CONSTRAINTS = {
  -- { 플러그인, 최소 nvim, 출처/비고 }
  { "nvim-treesitter", "0.12.0", "README Requirements. main 브랜치는 태그 없는 이동 표적" },
  { "rustaceanvim",    "0.12.0", "README. v9 가 0.11 지원을 끊었다 (0.11 이면 ^8 로 핀)" },
  { "nvim-surround",   "0.12.0", "README 주석" },
  { "telescope.nvim",  "0.11.7", "README" },
  { "crates.nvim",     "0.11.0", "README" },
  { "mason-lspconfig.nvim", "0.11.0", "README" },
  { "mason.nvim",      "0.10.0", "README" },
  { "trouble.nvim",    "0.10.0", "README" },
  { "nvim-lspconfig",  "0.10.0", "README" },
}

-- ---------------------------------------------------------------------------
-- 2. 이 설정이 의존하는 nvim 코어 API
--    (0.12 에서 표준이 된 것들. 없어지면 설정이 조용히 망가진다)
-- ---------------------------------------------------------------------------
local CORE_APIS = {
  { "vim.lsp.config",     function() return vim.lsp.config ~= nil end,     "lsp.lua 의 서버 설정 방식" },
  { "vim.lsp.enable",     function() return vim.lsp.enable ~= nil end,     "lsp.lua 의 서버 활성화" },
  { "vim.diagnostic.jump", function() return vim.diagnostic.jump ~= nil end, "goto_prev/goto_next 대체" },
  { "vim.uv",             function() return vim.uv ~= nil end,             "init.lua 의 lazy 부트스트랩" },
  { "vim.pack",           function() return vim.pack ~= nil end,           "0.12 내장 플러그인 매니저 (미사용, 존재만 확인)" },
}

-- ---------------------------------------------------------------------------
-- 3. 코어 기본 키맵 (이 설정은 이것들을 재구현하지 않는 전제로 짜여 있다)
-- ---------------------------------------------------------------------------
local CORE_KEYMAPS = { "grn", "gra", "grr", "gri", "grt", "grx", "gO", "gc", "gcc", "]d", "[d" }

-- ---------------------------------------------------------------------------
-- 4. 외부 도구
-- ---------------------------------------------------------------------------
local EXTERNAL = {
  { "rust-analyzer", true,  "rustup component add rust-analyzer" },
  { "cargo",         true,  "https://rustup.rs" },
  { "rustc",         true,  "https://rustup.rs" },
  { "gopls",         true,  ":MasonInstall gopls" },
  { "go",            true,  "prerequisites/install-runtimes.sh" },
  { "codelldb",      true,  ":MasonInstall codelldb  (Rust 디버깅)" },
  { "cargo-nextest", false, "cargo install --locked cargo-nextest  (없으면 cargo test 로 fallback)" },
  { "lazygit",       true,  "<leader>gg" },
  { "rg",            true,  "telescope live grep" },
  { "fd",            true,  "telescope find files" },
}

-- mason 은 파일을 열 때(BufReadPre) 또는 :Mason 실행 때 로드되면서 mason/bin 을 PATH 에
-- 넣는다. 파일을 열지 않고 :checkhealth 를 돌리면 PATH 에 없어서, 설치돼 있는 codelldb·
-- gofumpt 등도 "없음"으로 나왔다 (2026-12-01 WSL·클린 설치 컨테이너에서 확인).
local MASON_BIN = vim.fn.stdpath("data") .. "/mason/bin"
local function available(name)
  return vim.fn.executable(name) == 1 or vim.fn.executable(MASON_BIN .. "/" .. name) == 1
end

local FORMATTERS = {
  "gofumpt", "goimports", "golangci-lint", "stylua", "shfmt",
  "shellcheck", "hadolint", "yamllint", "tflint", "prettier",
  "black", "isort", "ruff",
}

-- ---------------------------------------------------------------------------

local function parse(v)
  local a, b, c = v:match("^(%d+)%.(%d+)%.?(%d*)$")
  return { tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0 }
end

local function ge(a, b)
  local x, y = parse(a), parse(b)
  for i = 1, 3 do
    if x[i] ~= y[i] then return x[i] > y[i] end
  end
  return true
end

local function nvim_version()
  local v = vim.version()
  return ("%d.%d.%d"):format(v.major, v.minor, v.patch)
end

local function installed_plugins()
  local ok, Config = pcall(require, "lazy.core.config")
  if not ok then return nil end
  local set = {}
  for name, _ in pairs(Config.plugins) do set[name] = true end
  return set
end

function M.check()
  local cur = nvim_version()

  -- 1. nvim 버전
  h.start("Neovim 버전 vs 플러그인 요구사항")
  h.info(("현재 Neovim: %s"):format(cur))
  local plugins = installed_plugins()
  local worst, worst_name = "0.0.0", nil
  for _, c in ipairs(NVIM_CONSTRAINTS) do
    local name, min, src = c[1], c[2], c[3]
    if plugins and not plugins[name] then
      h.info(("%s — 미설치 (건너뜀)"):format(name))
    elseif ge(cur, min) then
      h.ok(("%-24s nvim >= %-8s  [%s]"):format(name, min, src))
    else
      h.error(("%-24s nvim >= %s 필요, 현재 %s"):format(name, min, cur),
        { ("출처: %s"):format(src), "Neovim 을 올리거나 해당 플러그인 버전을 내리세요" })
    end
    if ge(min, worst) then worst, worst_name = min, name end
  end
  h.info(("가장 높은 요구사항: nvim >= %s (%s)"):format(worst, worst_name or "?"))

  -- 2. 코어 API
  h.start("이 설정이 쓰는 Neovim 코어 API")
  for _, a in ipairs(CORE_APIS) do
    local name, fn, why = a[1], a[2], a[3]
    if fn() then h.ok(("%-22s %s"):format(name, why))
    else h.error(("%s 가 없습니다 — %s 가 동작하지 않습니다"):format(name, why)) end
  end

  -- 3. 코어 기본 키맵이 가려지지 않았는지
  h.start("코어 기본 키맵 (재구현/가림 여부)")
  local shadowed = {}
  for _, lhs in ipairs(CORE_KEYMAPS) do
    local m = vim.fn.maparg(lhs, "n", false, true)
    if not m or vim.tbl_isempty(m) then
      table.insert(shadowed, lhs .. " (없음)")
    elseif m.desc and m.desc:match("^Go to") then
      table.insert(shadowed, lhs .. " -> " .. m.desc)
    end
  end
  if #shadowed == 0 then
    h.ok(("%d개 코어 키맵 정상 (%s)"):format(#CORE_KEYMAPS, table.concat(CORE_KEYMAPS, " ")))
  else
    h.warn("가려졌거나 사라진 코어 키맵: " .. table.concat(shadowed, ", "),
      { "gr 을 references 로 매핑하면 gr* prefix 전체가 가려집니다",
        ":help lsp-defaults 참고" })
  end

  -- 4. 버전 고정
  --
  -- 재현성은 lazy-lock.json 이 보장한다. nvim 시작 시의 자동 설치 경로는
  -- lockfile=true 로 호출되므로(lazy/core/loader.lua) 새 머신에서도 lock
  -- 리비전이 설치된다. version= 핀은 재현성이 아니라 "update 가 어디까지
  -- 점프할 수 있는가" 를 제한하는 용도다.
  --
  -- 진짜 위험은 :Lazy sync / :Lazy update 다. 이 둘은 lock 을 보지 않고
  -- 브랜치 tip 으로 올린 뒤 lock 을 덮어쓴다. lock 을 보는 건 :Lazy restore 뿐.
  h.start("버전 고정")
  local ok_cfg, Config = pcall(require, "lazy.core.config")
  if ok_cfg then
    local lockpath = Config.options.lockfile
    local lf = io.open(lockpath, "r")
    if lf then
      local ok_json, lock = pcall(vim.json.decode, lf:read("*a"))
      lf:close()
      if ok_json then
        local n = vim.tbl_count(lock)
        h.ok(("lazy-lock.json: %d개 플러그인이 커밋 단위로 고정됨"):format(n))
        h.info("새 머신에서도 이 리비전으로 설치됩니다 (startup 자동 설치가 lock 을 사용)")
      else
        h.error(("lazy-lock.json 을 파싱할 수 없습니다: %s"):format(lockpath))
      end
    else
      h.error(("lazy-lock.json 이 없습니다: %s"):format(lockpath),
        { "재현 가능한 설치가 불가능합니다" })
    end

    local bounded = {}
    for name, pl in pairs(Config.plugins) do
      if pl.version or pl.commit or pl.tag then
        table.insert(bounded, ("%s = %s (메이저 업그레이드 차단)"):format(
          name, pl.version or pl.tag or pl.commit))
      elseif pl.branch then
        table.insert(bounded, ("%s @ %s 브랜치 (릴리스 태그 없음 — 이동 표적)"):format(name, pl.branch))
      end
    end
    table.sort(bounded)
    for _, b in ipairs(bounded) do h.info(b) end
  else
    h.warn("lazy.nvim 설정을 읽을 수 없습니다")
  end

  h.info("업데이트는 :Lazy update 로 의도적으로. 끝나면 이 검사를 다시 돌리세요")
  h.info("되돌리기: git checkout nvim/lazy-lock.json && :Lazy restore")

  -- 4-1. install.sh 가 sync 를 쓰고 있지 않은지
  --      (sync 는 설치만 하려는 상황에서 lock 을 덮어쓴다)
  local script = vim.fn.stdpath("config") .. "/install.sh"
  local sf = io.open(script, "r")
  if sf then
    local body = sf:read("*a"); sf:close()
    -- 주석(#)은 제외한다. 이 파일 자체가 "sync 를 쓰지 마라" 라고 설명하는
    -- 주석을 담고 있어서, 단순 문자열 검색이면 자기 자신에 걸린다.
    local invokes_sync = false
    for line in body:gmatch("[^\n]+") do
      local code = line:match("^%s*#") and "" or line
      if code:match("Lazy!?%s+sync") then invokes_sync = true break end
    end
    if invokes_sync then
      h.error("install.sh 가 :Lazy sync 를 호출합니다",
        { "sync 는 lock 을 무시하고 브랜치 tip 으로 올린 뒤 lock 을 덮어씁니다",
          "설치 목적이면 restore + clean 을 쓰세요" })
    else
      h.ok("install.sh 가 lock 을 덮어쓰지 않습니다 (restore 사용)")
    end
  end

  -- 5. 외부 도구
  h.start("외부 도구")
  for _, e in ipairs(EXTERNAL) do
    local name, required, hint = e[1], e[2], e[3]
    if available(name) then
      h.ok(name)
    elseif required then
      h.error(("%s 없음"):format(name), { hint })
    else
      h.warn(("%s 없음 (선택)"):format(name), { hint })
    end
  end

  -- 6. 포매터/린터
  h.start("포매터 / 린터 (conform.nvim + nvim-lint 가 참조)")
  local missing = {}
  for _, t in ipairs(FORMATTERS) do
    if not available(t) then table.insert(missing, t) end
  end
  if #missing == 0 then
    h.ok(("%d개 전부 설치됨"):format(#FORMATTERS))
  else
    h.warn(("미설치 %d개: %s"):format(#missing, table.concat(missing, ", ")),
      { ":MasonInstall " .. table.concat(missing, " ") })
  end

  -- 7. 배포 방식
  h.start("배포")
  local cfgdir = vim.fn.stdpath("config")
  local link = vim.uv.fs_readlink(cfgdir)
  if link then
    h.ok(("심볼릭 링크: %s -> %s"):format(cfgdir, link))
    h.info("repo 를 고치면 즉시 반영됩니다. install.sh 재실행 불필요")
  else
    h.warn(("%s 가 심볼릭 링크가 아닙니다 (복사본)"):format(cfgdir),
      { "repo 수정이 반영되지 않습니다. nvim/install.sh 를 다시 실행하세요",
        "after/ftplugin/ 도 배포되지 않습니다" })
  end
end

return M
