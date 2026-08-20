-- lua/plugins/treesitter.lua
-- treesitter + 추가 파서
--
-- NOTE: nvim-treesitter `master` 브랜치는 archived 되었고 Neovim 0.12+ 를
-- 지원하지 않는다 (highlighter injection 처리에서 `node:range()` nil 크래시).
-- 그래서 Neovim 0.11+ 전용인 `main` 브랜치로 마이그레이션했다.
-- main 브랜치는 모듈 기반 설정(configs.setup)이 사라지고,
--   - highlight  : Neovim 네이티브 `vim.treesitter.start()`
--   - indent     : `require'nvim-treesitter'.indentexpr()` (experimental)
--   - injection  : 자동 (설정 불필요)
-- 으로 분리되었다. `incremental_selection` 모듈은 main 에서 제거됨
-- (노드 선택은 editor.lua 의 flash `S` 로 대체).

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      -- 파서 설치 (비동기). 미설치 파서는 백그라운드에서 컴파일되며,
      -- 완료 전에는 아래 FileType autocmd 이 조용히 skip 한다.
      -- java 는 읽기 전용(하이라이팅만). LSP/DAP/포매터는 두지 않는다 — IntelliJ 담당.
      -- javascript/typescript/html/css 는 JS/TS 스택 제거와 함께 뺐다.
      local ensure_installed = {
        "rust", "ron",
        "go", "gomod", "gosum",
        "python", "java", "lua", "bash",
        "yaml", "json", "toml", "hcl", "terraform", "dockerfile",
        "make", "markdown", "markdown_inline",
        "vim", "vimdoc", "regex", "query",
      }
      pcall(function()
        require("nvim-treesitter").install(ensure_installed)
      end)

      -- highlight + indent 는 파서가 있을 때만 켠다 (silent fallback).
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
        callback = function(args)
          local buf = args.buf

          -- 큰 파일은 treesitter 끄기 (100KB 초과)
          local max_filesize = 100 * 1024
          local ok, stats = pcall(vim.loop.fs_stat, vim.api.nvim_buf_get_name(buf))
          if ok and stats and stats.size > max_filesize then
            return
          end

          local ft = vim.bo[buf].filetype
          local lang = vim.treesitter.language.get_lang(ft) or ft

          -- 파서 미설치/미지원이면 vim.treesitter.start 가 에러 → pcall 로 흡수
          if pcall(vim.treesitter.start, buf, lang) then
            vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
}
