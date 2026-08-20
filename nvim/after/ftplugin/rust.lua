-- after/ftplugin/rust.lua
-- Rust 버퍼 전용 키맵 (rustaceanvim)
--
-- 여기는 키맵만 둔다. vim.g.rustaceanvim 설정은 init.lua 에 있어야 한다
-- (이 파일은 플러그인 초기화 *이후* 에 source 되므로 설정이 무시됨).
--
-- <leader>r 네임스페이스는 전역에서 비워두고 Rust 버퍼에서만 채운다.

local bufnr = vim.api.nvim_get_current_buf()

local function map(lhs, cmd, desc)
  vim.keymap.set("n", lhs, function()
    vim.cmd.RustLsp(cmd)
  end, { buffer = bufnr, silent = true, desc = desc })
end

-- hover actions: 한 번 누르면 창이 뜨고, 다시 누르면 창 안으로 들어간다.
-- 여기서 buffer-local 로 K 를 먼저 잡아두면 LspAttach 의 코어 기본 hover 가
-- 덮어쓰지 않는다 (코어는 "커스텀 K 매핑이 없을 때만" 매핑함).
map("K", { "hover", "actions" }, "Hover actions")

map("<leader>ra", "codeAction", "Grouped code action")
map("<leader>rr", "runnables", "Runnables")
map("<leader>rt", "testables", "Testables")
map("<leader>rd", "debuggables", "Debuggables")

-- 진단: virtual text 한 줄로는 borrow checker/lifetime 에러를 읽을 수 없다.
--   renderDiagnostic  = cargo build 가 뿜는 형태 그대로 렌더링
--   explainError      = 거기에 error index 설명을 덧붙임
--   relatedDiagnostics= 여러 위치에 걸친 진단 사이를 오감 (여러 개면 quickfix)
map("<leader>rD", "renderDiagnostic", "Render diagnostic (cargo 형식)")
map("<leader>re", "explainError", "Explain error")
map("<leader>rR", "relatedDiagnostics", "Related diagnostics")

-- 매크로가 실제로 뭘 만들어내는지 확인
map("<leader>rm", "expandMacro", "Expand macro")
map("<leader>rM", { "view", "mir" }, "View MIR")
map("<leader>rH", { "view", "hir" }, "View HIR")

map("<leader>rc", "openCargo", "Open Cargo.toml")
map("<leader>rp", "parentModule", "Parent module")
map("<leader>ro", "openDocs", "Open docs.rs")
map("<leader>rP", "rebuildProcMacros", "Rebuild proc macros")

-- bang(!) = 직전 runnable 재실행. 커서 위치와 무관하게 "방금 그거 다시".
-- 실사용 빈도가 가장 높은 키다.
vim.keymap.set("n", "<leader>rl", "<cmd>RustLsp! runnables<cr>",
  { buffer = bufnr, silent = true, desc = "Rerun last runnable" })
vim.keymap.set("n", "<leader>rL", "<cmd>RustLsp! testables<cr>",
  { buffer = bufnr, silent = true, desc = "Rerun last testable" })
