-- Neovim as a code reader: read code, review PRs, small edits, move between files.
-- Needs Neovim 0.13 (vim.pack, wildtrigger(), the dir browser) and ripgrep.

vim.loader.enable()

local map = vim.keymap.set
local augroup = vim.api.nvim_create_augroup("UserConfig", { clear = true })
local autocmd = function(event, opts)
	vim.api.nvim_create_autocmd(event, vim.tbl_extend("force", { group = augroup }, opts))
end

-- 1. Options ------------------------------------------------------------------

vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.number = true
vim.opt.title = true
vim.opt.cursorline = true
vim.opt.wrap = false
vim.opt.scrolloff = 10
vim.opt.sidescrolloff = 8

-- Defaults for new files; existing files follow their own indent (autocmd below)
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.softtabstop = 2
vim.opt.expandtab = true
vim.opt.smartindent = true

vim.opt.ignorecase = true
vim.opt.smartcase = true

-- 16 ANSI colors, so the default colorscheme is drawn with Rex's theme palette
vim.opt.termguicolors = false
-- The default colorscheme only colors strings, identifiers and functions; color a few more from the ANSI palette
for group, color in pairs({ Comment = 8, Statement = 1, Type = 3, Constant = 13, PreProc = 5, NonText = 8, LineNr = 8 }) do
	vim.api.nvim_set_hl(0, group, { ctermfg = color, bold = group == "Statement" })
end
-- Rex's extended palette (16-255) also follows the theme: 234-236 = greys just above the background, 18 = background tinted blue.
-- Replaces the white (reverse), bright ANSI or truecolor-only backgrounds the default colorscheme uses in 16-color mode;
-- codediff takes its added-line color from DiffAdd. 17/19 = blue tints, 22 = green tint.
for group, bg in pairs({
	CursorLine = 235, Visual = 18, Pmenu = 236, PmenuSel = 18, StatusLine = 236, StatusLineNC = 234,
	DiffAdd = 22, DiffChange = 17, DiffText = 19, MatchParen = 239, Folded = 234,
}) do
	vim.api.nvim_set_hl(0, group, { ctermbg = bg })
end
vim.opt.signcolumn = "yes"
vim.opt.showmatch = true
vim.opt.matchtime = 2
vim.opt.cmdheight = 0
vim.opt.completeopt = "menuone,noinsert,noselect"
vim.opt.pumheight = 10
vim.opt.winborder = "rounded"
vim.opt.laststatus = 3
vim.opt.fillchars:append("diff:╱")

vim.opt.writebackup = false
vim.opt.swapfile = false
vim.opt.undofile = true
vim.opt.undodir = vim.fn.expand("~/.cache/nvim/undodir")
vim.opt.updatetime = 300
vim.opt.timeoutlen = 500
vim.opt.ttimeoutlen = 0

vim.opt.iskeyword:append("-")
vim.opt.path:append("**")
vim.opt.mouse = ""
vim.opt.clipboard:append("unnamedplus")
vim.opt.guicursor =
	"n-v-c:block,i-ci-ve:ver25,r-cr:hor20,o:hor50,a:blinkwait700-blinkoff400-blinkon250-Cursor/lCursor,sm:block-blinkwait175-blinkoff150-blinkon175"

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevel = 99

vim.opt.splitbelow = true
vim.opt.splitright = true

-- Command-line completion: pops up while typing (autocmd below), fuzzy, recent buffers first
vim.opt.wildmode = "noselect:lastused,full"
vim.opt.wildoptions = "pum,fuzzy"
vim.opt.wildignore:append({ "*/node_modules/*", "*.o", "*.obj", "*.pyc", "*.class", "*.jar" })

-- :find lists files from ripgrep (respects .gitignore), fuzzy-matched, cached per command line
local files_cache = {}
function _G.FindFiles(arg)
	if #files_cache == 0 then
		files_cache = vim.fn.systemlist({ "rg", "--files", "--hidden", "-g", "!.git" })
	end
	return arg == "" and files_cache or vim.fn.matchfuzzy(files_cache, arg)
end
vim.opt.findfunc = "v:lua.FindFiles"

-- :grep respects .gitignore (the default "-uu" also searches node_modules and vendor)
vim.opt.grepprg = "rg --vimgrep --smart-case"

-- :Grep searches the text literally and skips the shell, so -> $ ( % # | need no quoting
vim.api.nvim_create_user_command("Grep", function(o)
	local cmd = vim.list_extend(vim.split(vim.o.grepprg, " "), { "--fixed-strings", "--", o.args })
	vim.fn.setqflist({}, " ", { lines = vim.fn.systemlist(cmd), efm = vim.o.grepformat, title = "Grep " .. o.args })
	vim.cmd("cwindow")
end, { nargs = 1 })

-- Floating cmdline and messages
require("vim._core.ui2").enable()
vim.opt.messagesopt = "hit-enter,history:500,progress:c,timeout:5000"

-- 2. Keymaps ------------------------------------------------------------------

-- Tabs and windows
map("n", "te", ":tabedit<CR>")
map("n", "ss", ":split<CR>", { silent = true })
map("n", "sv", ":vsplit<CR>", { silent = true })
map("n", "sh", "<C-w>h")
map("n", "sk", "<C-w>k")
map("n", "sj", "<C-w>j")
map("n", "sl", "<C-w>l")

-- Find files, grep, buffers, current folder
map("n", ";f", ":find ", { desc = "Find files" })
map("n", ";r", ":Grep ", { desc = "Grep" })
map("n", "\\\\", ":buffer ", { desc = "List buffers" })
map("n", "sf", "<Plug>(nvim-dir-up)", { desc = "Open the current file's folder" })

-- Keep <Up>/<Down> for history while the completion menu is open
map("c", "<Up>", function()
	return vim.fn.wildmenumode() == 1 and "<C-e><Up>" or "<Up>"
end, { expr = true })
map("c", "<Down>", function()
	return vim.fn.wildmenumode() == 1 and "<C-e><Down>" or "<Down>"
end, { expr = true })

-- LSP: the built-in grr / gri / grn / gra / grt / gO / K, plus grd
map("n", "grd", vim.lsp.buf.definition, { desc = "vim.lsp.buf.definition()" })

-- Copy context for agents
map("n", "<leader>yf", function()
	local path = vim.fn.expand("%:.") .. "#L" .. vim.fn.line(".")
	vim.fn.setreg("+", path)
	vim.notify("Yanked: " .. path)
end, { desc = "Yank relative path with line number" })

map("n", "<leader>yp", function()
	local path = vim.fn.expand("%:p") .. "#L" .. vim.fn.line(".")
	vim.fn.setreg("+", path)
	vim.notify("Yanked: " .. path)
end, { desc = "Yank absolute path with line number" })

map("x", "<leader>cc", function()
	local file = vim.api.nvim_buf_get_name(0)
	if file == "" then
		vim.notify("Buffer has no file name", vim.log.levels.WARN)
		return
	end
	local first, last = vim.fn.line("v"), vim.fn.line(".")
	if first > last then
		first, last = last, first
	end
	local root = vim.fs.root(0, { ".git", "lua", "package.json", "Makefile", "Cargo.toml", "go.mod", "pyproject.toml" })
		or vim.uv.cwd()
	local lang = ({ typescriptreact = "tsx", javascriptreact = "jsx", typescript = "ts", javascript = "js" })[vim.bo.filetype]
		or vim.bo.filetype
	local lines = vim.api.nvim_buf_get_lines(0, first - 1, last, false)
	local text = ("```%s filename=\"%s\" line=%d\n%s\n```"):format(
		lang,
		vim.fs.relpath(root, file) or file,
		first,
		table.concat(lines, "\n")
	)
	vim.fn.setreg("+", text)
	vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
	vim.notify("Copied " .. #lines .. " lines as codeblock")
end, { desc = "Copy selection as a Markdown code block" })

-- 3. Autocmds -----------------------------------------------------------------

-- Command-line completion pops up while typing (:find, :buffer, ...)
autocmd("CmdlineChanged", {
	pattern = ":",
	callback = function()
		vim.fn.wildtrigger()
	end,
})

-- Re-list files for :find on every new command line
autocmd("CmdlineEnter", {
	pattern = ":",
	callback = function()
		files_cache = {}
	end,
})

-- Show :grep results in the quickfix window
autocmd("QuickFixCmdPost", { pattern = "grep", command = "cwindow" })

-- Reload buffers when files change on disk (e.g. edited by an agent)
autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
	callback = function()
		if vim.o.buftype ~= "nofile" then
			vim.cmd.checktime()
		end
	end,
})

-- Directory listings: "-" and "h" open the parent (dir skips its own "-" since sf maps the same <Plug>)
autocmd("FileType", {
	pattern = "directory",
	callback = function(ev)
		map("n", "-", "<Plug>(nvim-dir-up)", { buffer = ev.buf })
		map("n", "h", "<Plug>(nvim-dir-up)", { buffer = ev.buf })
	end,
})

-- Follow the file's own indent: tabs, or the most common indent step (2 / 4 / 8 spaces)
autocmd("BufReadPost", {
	callback = function(ev)
		if vim.bo[ev.buf].buftype ~= "" then
			return
		end
		local tabs, spaces, prev, steps = 0, 0, 0, {}
		for _, line in ipairs(vim.api.nvim_buf_get_lines(ev.buf, 0, 500, false)) do
			local ws, ch = line:match("^([ \t]*)(%S)")
			if ch and ch ~= "*" then -- skip blank lines and the " * " lines of block comments
				if ws:find("^\t") then
					tabs = tabs + 1
				else
					spaces = spaces + (#ws > 0 and 1 or 0)
					local step = #ws - prev
					if step == 2 or step == 4 or step == 8 then
						steps[step] = (steps[step] or 0) + 1
					end
					prev = #ws
				end
			end
		end
		if tabs > spaces then
			vim.bo[ev.buf].expandtab = false
			vim.bo[ev.buf].shiftwidth = 0
			vim.bo[ev.buf].softtabstop = 0
			return
		end
		local sw, n = nil, 0
		for _, w in ipairs({ 2, 4, 8 }) do
			if (steps[w] or 0) > n then
				sw, n = w, steps[w]
			end
		end
		if sw then
			vim.bo[ev.buf].expandtab = true
			vim.bo[ev.buf].shiftwidth = sw
			vim.bo[ev.buf].softtabstop = sw
		end
	end,
})

autocmd("TextYankPost", {
	callback = function()
		vim.hl.hl_op()
	end,
})

-- Cursorline only in the active window
autocmd({ "VimEnter", "WinEnter", "BufWinEnter" }, { command = "setlocal cursorline" })
autocmd("WinLeave", { command = "setlocal nocursorline" })

-- 4. Plugins ------------------------------------------------------------------

local gh = function(repo)
	return "https://github.com/" .. repo
end

vim.pack.add({
	gh("nvim-mini/mini.icons"),
	gh("esmuellert/codediff.nvim"),
	gh("nvim-treesitter/nvim-treesitter"),
	gh("mks-h/treesitter-autoinstall.nvim"),
	gh("lewis6991/gitsigns.nvim"),
	gh("linrongbin16/gitlinker.nvim"),
	gh("neovim/nvim-lspconfig"),
	gh("mason-org/mason.nvim"),
})

require("mini.icons").setup()
require("mini.icons").mock_nvim_web_devicons()

require("codediff").setup({
	explorer = {
		width = 50,
		auto_open_on_cursor = true,
		view_mode = "tree",
		line_stats = { enabled = true },
	},
	diff = {
		compact = true,
		compact_context_lines = 8,
		compact_sync_folds = true, -- open/close folds in both panes together
	},
})

-- Treesitter: parsers install on first use; indent from treesitter when a parser exists
require("treesitter-autoinstall").setup()
autocmd("FileType", {
	callback = function(ev)
		local lang = vim.treesitter.language.get_lang(ev.match)
		if lang and vim.treesitter.language.add(lang) then
			vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})
autocmd("PackChanged", {
	callback = function(ev)
		if ev.data.spec.name == "nvim-treesitter" and ev.data.kind ~= "delete" then
			vim.cmd("TSUpdate")
		end
	end,
})

require("gitsigns").setup()
require("gitlinker").setup()
require("mason").setup()

-- Git review keymaps
local gs = require("gitsigns")
map("n", "<leader>gb", gs.blame_line, { desc = "Blame current line" })
map("n", "<leader>gB", gs.blame, { desc = "Blame buffer" })
map("n", "<leader>gl", gs.toggle_current_line_blame, { desc = "Toggle current line blame" })
map("n", "<leader>go", function()
	local async = require("gitsigns.async")
	local cache = require("gitsigns.cache").cache
	async.run(function()
		local bufnr = vim.api.nvim_get_current_buf()
		local lnum = vim.api.nvim_win_get_cursor(0)[1]
		local bcache = cache[bufnr]
		if not bcache then
			return
		end
		bcache:get_blame(lnum)
		local blame = bcache.blame
		if not blame or not blame.entries or not blame.entries[lnum] then
			return
		end
		local info = blame.entries[lnum]
		local sha = info.commit.sha
		if tonumber("0x" .. sha:sub(1, 8)) == 0 then -- all zeros: not committed
			vim.notify("Line not committed yet", vim.log.levels.WARN)
			return
		end
		vim.cmd.tabnew()
		require("gitsigns.actions.diffthis").show(bufnr, sha, info.filename)
		async.schedule()
		pcall(vim.api.nvim_win_set_cursor, 0, { info.orig_lnum or lnum, 0 })
	end)
end, { desc = "Open file from blamed commit" })

map("n", "<leader>dv", "<cmd>CodeDiff<cr>", { desc = "Toggle CodeDiff" })
map("n", "<leader>dh", "<cmd>CodeDiff history %<cr>", { desc = "File history (current file)" })
map("n", "<leader>dH", "<cmd>CodeDiff history<cr>", { desc = "File history (repo)" })

-- 5. LSP ----------------------------------------------------------------------

vim.lsp.enable({ "intelephense" })

-- 6. Diagnostics ----------------------------------------------------------------

vim.diagnostic.config({
	underline = true,
	update_in_insert = false,
	virtual_text = false,
	virtual_lines = { current_line = true },
	severity_sort = true,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = " ",
			[vim.diagnostic.severity.WARN] = " ",
			[vim.diagnostic.severity.HINT] = " ",
			[vim.diagnostic.severity.INFO] = " ",
		},
	},
})
