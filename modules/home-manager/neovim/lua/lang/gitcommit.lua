-- Split over-long body lines of commit messages. Never joins lines, so trailers
-- and bullet lists are preserved; the subject (line 1) and # comments are skipped.
local function wrap(line, tw)
	if #line <= tw then
		return { line }
	end
	local prefix = line:match("^%s*[-*]%s+") or line:match("^%s*")
	local hang = string.rep(" ", #prefix)
	local out, cur, empty = {}, prefix, true
	for word in line:sub(#prefix + 1):gmatch("%S+") do
		if not empty and #cur + 1 + #word > tw then
			table.insert(out, cur)
			cur = hang .. word
		else
			cur = empty and (cur .. word) or (cur .. " " .. word)
		end
		empty = false
	end
	table.insert(out, cur)
	return out
end

return {
	{
		"stevearc/conform.nvim",
		opts = {
			formatters_by_ft = {
				gitcommit = { "commit_wrap" },
				jjdescription = { "commit_wrap" },
			},
			formatters = {
				commit_wrap = {
					format = function(_, ctx, lines, callback)
						local tw = vim.bo[ctx.buf].textwidth
						if tw == 0 then
							tw = 72
						end
						local result = {}
						for i, line in ipairs(lines) do
							if i == 1 or line:match("^#") then
								table.insert(result, line)
							else
								vim.list_extend(result, wrap(line, tw))
							end
						end
						callback(nil, result)
					end,
				},
			},
		},
	},
}
