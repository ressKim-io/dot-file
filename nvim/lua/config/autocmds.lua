-- lua/config/autocmds.lua
-- 자동 명령

-- 저장 시 trailing whitespace 제거
-- - modifiable 이 꺼진 버퍼(checkhealth 결과 등)에서 실행하면 E21 로 터진다.
-- - markdown 은 줄 끝 공백 2개가 줄바꿈 문법이라 제외한다.
-- - keeppatterns 로 마지막 검색 패턴(/ 레지스터)을 덮어쓰지 않는다.
local strip_ws_skip_ft = { markdown = true, diff = true }

vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*",
  callback = function(args)
    if not vim.bo[args.buf].modifiable or strip_ws_skip_ft[vim.bo[args.buf].filetype] then
      return
    end
    local save_cursor = vim.fn.getpos(".")
    vim.cmd([[keeppatterns %s/\s\+$//e]])
    vim.fn.setpos(".", save_cursor)
  end
})

-- 언어별 탭 설정
vim.api.nvim_create_autocmd("FileType", {
  pattern = "go",
  callback = function()
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
  end
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function()
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
  end
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "yaml",
  callback = function()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
  end
})

-- 마지막 편집 위치로 이동
vim.api.nvim_create_autocmd("BufReadPost", {
  pattern = "*",
  callback = function()
    local mark = vim.api.nvim_buf_get_mark(0, '"')
    local lcount = vim.api.nvim_buf_line_count(0)
    if mark[1] > 0 and mark[1] <= lcount then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end
})

-- Undo 디렉토리 자동 생성
local undo_dir = vim.fn.stdpath("data") .. "/undo"
if vim.fn.isdirectory(undo_dir) == 0 then
  vim.fn.mkdir(undo_dir, "p")
end
