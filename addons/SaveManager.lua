--[[
    LinoriaLib addon by violin-suzutsuki, adjusted for the Obsidian compatibility layer.

MIT License

Copyright (c) 2021 violin-suzutsuki

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

local CanUseFiles = isfile ~= nil and writefile ~= nil and readfile ~= nil
local isfile = isfile or function() return false end
local isfolder = isfolder or function() return true end
local makefolder = makefolder or function() end
local listfiles = listfiles or function() return {} end
local readfile = readfile or function() return '' end
local writefile = writefile or function() end
local delfile = delfile or function() end

local httpService = game:GetService('HttpService')

local SaveManager = {} do
	SaveManager.Folder = 'LinoriaLibSettings'
	SaveManager.Ignore = {}
	SaveManager.Parser = {
		Toggle = {
			Save = function(idx, object) 
				return { type = 'Toggle', idx = idx, value = object.Value } 
			end,
			Load = function(idx, data)
				if Toggles[idx] then 
					Toggles[idx]:SetValue(data.value)
				end
			end,
		},
		Slider = {
			Save = function(idx, object)
				return { type = 'Slider', idx = idx, value = tostring(object.Value) }
			end,
			Load = function(idx, data)
				if Options[idx] then 
					Options[idx]:SetValue(data.value)
				end
			end,
		},
		Dropdown = {
			Save = function(idx, object)
				local value = object.Value
				if object.SpecialType then
					if object.Multi then
						local names = {}
						for item, state in next, value do names[tostring(item)] = state end
						value = names
					elseif value then
						value = tostring(value)
					end
				end
				return { type = 'Dropdown', idx = idx, value = value, mutli = object.Multi }
			end,
			Load = function(idx, data)
				if Options[idx] then 
					Options[idx]:SetValue(data.value)
				end
			end,
		},
		ColorPicker = {
			Save = function(idx, object)
				return { type = 'ColorPicker', idx = idx, value = object.Value:ToHex(), transparency = object.Transparency }
			end,
			Load = function(idx, data)
				if Options[idx] then 
					Options[idx]:SetValueRGB(Color3.fromHex(data.value), data.transparency)
				end
			end,
		},
		KeyPicker = {
			Save = function(idx, object)
				return { type = 'KeyPicker', idx = idx, mode = object.Mode, key = object.Value, modifiers = object.Modifiers }
			end,
			Load = function(idx, data)
				if Options[idx] then 
					Options[idx]:SetValue({ data.key, data.mode, data.modifiers })
				end
			end,
		},

		Input = {
			Save = function(idx, object)
				return { type = 'Input', idx = idx, text = object.Value }
			end,
			Load = function(idx, data)
				if Options[idx] and type(data.text) == 'string' then
					Options[idx]:SetValue(data.text)
				end
			end,
		},
	}

	function SaveManager:SetIgnoreIndexes(list)
		for _, key in next, list do
			self.Ignore[key] = true
		end
	end

	function SaveManager:SettingsPath()
		return self.Folder .. '/settings' .. (self.SubFolder and ('/' .. self.SubFolder) or '')
	end

	function SaveManager:SetSubFolder(folder)
		self.SubFolder = folder ~= '' and folder or nil
		self:BuildFolderTree()
	end

	function SaveManager:SaveAutoloadConfig(name)
		if not CanUseFiles then return false, 'this executor cannot write files' end
		writefile(self:SettingsPath() .. '/autoload.txt', name)
		return true
	end

	function SaveManager:DeleteAutoLoadConfig()
		delfile(self:SettingsPath() .. '/autoload.txt')
		return true
	end

	function SaveManager:Delete(name)
		if not name then return false, 'no config file is selected' end
		delfile(self:SettingsPath() .. '/' .. name .. '.json')
		return true
	end

	function SaveManager:SetFolder(folder)
		self.Folder = folder;
		self:BuildFolderTree()
	end

	function SaveManager:Save(name)
		if not CanUseFiles then return false, 'this executor cannot write files' end
		if (not name) then
			return false, 'no config file is selected'
		end

		local fullPath = self:SettingsPath() .. '/' .. name .. '.json'

		local data = {
			objects = {}
		}

		for idx, toggle in next, Toggles do
			if self.Ignore[idx] then continue end

			table.insert(data.objects, self.Parser[toggle.Type].Save(idx, toggle))
		end

		for idx, option in next, Options do
			if not self.Parser[option.Type] then continue end
			if self.Ignore[idx] then continue end

			table.insert(data.objects, self.Parser[option.Type].Save(idx, option))
		end	

		local success, encoded = pcall(httpService.JSONEncode, httpService, data)
		if not success then
			return false, 'failed to encode data'
		end

		writefile(fullPath, encoded)
		return true
	end

	function SaveManager:Load(name)
		if (not name) then
			return false, 'no config file is selected'
		end
		
		local file = self:SettingsPath() .. '/' .. name .. '.json'
		if not isfile(file) then return false, 'invalid file' end

		local success, decoded = pcall(httpService.JSONDecode, httpService, readfile(file))
		if not success then return false, 'decode error' end

		for _, option in next, decoded.objects do
			if self.Parser[option.type] then
				task.spawn(function() self.Parser[option.type].Load(option.idx, option) end) -- task.spawn() so the config loading wont get stuck.
			end
		end

		return true
	end

	function SaveManager:IgnoreThemeSettings()
		self:SetIgnoreIndexes({ 
			"BackgroundColor", "MainColor", "AccentColor", "OutlineColor", "FontColor", -- themes
			"ThemeManager_ThemeList", 'ThemeManager_CustomThemeList', 'ThemeManager_CustomThemeName', -- themes
		})
	end

	function SaveManager:BuildFolderTree()
		local paths = {
			self.Folder,
			self.Folder .. '/themes',
			self.Folder .. '/settings',
			self:SettingsPath()
		}

		for i = 1, #paths do
			local str = paths[i]
			if not isfolder(str) then
				makefolder(str)
			end
		end
	end

	function SaveManager:RefreshConfigList()
		local list = listfiles(self:SettingsPath())

		local out = {}
		for i = 1, #list do
			local file = list[i]
			if file:sub(-5) == '.json' then
				-- i hate this but it has to be done ...

				local pos = file:find('.json', 1, true)
				local start = pos

				local char = file:sub(pos, pos)
				while char ~= '/' and char ~= '\\' and char ~= '' do
					pos = pos - 1
					char = file:sub(pos, pos)
				end

				if char == '/' or char == '\\' then
					table.insert(out, file:sub(pos + 1, start - 1))
				end
			end
		end
		
		return out
	end

	function SaveManager:SetLibrary(library)
		self.Library = library
	end

	function SaveManager:LoadAutoloadConfig()
		if isfile(self:SettingsPath() .. '/autoload.txt') then
			local name = readfile(self:SettingsPath() .. '/autoload.txt')

			local success, err = self:Load(name)
			if not success then
				return self.Library:Notify('Failed to load autoload config: ' .. err)
			end

			self.Library:Notify(string.format('Auto loaded config %q', name))
		end
	end


	function SaveManager:BuildConfigSection(tab)
		assert(self.Library, 'Must set SaveManager.Library')

		local section = tab:AddRightGroupbox('Configuration')

		section:AddInput('SaveManager_ConfigName',    { Text = 'Config name' })
		section:AddDropdown('SaveManager_ConfigList', { Text = 'Config list', Values = self:RefreshConfigList(), AllowNull = true })

		section:AddDivider()

		section:AddButton('Create config', function()
			local name = Options.SaveManager_ConfigName.Value

			if name:gsub(' ', '') == '' then 
				return self.Library:Notify('Invalid config name (empty)', 2)
			end

			local success, err = self:Save(name)
			if not success then
				return self.Library:Notify('Failed to save config: ' .. err)
			end

			self.Library:Notify(string.format('Created config %q', name))

			Options.SaveManager_ConfigList:SetValues(self:RefreshConfigList())
			Options.SaveManager_ConfigList:SetValue(nil)
		end):AddButton('Load config', function()
			local name = Options.SaveManager_ConfigList.Value

			local success, err = self:Load(name)
			if not success then
				return self.Library:Notify('Failed to load config: ' .. err)
			end

			self.Library:Notify(string.format('Loaded config %q', name))
		end)

		section:AddButton('Overwrite config', function()
			local name = Options.SaveManager_ConfigList.Value

			local success, err = self:Save(name)
			if not success then
				return self.Library:Notify('Failed to overwrite config: ' .. err)
			end

			self.Library:Notify(string.format('Overwrote config %q', name))
		end)

		section:AddButton('Refresh list', function()
			Options.SaveManager_ConfigList:SetValues(self:RefreshConfigList())
			Options.SaveManager_ConfigList:SetValue(nil)
		end)

		section:AddButton('Set as autoload', function()
			local name = Options.SaveManager_ConfigList.Value
			if not name then return self.Library:Notify('No config file is selected') end
			writefile(self:SettingsPath() .. '/autoload.txt', name)
			SaveManager.AutoloadLabel:SetText('Current autoload config: ' .. name)
			self.Library:Notify(string.format('Set %q to auto load', name))
		end)

		SaveManager.AutoloadLabel = section:AddLabel('Current autoload config: none', true)

		if isfile(self:SettingsPath() .. '/autoload.txt') then
			local name = readfile(self:SettingsPath() .. '/autoload.txt')
			SaveManager.AutoloadLabel:SetText('Current autoload config: ' .. name)
		end

		SaveManager:SetIgnoreIndexes({ 'SaveManager_ConfigList', 'SaveManager_ConfigName' })
	end

	SaveManager:BuildFolderTree()
end

do
	local http = game:GetService('HttpService')

	function SaveManager:SaveJSON(name)
		local data = { name = name or '', objects = {} }

		for _, list in next, { Toggles, Options } do
			for idx, object in next, list do
				if self.Parser[object.Type] and not self.Ignore[idx] then
					table.insert(data.objects, self.Parser[object.Type].Save(idx, object))
				end
			end
		end

		local success, encoded = pcall(http.JSONEncode, http, data)
		if not success then return '', false, 'failed to encode data' end

		return encoded, true
	end

	function SaveManager:LoadJSON(content)
		local success, decoded = pcall(http.JSONDecode, http, content or '')
		if not success or type(decoded) ~= 'table' or type(decoded.objects) ~= 'table' then return false, 'decode error' end

		local objects = decoded.objects

		if self.UseLoadingOrder and self.LoadingOrder then
			local function rank(object) return table.find(self.LoadingOrder, object.type) or math.huge end
			table.sort(objects, function(a, b) return rank(a) < rank(b) end)
		end

		for _, option in next, objects do
			if self.Parser[option.type] and not self.Ignore[option.idx] then
				task.spawn(self.Parser[option.type].Load, option.idx, option)
			end
		end

		return true
	end

	function SaveManager:Load(name)
		if not name then return false, 'no config file is selected' end

		local file = self:SettingsPath() .. '/' .. name .. '.json'
		if not isfile(file) then return false, 'invalid file' end

		return self:LoadJSON(readfile(file))
	end

	function SaveManager:SetLoadingOrder(enabled, order)
		self.UseLoadingOrder = enabled == true
		self.LoadingOrder = type(order) == 'table' and order or self.LoadingOrder
	end

	function SaveManager:GetAutoloadConfig()
		local path = self:SettingsPath() .. '/autoload.txt'
		if not isfile(path) then return 'none', false, 'no autoload config is set' end
		return readfile(path), true
	end

	function SaveManager:GetPaths()
		return { self.Folder, self.Folder .. '/themes', self.Folder .. '/settings', self:SettingsPath() }
	end

	function SaveManager:CheckFolderTree() self:BuildFolderTree() end
	function SaveManager:CheckSubFolder() self:BuildFolderTree() end
end

return SaveManager
