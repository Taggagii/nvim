return {
	"mfussenegger/nvim-dap",
	config = function()
		local dap = require("dap")

		dap.adapters["pwa-node"] = function(callback)
			local command = vim.fn.exepath("js-debug-adapter")
			if command == "" then
				vim.notify("JavaScript debug adapter is missing. Run :MasonInstall js-debug-adapter", vim.log.levels.ERROR)
				return
			end

			local host = "127.0.0.1"
			callback({
				type = "server",
				host = host,
				port = "${port}",
				executable = {
					command = command,
					args = { "${port}", host },
				},
			})
		end

		for _, language in ipairs({ "typescript", "typescriptreact", "javascript", "javascriptreact" }) do
			dap.configurations[language] = {
				{
					type = "pwa-node",
					request = "attach",
					name = "Attach debugger to existing node process",
					address = "127.0.0.1",
					port = function()
						local pid = require("dap.utils").pick_process({ filter = "node" })
						if pid == dap.ABORT then
							return dap.ABORT
						end
						if vim.fn.executable("lsof") == 0 or vim.fn.executable("curl") == 0 then
							vim.notify("Node process attach requires lsof and curl", vim.log.levels.ERROR)
							return dap.ABORT
						end
						local listeners = vim.system({
							"lsof", "-nP", "-a", "-p", tostring(pid), "-iTCP", "-sTCP:LISTEN", "-Fn",
						}, { text = true }):wait(2000)
						for port in listeners.stdout:gmatch("\nn[^\n]+:(%d+)\n") do
							local result = vim.system({
								"curl", "--noproxy", "*", "-fsS", "--max-time", "1",
								"http://127.0.0.1:" .. port .. "/json/version",
							}, { text = true }):wait(1500)
							if result.code == 0 and result.stdout:match('"Browser"%s*:%s*"node%.js/') then
								return tonumber(port)
							end
						end
						vim.notify("No local Node inspector found for PID " .. pid .. ". Start Node with --inspect.", vim.log.levels.ERROR)
						return dap.ABORT
					end,
					sourceMaps = true,
					cwd = "${workspaceFolder}",
					resolveSourceMapLocations = {
						"${workspaceFolder}/**",
						"!**/node_modules/**",
					},
					outFiles = {
						"${workspaceFolder}/**",
						"!**/node_modules/**",
					},
					skipFiles = { "**/node_modules/**" },
				},
				{
					type = "pwa-node",
					request = "launch",
					name = "Launch file",
					program = "${file}",
					cwd = "${workspaceFolder}",
					runtimeExecutable = "node",
				},
			}
		end
	end,
}
