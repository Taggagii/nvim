return {
	'rcarriga/nvim-dap-ui',
	event = 'VeryLazy',
	dependencies = {"mfussenegger/nvim-dap", "nvim-neotest/nvim-nio"},
	config = function() 
		local dap = require('dap')
		local dapui = require('dapui')
		dapui.setup()

		local controls = {
			{ 'r', 'Continue', dap.continue },
			{ 'o', 'Step over', dap.step_over },
			{ 'i', 'Step into', dap.step_into },
			{ 'O', 'Step out', dap.step_out },
			{ 'b', 'Breakpoint', dap.toggle_breakpoint },
		}
		local labels = {}
		for _, control in ipairs(controls) do
			labels[#labels + 1] = control[1] .. ': ' .. control[2]
		end
		local legend = ' Debug | ' .. table.concat(labels, '  ')
		local group = vim.api.nvim_create_augroup('DapSourceControls', { clear = true })
		local buffers, windows = {}, {}

		local function restore_winbar(win)
			if windows[win] ~= nil then
				if vim.api.nvim_win_is_valid(win) and vim.wo[win].winbar == legend then
					vim.wo[win].winbar = windows[win]
				end
				windows[win] = nil
			end
		end

		local function show_controls(win)
			local buf = vim.api.nvim_win_get_buf(win)
			if vim.bo[buf].buftype ~= '' or vim.api.nvim_win_get_config(win).relative ~= '' then
				restore_winbar(win)
				return
			end
			if not buffers[buf] then
				vim.api.nvim_buf_call(buf, function()
					local previous = {}
					buffers[buf] = previous
					for _, control in ipairs(controls) do
						local key, label, action = unpack(control)
						previous[key] = vim.fn.maparg(key, 'n', false, true)
						vim.keymap.set('n', key, action, { buffer = buf, desc = label })
					end
				end)
			end
			if windows[win] == nil then
				local winbar = vim.wo[win].winbar
				windows[win] = winbar == legend and vim.go.winbar or winbar
			end
			vim.wo[win].winbar = legend
		end

		local function refresh_controls()
			for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
				show_controls(win)
			end
		end

		dap.listeners.after.event_initialized['dapui_config'] = function(session)
			dapui.open()
			vim.api.nvim_clear_autocmds({ group = group })
			vim.api.nvim_create_autocmd({ 'BufEnter', 'WinEnter', 'BufWinEnter' }, {
				group = group,
				callback = refresh_controls,
			})
			refresh_controls()
			session.on_close['dapui_config'] = vim.schedule_wrap(function()
				if next(dap.sessions()) then
					return
				end
				vim.api.nvim_clear_autocmds({ group = group })
				for win in pairs(windows) do
					restore_winbar(win)
				end
				for buf, previous in pairs(buffers) do
					if vim.api.nvim_buf_is_valid(buf) then
						vim.api.nvim_buf_call(buf, function()
							for _, control in ipairs(controls) do
								local key, _, action = unpack(control)
								if vim.fn.maparg(key, 'n', false, true).callback == action then
									vim.keymap.del('n', key, { buffer = buf })
									if previous[key].buffer == 1 then
										vim.fn.mapset(previous[key])
									end
								end
							end
						end)
					end
				end
				buffers = {}
				dapui.close()
			end)
		end
	end
}

