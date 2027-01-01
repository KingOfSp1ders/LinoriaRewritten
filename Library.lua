--[[
    Obsidian compatibility layer made by Claude ;]
]]

--[[
    LinoriaLib by violin-suzutsuki, with an Obsidian compatibility layer added.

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

local InputService = game:GetService('UserInputService');
local TextService = game:GetService('TextService');
local CoreGui = game:GetService('CoreGui');
local Teams = game:GetService('Teams');
local Players = game:GetService('Players');
local RunService = game:GetService('RunService')
local TweenService = game:GetService('TweenService');
local RenderStepped = RunService.RenderStepped;
local LocalPlayer = Players.LocalPlayer;
local TouchInput;
local RealMouse = LocalPlayer:GetMouse();
local Mouse = setmetatable({}, {
    __index = function(_, Key)
        if TouchInput then
            if Key == 'X' then return TouchInput.Position.X end
            if Key == 'Y' then return TouchInput.Position.Y end
        end

        return RealMouse[Key]
    end
});

local ProtectGui = protectgui or (syn and syn.protect_gui) or (function() end);

local ScreenGui = Instance.new('ScreenGui');
ProtectGui(ScreenGui);

ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global;
ScreenGui.Parent = CoreGui;

local Toggles = {};
local Options = {};

getgenv().Toggles = Toggles;
getgenv().Options = Options;

local Library = {
    Registry = {};
    RegistryMap = {};

    HudRegistry = {};

    FontColor = Color3.fromRGB(255, 255, 255);
    MainColor = Color3.fromRGB(28, 28, 28);
    BackgroundColor = Color3.fromRGB(20, 20, 20);
    AccentColor = Color3.fromRGB(0, 85, 255);
    OutlineColor = Color3.fromRGB(50, 50, 50);
    RiskColor = Color3.fromRGB(255, 50, 50),

    Black = Color3.new(0, 0, 0);
    Font = Enum.Font.Code,

    OpenedFrames = {};
    DependencyBoxes = {};

    Signals = {};
    ScreenGui = ScreenGui;
};

function Library:IsClick(Input)
    if Input.UserInputType == Enum.UserInputType.Touch then
        TouchInput = Input
        return true
    end

    if Input.UserInputType == Enum.UserInputType.MouseButton1 then
        TouchInput = nil
        return true
    end

    return false
end

function Library:IsHeld()
    if TouchInput then
        return TouchInput.UserInputState ~= Enum.UserInputState.End and TouchInput.UserInputState ~= Enum.UserInputState.Cancel
    end

    return InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local RainbowStep = 0
local Hue = 0

table.insert(Library.Signals, RenderStepped:Connect(function(Delta)
    RainbowStep = RainbowStep + Delta

    if RainbowStep >= (1 / 60) then
        RainbowStep = 0

        Hue = Hue + (1 / 400);

        if Hue > 1 then
            Hue = 0;
        end;

        Library.CurrentRainbowHue = Hue;
        Library.CurrentRainbowColor = Color3.fromHSV(Hue, 0.8, 1);
    end
end))

local function GetPlayersString()
    local PlayerList = Players:GetPlayers();

    for i = 1, #PlayerList do
        PlayerList[i] = PlayerList[i].Name;
    end;

    table.sort(PlayerList, function(str1, str2) return str1 < str2 end);

    return PlayerList;
end;

local function GetTeamsString()
    local TeamList = Teams:GetTeams();

    for i = 1, #TeamList do
        TeamList[i] = TeamList[i].Name;
    end;

    table.sort(TeamList, function(str1, str2) return str1 < str2 end);
    
    return TeamList;
end;

function Library:SafeCallback(f, ...)
    if (not f) then
        return;
    end;

    if not Library.NotifyOnError then
        return f(...);
    end;

    local success, event = pcall(f, ...);

    if not success then
        local _, i = event:find(":%d+: ");

        if not i then
            return Library:Notify(event);
        end;

        return Library:Notify(event:sub(i + 1), 3);
    end;
end;

function Library:AttemptSave()
    if Library.SaveManager then
        Library.SaveManager:Save();
    end;
end;

function Library:Create(Class, Properties)
    local _Instance = Class;

    if type(Class) == 'string' then
        _Instance = Instance.new(Class);
    end;

    for Property, Value in next, Properties do
        _Instance[Property] = Value;
    end;

    return _Instance;
end;

function Library:ApplyTextStroke(Inst)
    Inst.TextStrokeTransparency = 1;

    Library:Create('UIStroke', {
        Color = Color3.new(0, 0, 0);
        Thickness = 1;
        LineJoinMode = Enum.LineJoinMode.Miter;
        Parent = Inst;
    });
end;

function Library:CreateLabel(Properties, IsHud)
    local _Instance = Library:Create('TextLabel', {
        BackgroundTransparency = 1;
        Font = Library.Font;
        TextColor3 = Library.FontColor;
        TextSize = 16;
        TextStrokeTransparency = 0;
    });

    Library:ApplyTextStroke(_Instance);

    Library:AddToRegistry(_Instance, {
        TextColor3 = 'FontColor';
    }, IsHud);

    return Library:Create(_Instance, Properties);
end;

function Library:MakeDraggable(Instance, Cutoff)
    Instance.Active = true;

    Instance.InputBegan:Connect(function(Input)
        if Library:IsClick(Input) then
            local ObjPos = Vector2.new(
                Mouse.X - Instance.AbsolutePosition.X,
                Mouse.Y - Instance.AbsolutePosition.Y
            );

            if ObjPos.Y > (Cutoff or 40) then
                return;
            end;

            while Library:IsHeld() do
                Instance.Position = UDim2.new(
                    0,
                    Mouse.X - ObjPos.X + (Instance.AbsoluteSize.X * Instance.AnchorPoint.X),
                    0,
                    Mouse.Y - ObjPos.Y + (Instance.AbsoluteSize.Y * Instance.AnchorPoint.Y)
                );

                RenderStepped:Wait();
            end;
        end;
    end)
end;

function Library:AddToolTip(InfoStr, HoverInstance)
    local X, Y = Library:GetTextBounds(InfoStr, Library.Font, 14);
    local Tooltip = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,

        Size = UDim2.fromOffset(X + 5, Y + 4),
        ZIndex = 100,
        Parent = Library.ScreenGui,

        Visible = false,
    })

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(3, 1),
        Size = UDim2.fromOffset(X, Y);
        TextSize = 14;
        Text = InfoStr,
        TextColor3 = Library.FontColor,
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = Tooltip.ZIndex + 1,

        Parent = Tooltip;
    });

    Library:AddToRegistry(Tooltip, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    });

    Library:AddToRegistry(Label, {
        TextColor3 = 'FontColor',
    });

    local IsHovering = false

    HoverInstance.MouseEnter:Connect(function()
        if Library:MouseIsOverOpenedFrame() then
            return
        end

        IsHovering = true

        Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        Tooltip.Visible = true

        while IsHovering do
            RunService.Heartbeat:Wait()
            Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        end
    end)

    HoverInstance.MouseLeave:Connect(function()
        IsHovering = false
        Tooltip.Visible = false
    end)
end

function Library:OnHighlight(HighlightInstance, Instance, Properties, PropertiesDefault)
    HighlightInstance.MouseEnter:Connect(function()
        local Reg = Library.RegistryMap[Instance];

        for Property, ColorIdx in next, Properties do
            Instance[Property] = Library[ColorIdx] or ColorIdx;

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx;
            end;
        end;
    end)

    HighlightInstance.MouseLeave:Connect(function()
        local Reg = Library.RegistryMap[Instance];

        for Property, ColorIdx in next, PropertiesDefault do
            Instance[Property] = Library[ColorIdx] or ColorIdx;

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx;
            end;
        end;
    end)
end;

function Library:MouseIsOverOpenedFrame()
    for Frame, _ in next, Library.OpenedFrames do
        local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize;

        if Mouse.X >= AbsPos.X and Mouse.X <= AbsPos.X + AbsSize.X
            and Mouse.Y >= AbsPos.Y and Mouse.Y <= AbsPos.Y + AbsSize.Y then

            return true;
        end;
    end;
end;

function Library:IsMouseOverFrame(Frame)
    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize;

    if Mouse.X >= AbsPos.X and Mouse.X <= AbsPos.X + AbsSize.X
        and Mouse.Y >= AbsPos.Y and Mouse.Y <= AbsPos.Y + AbsSize.Y then

        return true;
    end;
end;

function Library:UpdateDependencyBoxes()
    for _, Depbox in next, Library.DependencyBoxes do
        Depbox:Update();
    end;
end;

function Library:MapValue(Value, MinA, MaxA, MinB, MaxB)
    return (1 - ((Value - MinA) / (MaxA - MinA))) * MinB + ((Value - MinA) / (MaxA - MinA)) * MaxB;
end;

function Library:GetTextBounds(Text, Font, Size, Resolution)
    local Bounds = TextService:GetTextSize(Text, Size, Font, Resolution or Vector2.new(1920, 1080))
    return Bounds.X, Bounds.Y
end;

function Library:GetDarkerColor(Color)
    local H, S, V = Color3.toHSV(Color);
    return Color3.fromHSV(H, S, V / 1.5);
end;
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor);

function Library:AddToRegistry(Instance, Properties, IsHud)
    local Idx = #Library.Registry + 1;
    local Data = {
        Instance = Instance;
        Properties = Properties;
        Idx = Idx;
    };

    table.insert(Library.Registry, Data);
    Library.RegistryMap[Instance] = Data;

    if IsHud then
        table.insert(Library.HudRegistry, Data);
    end;
end;

function Library:RemoveFromRegistry(Instance)
    local Data = Library.RegistryMap[Instance];

    if Data then
        for Idx = #Library.Registry, 1, -1 do
            if Library.Registry[Idx] == Data then
                table.remove(Library.Registry, Idx);
            end;
        end;

        for Idx = #Library.HudRegistry, 1, -1 do
            if Library.HudRegistry[Idx] == Data then
                table.remove(Library.HudRegistry, Idx);
            end;
        end;

        Library.RegistryMap[Instance] = nil;
    end;
end;

function Library:UpdateColorsUsingRegistry()
    -- TODO: Could have an 'active' list of objects
    -- where the active list only contains Visible objects.

    -- IMPL: Could setup .Changed events on the AddToRegistry function
    -- that listens for the 'Visible' propert being changed.
    -- Visible: true => Add to active list, and call UpdateColors function
    -- Visible: false => Remove from active list.

    -- The above would be especially efficient for a rainbow menu color or live color-changing.

    for Idx, Object in next, Library.Registry do
        for Property, ColorIdx in next, Object.Properties do
            if type(ColorIdx) == 'string' then
                Object.Instance[Property] = Library[ColorIdx];
            elseif type(ColorIdx) == 'function' then
                Object.Instance[Property] = ColorIdx()
            end
        end;
    end;
end;

function Library:GiveSignal(Signal)
    -- Only used for signals not attached to library instances, as those should be cleaned up on object destruction by Roblox
    table.insert(Library.Signals, Signal)
end

function Library:Unload()
    -- Unload all of the signals
    for Idx = #Library.Signals, 1, -1 do
        local Connection = table.remove(Library.Signals, Idx)
        Connection:Disconnect()
    end

     -- Call our unload callback, maybe to undo some hooks etc
    if Library.OnUnload then
        Library.OnUnload()
    end

    ScreenGui:Destroy()
end

function Library:OnUnload(Callback)
    Library.OnUnload = Callback
end

Library:GiveSignal(ScreenGui.DescendantRemoving:Connect(function(Instance)
    if Library.RegistryMap[Instance] then
        Library:RemoveFromRegistry(Instance);
    end;
end))

local BaseAddons = {};

do
    local Funcs = {};

    function Funcs:AddColorPicker(Idx, Info)
        local ToggleLabel = self.TextLabel;
        -- local Container = self.Container;

        assert(Info.Default, 'AddColorPicker: Missing default value.');

        local ColorPicker = {
            Value = Info.Default;
            Transparency = Info.Transparency or 0;
            Type = 'ColorPicker';
            Title = type(Info.Title) == 'string' and Info.Title or 'Color picker',
            Callback = Info.Callback or function(Color) end;
        };

        function ColorPicker:SetHSVFromRGB(Color)
            local H, S, V = Color3.toHSV(Color);

            ColorPicker.Hue = H;
            ColorPicker.Sat = S;
            ColorPicker.Vib = V;
        end;

        ColorPicker:SetHSVFromRGB(ColorPicker.Value);

        local DisplayFrame = Library:Create('Frame', {
            BackgroundColor3 = ColorPicker.Value;
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(0, 28, 0, 14);
            ZIndex = 6;
            Parent = ToggleLabel;
        });

        -- Transparency image taken from https://github.com/matas3535/SplixPrivateDrawingLibrary/blob/main/Library.lua cus i'm lazy
        local CheckerFrame = Library:Create('ImageLabel', {
            BorderSizePixel = 0;
            Size = UDim2.new(0, 27, 0, 13);
            ZIndex = 5;
            Image = 'http://www.roblox.com/asset/?id=12977615774';
            Visible = not not Info.Transparency;
            Parent = DisplayFrame;
        });

        -- 1/16/23
        -- Rewrote this to be placed inside the Library ScreenGui
        -- There was some issue which caused RelativeOffset to be way off
        -- Thus the color picker would never show

        local PickerFrameOuter = Library:Create('Frame', {
            Name = 'Color';
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18),
            Size = UDim2.fromOffset(230, Info.Transparency and 271 or 253);
            Visible = false;
            ZIndex = 15;
            Parent = ScreenGui,
        });

        DisplayFrame:GetPropertyChangedSignal('AbsolutePosition'):Connect(function()
            PickerFrameOuter.Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18);
        end)

        local PickerFrameInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 16;
            Parent = PickerFrameOuter;
        });

        local Highlight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 0, 2);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });

        local SatVibMapOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 4, 0, 25);
            Size = UDim2.new(0, 200, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });

        local SatVibMapInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = SatVibMapOuter;
        });

        local SatVibMap = Library:Create('ImageLabel', {
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Image = 'rbxassetid://4155801252';
            Parent = SatVibMapInner;
        });

        local CursorOuter = Library:Create('ImageLabel', {
            AnchorPoint = Vector2.new(0.5, 0.5);
            Size = UDim2.new(0, 6, 0, 6);
            BackgroundTransparency = 1;
            Image = 'http://www.roblox.com/asset/?id=9619665977';
            ImageColor3 = Color3.new(0, 0, 0);
            ZIndex = 19;
            Parent = SatVibMap;
        });

        local CursorInner = Library:Create('ImageLabel', {
            Size = UDim2.new(0, CursorOuter.Size.X.Offset - 2, 0, CursorOuter.Size.Y.Offset - 2);
            Position = UDim2.new(0, 1, 0, 1);
            BackgroundTransparency = 1;
            Image = 'http://www.roblox.com/asset/?id=9619665977';
            ZIndex = 20;
            Parent = CursorOuter;
        })

        local HueSelectorOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 208, 0, 25);
            Size = UDim2.new(0, 15, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });

        local HueSelectorInner = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = HueSelectorOuter;
        });

        local HueCursor = Library:Create('Frame', { 
            BackgroundColor3 = Color3.new(1, 1, 1);
            AnchorPoint = Vector2.new(0, 0.5);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, 0, 0, 1);
            ZIndex = 18;
            Parent = HueSelectorInner;
        });

        local HueBoxOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(4, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            ZIndex = 18,
            Parent = PickerFrameInner;
        });

        local HueBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18,
            Parent = HueBoxOuter;
        });

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = HueBoxInner;
        });

        local HueBox = Library:Create('TextBox', {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = 'Hex color',
            Text = '#FFFFFF',
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 20,
            Parent = HueBoxInner;
        });

        Library:ApplyTextStroke(HueBox);

        local RgbBoxBase = Library:Create(HueBoxOuter:Clone(), {
            Position = UDim2.new(0.5, 2, 0, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            Parent = PickerFrameInner
        });

        local RgbBox = Library:Create(RgbBoxBase.Frame:FindFirstChild('TextBox'), {
            Text = '255, 255, 255',
            PlaceholderText = 'RGB color',
            TextColor3 = Library.FontColor
        });

        local TransparencyBoxOuter, TransparencyBoxInner, TransparencyCursor;
        
        if Info.Transparency then 
            TransparencyBoxOuter = Library:Create('Frame', {
                BorderColor3 = Color3.new(0, 0, 0);
                Position = UDim2.fromOffset(4, 251);
                Size = UDim2.new(1, -8, 0, 15);
                ZIndex = 19;
                Parent = PickerFrameInner;
            });

            TransparencyBoxInner = Library:Create('Frame', {
                BackgroundColor3 = ColorPicker.Value;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 19;
                Parent = TransparencyBoxOuter;
            });

            Library:AddToRegistry(TransparencyBoxInner, { BorderColor3 = 'OutlineColor' });

            Library:Create('ImageLabel', {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 1, 0);
                Image = 'http://www.roblox.com/asset/?id=12978095818';
                ZIndex = 20;
                Parent = TransparencyBoxInner;
            });

            TransparencyCursor = Library:Create('Frame', { 
                BackgroundColor3 = Color3.new(1, 1, 1);
                AnchorPoint = Vector2.new(0.5, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 1, 1, 0);
                ZIndex = 21;
                Parent = TransparencyBoxInner;
            });
        end;

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 14);
            Position = UDim2.fromOffset(5, 5);
            TextXAlignment = Enum.TextXAlignment.Left;
            TextSize = 14;
            Text = ColorPicker.Title,--Info.Default;
            TextWrapped = false;
            ZIndex = 16;
            Parent = PickerFrameInner;
        });


        local ContextMenu = {}
        do
            ContextMenu.Options = {}
            ContextMenu.Container = Library:Create('Frame', {
                BorderColor3 = Color3.new(),
                ZIndex = 14,

                Visible = false,
                Parent = ScreenGui
            })

            ContextMenu.Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.fromScale(1, 1);
                ZIndex = 15;
                Parent = ContextMenu.Container;
            });

            Library:Create('UIListLayout', {
                Name = 'Layout',
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = ContextMenu.Inner;
            });

            Library:Create('UIPadding', {
                Name = 'Padding',
                PaddingLeft = UDim.new(0, 4),
                Parent = ContextMenu.Inner,
            });

            local function updateMenuPosition()
                ContextMenu.Container.Position = UDim2.fromOffset(
                    (DisplayFrame.AbsolutePosition.X + DisplayFrame.AbsoluteSize.X) + 4,
                    DisplayFrame.AbsolutePosition.Y + 1
                )
            end

            local function updateMenuSize()
                local menuWidth = 60
                for i, label in next, ContextMenu.Inner:GetChildren() do
                    if label:IsA('TextLabel') then
                        menuWidth = math.max(menuWidth, label.TextBounds.X)
                    end
                end

                ContextMenu.Container.Size = UDim2.fromOffset(
                    menuWidth + 8,
                    ContextMenu.Inner.Layout.AbsoluteContentSize.Y + 4
                )
            end

            DisplayFrame:GetPropertyChangedSignal('AbsolutePosition'):Connect(updateMenuPosition)
            ContextMenu.Inner.Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(updateMenuSize)

            task.spawn(updateMenuPosition)
            task.spawn(updateMenuSize)

            Library:AddToRegistry(ContextMenu.Inner, {
                BackgroundColor3 = 'BackgroundColor';
                BorderColor3 = 'OutlineColor';
            });

            function ContextMenu:Show()
                self.Container.Visible = true
            end

            function ContextMenu:Hide()
                self.Container.Visible = false
            end

            function ContextMenu:AddOption(Str, Callback)
                if type(Callback) ~= 'function' then
                    Callback = function() end
                end

                local Button = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, 0, 0, 15);
                    TextSize = 13;
                    Text = Str;
                    ZIndex = 16;
                    Parent = self.Inner;
                    TextXAlignment = Enum.TextXAlignment.Left,
                });

                Library:OnHighlight(Button, Button, 
                    { TextColor3 = 'AccentColor' },
                    { TextColor3 = 'FontColor' }
                );

                Button.InputBegan:Connect(function(Input)
                    if not Library:IsClick(Input) then
                        return
                    end

                    Callback()
                end)
            end

            ContextMenu:AddOption('Copy color', function()
                Library.ColorClipboard = ColorPicker.Value
                Library:Notify('Copied color!', 2)
            end)

            ContextMenu:AddOption('Paste color', function()
                if not Library.ColorClipboard then
                    return Library:Notify('You have not copied a color!', 2)
                end
                ColorPicker:SetValueRGB(Library.ColorClipboard)
            end)


            ContextMenu:AddOption('Copy HEX', function()
                pcall(setclipboard, ColorPicker.Value:ToHex())
                Library:Notify('Copied hex code to clipboard!', 2)
            end)

            ContextMenu:AddOption('Copy RGB', function()
                pcall(setclipboard, table.concat({ math.floor(ColorPicker.Value.R * 255), math.floor(ColorPicker.Value.G * 255), math.floor(ColorPicker.Value.B * 255) }, ', '))
                Library:Notify('Copied RGB values to clipboard!', 2)
            end)

        end

        Library:AddToRegistry(PickerFrameInner, { BackgroundColor3 = 'BackgroundColor'; BorderColor3 = 'OutlineColor'; });
        Library:AddToRegistry(Highlight, { BackgroundColor3 = 'AccentColor'; });
        Library:AddToRegistry(SatVibMapInner, { BackgroundColor3 = 'BackgroundColor'; BorderColor3 = 'OutlineColor'; });

        Library:AddToRegistry(HueBoxInner, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor'; });
        Library:AddToRegistry(RgbBoxBase.Frame, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor'; });
        Library:AddToRegistry(RgbBox, { TextColor3 = 'FontColor', });
        Library:AddToRegistry(HueBox, { TextColor3 = 'FontColor', });

        local SequenceTable = {};

        for Hue = 0, 1, 0.1 do
            table.insert(SequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)));
        end;

        local HueSelectorGradient = Library:Create('UIGradient', {
            Color = ColorSequence.new(SequenceTable);
            Rotation = 90;
            Parent = HueSelectorInner;
        });

        HueBox.FocusLost:Connect(function(enter)
            if enter then
                local success, result = pcall(Color3.fromHex, HueBox.Text)
                if success and typeof(result) == 'Color3' then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(result)
                end
            end

            ColorPicker:Display()
        end)

        RgbBox.FocusLost:Connect(function(enter)
            if enter then
                local r, g, b = RgbBox.Text:match('(%d+),%s*(%d+),%s*(%d+)')
                if r and g and b then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
                end
            end

            ColorPicker:Display()
        end)

        function ColorPicker:Display()
            ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib);
            SatVibMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1);

            Library:Create(DisplayFrame, {
                BackgroundColor3 = ColorPicker.Value;
                BackgroundTransparency = ColorPicker.Transparency;
                BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            });

            if TransparencyBoxInner then
                TransparencyBoxInner.BackgroundColor3 = ColorPicker.Value;
                TransparencyCursor.Position = UDim2.new(1 - ColorPicker.Transparency, 0, 0, 0);
            end;

            CursorOuter.Position = UDim2.new(ColorPicker.Sat, 0, 1 - ColorPicker.Vib, 0);
            HueCursor.Position = UDim2.new(0, 0, ColorPicker.Hue, 0);

            HueBox.Text = '#' .. ColorPicker.Value:ToHex()
            RgbBox.Text = table.concat({ math.floor(ColorPicker.Value.R * 255), math.floor(ColorPicker.Value.G * 255), math.floor(ColorPicker.Value.B * 255) }, ', ')

            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value);
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value);
        end;

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func;
            Func(ColorPicker.Value)
        end;

        function ColorPicker:Show()
            for Frame, Val in next, Library.OpenedFrames do
                if Frame.Name == 'Color' then
                    Frame.Visible = false;
                    Library.OpenedFrames[Frame] = nil;
                end;
            end;

            PickerFrameOuter.Visible = true;
            Library.OpenedFrames[PickerFrameOuter] = true;
        end;

        function ColorPicker:Hide()
            PickerFrameOuter.Visible = false;
            Library.OpenedFrames[PickerFrameOuter] = nil;
        end;

        function ColorPicker:SetValue(HSV, Transparency)
            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3]);

            ColorPicker.Transparency = Transparency or 0;
            ColorPicker:SetHSVFromRGB(Color);
            ColorPicker:Display();
        end;

        function ColorPicker:SetValueRGB(Color, Transparency)
            ColorPicker.Transparency = Transparency or 0;
            ColorPicker:SetHSVFromRGB(Color);
            ColorPicker:Display();
        end;

        SatVibMap.InputBegan:Connect(function(Input)
            if Library:IsClick(Input) then
                while Library:IsHeld() do
                    local MinX = SatVibMap.AbsolutePosition.X;
                    local MaxX = MinX + SatVibMap.AbsoluteSize.X;
                    local MouseX = math.clamp(Mouse.X, MinX, MaxX);

                    local MinY = SatVibMap.AbsolutePosition.Y;
                    local MaxY = MinY + SatVibMap.AbsoluteSize.Y;
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY);

                    ColorPicker.Sat = (MouseX - MinX) / (MaxX - MinX);
                    ColorPicker.Vib = 1 - ((MouseY - MinY) / (MaxY - MinY));
                    ColorPicker:Display();

                    RenderStepped:Wait();
                end;

                Library:AttemptSave();
            end;
        end);

        HueSelectorInner.InputBegan:Connect(function(Input)
            if Library:IsClick(Input) then
                while Library:IsHeld() do
                    local MinY = HueSelectorInner.AbsolutePosition.Y;
                    local MaxY = MinY + HueSelectorInner.AbsoluteSize.Y;
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY);

                    ColorPicker.Hue = ((MouseY - MinY) / (MaxY - MinY));
                    ColorPicker:Display();

                    RenderStepped:Wait();
                end;

                Library:AttemptSave();
            end;
        end);

        DisplayFrame.InputBegan:Connect(function(Input)
            if Library:IsClick(Input) and not Library:MouseIsOverOpenedFrame() then
                if PickerFrameOuter.Visible then
                    ColorPicker:Hide()
                else
                    ContextMenu:Hide()
                    ColorPicker:Show()
                end;
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame() then
                ContextMenu:Show()
                ColorPicker:Hide()
            end
        end);

        if TransparencyBoxInner then
            TransparencyBoxInner.InputBegan:Connect(function(Input)
                if Library:IsClick(Input) then
                    while Library:IsHeld() do
                        local MinX = TransparencyBoxInner.AbsolutePosition.X;
                        local MaxX = MinX + TransparencyBoxInner.AbsoluteSize.X;
                        local MouseX = math.clamp(Mouse.X, MinX, MaxX);

                        ColorPicker.Transparency = 1 - ((MouseX - MinX) / (MaxX - MinX));

                        ColorPicker:Display();

                        RenderStepped:Wait();
                    end;

                    Library:AttemptSave();
                end;
            end);
        end;

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if Library:IsClick(Input) then
                local AbsPos, AbsSize = PickerFrameOuter.AbsolutePosition, PickerFrameOuter.AbsoluteSize;

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    ColorPicker:Hide();
                end;

                if not Library:IsMouseOverFrame(ContextMenu.Container) then
                    ContextMenu:Hide()
                end
            end;

            if Input.UserInputType == Enum.UserInputType.MouseButton2 and ContextMenu.Container.Visible then
                if not Library:IsMouseOverFrame(ContextMenu.Container) and not Library:IsMouseOverFrame(DisplayFrame) then
                    ContextMenu:Hide()
                end
            end
        end))

        ColorPicker:Display();
        ColorPicker.DisplayFrame = DisplayFrame

        Options[Idx] = ColorPicker;

        return self;
    end;

    function Funcs:AddKeyPicker(Idx, Info)
        local ParentObj = self;
        local ToggleLabel = self.TextLabel;
        local Container = self.Container;

        assert(Info.Default, 'AddKeyPicker: Missing default value.');

        local KeyPicker = {
            Value = Info.Default;
            Toggled = false;
            Mode = Info.Mode or 'Toggle'; -- Always, Toggle, Hold
            Type = 'KeyPicker';
            Callback = Info.Callback or function(Value) end;
            ChangedCallback = Info.ChangedCallback or function(New) end;

            SyncToggleState = Info.SyncToggleState or false;
        };

        if KeyPicker.SyncToggleState then
            Info.Modes = { 'Toggle' }
            Info.Mode = 'Toggle'
        end

        local PickOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 28, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        });

        local PickInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 7;
            Parent = PickOuter;
        });

        Library:AddToRegistry(PickInner, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 13;
            Text = Info.Default;
            TextWrapped = true;
            ZIndex = 8;
            Parent = PickInner;
        });

        local ModeSelectOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y + 1);
            Size = UDim2.new(0, 60, 0, 45 + 2);
            Visible = false;
            ZIndex = 14;
            Parent = ScreenGui;
        });

        ToggleLabel:GetPropertyChangedSignal('AbsolutePosition'):Connect(function()
            ModeSelectOuter.Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y + 1);
        end);

        local ModeSelectInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 15;
            Parent = ModeSelectOuter;
        });

        Library:AddToRegistry(ModeSelectInner, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });

        Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ModeSelectInner;
        });

        local ContainerLabel = Library:CreateLabel({
            TextXAlignment = Enum.TextXAlignment.Left;
            Size = UDim2.new(1, 0, 0, 18);
            TextSize = 13;
            Visible = false;
            ZIndex = 110;
            Parent = Library.KeybindContainer;
        },  true);

        local Modes = Info.Modes or { 'Always', 'Toggle', 'Hold' };
        local ModeButtons = {};

        for Idx, Mode in next, Modes do
            local ModeButton = {};

            local Label = Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = Mode;
                ZIndex = 16;
                Parent = ModeSelectInner;
            });

            function ModeButton:Select()
                for _, Button in next, ModeButtons do
                    Button:Deselect();
                end;

                KeyPicker.Mode = Mode;

                Label.TextColor3 = Library.AccentColor;
                Library.RegistryMap[Label].Properties.TextColor3 = 'AccentColor';

                ModeSelectOuter.Visible = false;
            end;

            function ModeButton:Deselect()
                KeyPicker.Mode = nil;

                Label.TextColor3 = Library.FontColor;
                Library.RegistryMap[Label].Properties.TextColor3 = 'FontColor';
            end;

            Label.InputBegan:Connect(function(Input)
                if Library:IsClick(Input) then
                    ModeButton:Select();
                    Library:AttemptSave();
                end;
            end);

            if Mode == KeyPicker.Mode then
                ModeButton:Select();
            end;

            ModeButtons[Mode] = ModeButton;
        end;

        function KeyPicker:Update()
            if Info.NoUI then
                return;
            end;

            local State = KeyPicker:GetState();

            ContainerLabel.Text = string.format('[%s] %s (%s)', KeyPicker.Value, Info.Text, KeyPicker.Mode);

            ContainerLabel.Visible = true;
            ContainerLabel.TextColor3 = State and Library.AccentColor or Library.FontColor;

            Library.RegistryMap[ContainerLabel].Properties.TextColor3 = State and 'AccentColor' or 'FontColor';

            local YSize = 0
            local XSize = 0

            for _, Label in next, Library.KeybindContainer:GetChildren() do
                if Label:IsA('TextLabel') and Label.Visible then
                    YSize = YSize + 18;
                    if (Label.TextBounds.X > XSize) then
                        XSize = Label.TextBounds.X
                    end
                end;
            end;

            Library.KeybindFrame.Size = UDim2.new(0, math.max(XSize + 10, 210), 0, YSize + 23)
        end;

        function KeyPicker:GetState()
            if KeyPicker.Mode == 'Always' then
                return true;
            elseif KeyPicker.Mode == 'Hold' then
                if KeyPicker.Value == 'None' then
                    return false;
                end

                local Key = KeyPicker.Value;

                if not Library:ModifiersHeld(KeyPicker.Modifiers) then
                    return false
                end

                if Key == 'MB1' or Key == 'MB2' then
                    return Key == 'MB1' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
                        or Key == 'MB2' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2);
                else
                    return InputService:IsKeyDown(Enum.KeyCode[KeyPicker.Value]);
                end;
            else
                return KeyPicker.Toggled;
            end;
        end;

        function KeyPicker:SetValue(Data)
            local Key, Mode = Data[1], Data[2] or KeyPicker.Mode;
            KeyPicker.Modifiers = Data[3] or {};
            DisplayLabel.Text = Library:KeyText(Key, KeyPicker.Modifiers);
            KeyPicker.Value = Key;
            ModeButtons[Mode]:Select();
            KeyPicker:Update();
        end;

        function KeyPicker:OnClick(Callback)
            KeyPicker.Clicked = Callback
        end

        function KeyPicker:OnChanged(Callback)
            KeyPicker.Changed = Callback
            Callback(KeyPicker.Value)
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
        end

        function KeyPicker:DoClick()
            if ParentObj.Type == 'Toggle' and KeyPicker.SyncToggleState then
                ParentObj:SetValue(not ParentObj.Value)
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)
        end

        local Picking = false;

        PickOuter.InputBegan:Connect(function(Input)
            if Library:IsClick(Input) and not Library:MouseIsOverOpenedFrame() then
                Picking = true;

                DisplayLabel.Text = '';

                local Break;
                local Text = '';

                task.spawn(function()
                    while (not Break) do
                        if Text == '...' then
                            Text = '';
                        end;

                        Text = Text .. '.';
                        DisplayLabel.Text = Text;

                        wait(0.4);
                    end;
                end);

                wait(0.2);

                local Event;
                Event = InputService.InputBegan:Connect(function(Input)
                    local Key;

                    if Input.UserInputType == Enum.UserInputType.Keyboard then
                        Key = Input.KeyCode.Name;
                    elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
                        Key = 'MB1';
                    elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                        Key = 'MB2';
                    else
                        Key = KeyPicker.Value;
                    end;

                    if Input.UserInputType == Enum.UserInputType.Keyboard then
                        if Key == 'Escape' or Key == 'Backspace' then Key = 'None' end
                        if Library:IsModifier(Key) then
                            while Picking and InputService:IsKeyDown(Input.KeyCode) do wait() end
                            if not Picking then return end
                        end
                    end
                    if not Library:KeyAllowed(Info, Key) then return end

                    Break = true;
                    Picking = false;

                    KeyPicker.Modifiers = Key == 'None' and {} or Library:HeldModifiers(Key);
                    DisplayLabel.Text = Library:KeyText(Key, KeyPicker.Modifiers);
                    KeyPicker.Value = Key;

                    Library:SafeCallback(KeyPicker.ChangedCallback, Input.KeyCode or Input.UserInputType)
                    Library:SafeCallback(KeyPicker.Changed, Input.KeyCode or Input.UserInputType)

                    Library:AttemptSave();

                    Event:Disconnect();
                end);
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame() then
                ModeSelectOuter.Visible = true;
            end;
        end);

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if (not Picking) and not InputService:GetFocusedTextBox() then
                if KeyPicker.Mode == 'Toggle' or KeyPicker.Mode == 'Press' then
                    local Key = KeyPicker.Value;

                    if not Library:ModifiersHeld(KeyPicker.Modifiers) then
                    elseif Key == 'MB1' or Key == 'MB2' then
                        if Key == 'MB1' and Input.UserInputType == Enum.UserInputType.MouseButton1
                        or Key == 'MB2' and Input.UserInputType == Enum.UserInputType.MouseButton2 then
                            KeyPicker.Toggled = not KeyPicker.Toggled
                            KeyPicker:DoClick()
                        end;
                    elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                        if Input.KeyCode.Name == Key then
                            KeyPicker.Toggled = not KeyPicker.Toggled;
                            KeyPicker:DoClick()
                        end;
                    end;
                end;

                KeyPicker:Update();
            end;

            if Library:IsClick(Input) then
                local AbsPos, AbsSize = ModeSelectOuter.AbsolutePosition, ModeSelectOuter.AbsoluteSize;

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    ModeSelectOuter.Visible = false;
                end;
            end;
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if (not Picking) then
                KeyPicker:Update();
            end;
        end))

        KeyPicker:Update();

        Options[Idx] = KeyPicker;

        return self;
    end;

    BaseAddons.__index = Funcs;
    BaseAddons.__namecall = function(Table, Key, ...)
        return Funcs[Key](...);
    end;
end;

local BaseGroupbox = {};

do
    local Funcs = {};

    function Funcs:AddBlank(Size)
        local Groupbox = self;
        local Container = Groupbox.Container;

        Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, Size);
            ZIndex = 1;
            Parent = Container;
        });
    end;

    function Funcs:AddLabel(Text, DoesWrap)
        local Label = {};

        local Groupbox = self;
        local Container = Groupbox.Container;

        local TextLabel = Library:CreateLabel({
            Size = UDim2.new(1, -4, 0, 15);
            TextSize = 14;
            Text = Text;
            TextWrapped = DoesWrap or false,
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        });

        if DoesWrap then
            local Y = select(2, Library:GetTextBounds(Text, Library.Font, 14, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
            TextLabel.Size = UDim2.new(1, -4, 0, Y)
        else
            Library:Create('UIListLayout', {
                Padding = UDim.new(0, 4);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TextLabel;
            });
        end

        Label.TextLabel = TextLabel;
        Label.Container = Container;

        function Label:SetText(Text)
            TextLabel.Text = Text

            if DoesWrap then
                local Y = select(2, Library:GetTextBounds(Text, Library.Font, 14, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
                TextLabel.Size = UDim2.new(1, -4, 0, Y)
            end

            Groupbox:Resize();
        end

        if (not DoesWrap) then
            setmetatable(Label, BaseAddons);
        end

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        return Label;
    end;

    function Funcs:AddButton(...)
        -- TODO: Eventually redo this
        local Button = {};
        local function ProcessButtonParams(Class, Obj, ...)
            local Props = select(1, ...)
            if type(Props) == 'table' then
                Obj.Text = Props.Text
                Obj.Func = Props.Func
                Obj.DoubleClick = Props.DoubleClick
                Obj.Tooltip = Props.Tooltip
            else
                Obj.Text = select(1, ...)
                Obj.Func = select(2, ...)
            end

            assert(type(Obj.Func) == 'function', 'AddButton: `Func` callback is missing.');
        end

        ProcessButtonParams('Button', Button, ...)

        local Groupbox = self;
        local Container = Groupbox.Container;

        local function CreateBaseButton(Button)
            local Outer = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -4, 0, 20);
                ZIndex = 5;
            });

            local Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = Outer;
            });

            local Label = Library:CreateLabel({
                Size = UDim2.new(1, 0, 1, 0);
                TextSize = 14;
                Text = Button.Text;
                ZIndex = 6;
                Parent = Inner;
            });

            Library:Create('UIGradient', {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
                });
                Rotation = 90;
                Parent = Inner;
            });

            Library:AddToRegistry(Outer, {
                BorderColor3 = 'Black';
            });

            Library:AddToRegistry(Inner, {
                BackgroundColor3 = 'MainColor';
                BorderColor3 = 'OutlineColor';
            });

            Library:OnHighlight(Outer, Outer,
                { BorderColor3 = 'AccentColor' },
                { BorderColor3 = 'Black' }
            );

            return Outer, Inner, Label
        end

        local function InitEvents(Button)
            local function WaitForEvent(event, timeout, validator)
                local bindable = Instance.new('BindableEvent')
                local connection = event:Once(function(...)

                    if type(validator) == 'function' and validator(...) then
                        bindable:Fire(true)
                    else
                        bindable:Fire(false)
                    end
                end)
                task.delay(timeout, function()
                    connection:disconnect()
                    bindable:Fire(false)
                end)
                return bindable.Event:Wait()
            end

            local function ValidateClick(Input)
                if Library:MouseIsOverOpenedFrame() then
                    return false
                end

                if not Library:IsClick(Input) then
                    return false
                end

                return true
            end

            Button.Outer.InputBegan:Connect(function(Input)
                if not ValidateClick(Input) then return end
                if Button.Locked or Button.Disabled then return end

                if Button.DoubleClick then
                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = 'AccentColor' })

                    Button.Label.TextColor3 = Library.AccentColor
                    Button.Label.Text = 'Are you sure?'
                    Button.Locked = true

                    local clicked = WaitForEvent(Button.Outer.InputBegan, 0.5, ValidateClick)

                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = 'FontColor' })

                    Button.Label.TextColor3 = Library.FontColor
                    Button.Label.Text = Button.Text
                    task.defer(rawset, Button, 'Locked', false)

                    if clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    return
                end

                Library:SafeCallback(Button.Func);
            end)
        end

        Button.Outer, Button.Inner, Button.Label = CreateBaseButton(Button)
        Button.Outer.Parent = Container

        InitEvents(Button)

        function Button:AddTooltip(tooltip)
            if type(tooltip) == 'string' then
                Library:AddToolTip(tooltip, self.Outer)
            end
            return self
        end


        function Button:AddButton(...)
            local SubButton = {}

            ProcessButtonParams('SubButton', SubButton, ...)

            self.Outer.Size = UDim2.new(0.5, -2, 0, 20)

            SubButton.Outer, SubButton.Inner, SubButton.Label = CreateBaseButton(SubButton)

            SubButton.Outer.Position = UDim2.new(1, 3, 0, 0)
            SubButton.Outer.Size = UDim2.fromOffset(self.Outer.AbsoluteSize.X - 2, self.Outer.AbsoluteSize.Y)
            SubButton.Outer.Parent = self.Outer

            function SubButton:AddTooltip(tooltip)
                if type(tooltip) == 'string' then
                    Library:AddToolTip(tooltip, self.Outer)
                end
                return SubButton
            end

            if type(SubButton.Tooltip) == 'string' then
                SubButton:AddTooltip(SubButton.Tooltip)
            end

            InitEvents(SubButton)
            return SubButton
        end

        if type(Button.Tooltip) == 'string' then
            Button:AddTooltip(Button.Tooltip)
        end

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        return Button;
    end;

    function Funcs:AddDivider()
        local Groupbox = self;
        local Container = self.Container

        local Divider = {
            Type = 'Divider',
        }

        Groupbox:AddBlank(2);
        local DividerOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 5);
            ZIndex = 5;
            Parent = Container;
        });

        local DividerInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DividerOuter;
        });

        Library:AddToRegistry(DividerOuter, {
            BorderColor3 = 'Black';
        });

        Library:AddToRegistry(DividerInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });

        Groupbox:AddBlank(9);
        Groupbox:Resize();
    end

    function Funcs:AddInput(Idx, Info)
        assert(Info.Text, 'AddInput: Missing `Text` string.')

        local Textbox = {
            Value = Info.Default or '';
            Numeric = Info.Numeric or false;
            Finished = Info.Finished or false;
            Type = 'Input';
            Callback = Info.Callback or function(Value) end;
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        local InputLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 15);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        });

        Groupbox:AddBlank(1);

        local TextBoxOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            ZIndex = 5;
            Parent = Container;
        });

        local TextBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = TextBoxOuter;
        });

        Library:AddToRegistry(TextBoxInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });

        Library:OnHighlight(TextBoxOuter, TextBoxOuter,
            { BorderColor3 = 'AccentColor' },
            { BorderColor3 = 'Black' }
        );

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, TextBoxOuter)
        end

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = TextBoxInner;
        });

        local Container = Library:Create('Frame', {
            BackgroundTransparency = 1;
            ClipsDescendants = true;

            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);

            ZIndex = 7;
            Parent = TextBoxInner;
        })

        local Box = Library:Create('TextBox', {
            BackgroundTransparency = 1;

            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(5, 1),

            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = Info.Placeholder or '';

            Text = Info.Default or '';
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;

            ZIndex = 7;
            Parent = Container;
        });

        Library:ApplyTextStroke(Box);

        function Textbox:SetValue(Text)
            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength);
            end;

            if Textbox.Numeric then
                if (not tonumber(Text)) and Text:len() > 0 then
                    Text = Textbox.Value
                end
            end

            Textbox.Value = Text;
            Box.Text = Text;

            Library:SafeCallback(Textbox.Callback, Textbox.Value);
            Library:SafeCallback(Textbox.Changed, Textbox.Value);
        end;

        if Textbox.Finished then
            Box.FocusLost:Connect(function(enter)
                if not enter then return end

                Textbox:SetValue(Box.Text);
                Library:AttemptSave();
            end)
        else
            Box:GetPropertyChangedSignal('Text'):Connect(function()
                Textbox:SetValue(Box.Text);
                Library:AttemptSave();
            end);
        end

        -- https://devforum.roblox.com/t/how-to-make-textboxes-follow-current-cursor-position/1368429/6
        -- thank you nicemike40 :)

        local function Update()
            local PADDING = 2
            local reveal = Container.AbsoluteSize.X

            if not Box:IsFocused() or Box.TextBounds.X <= reveal - 2 * PADDING then
                -- we aren't focused, or we fit so be normal
                Box.Position = UDim2.new(0, PADDING, 0, 0)
            else
                -- we are focused and don't fit, so adjust position
                local cursor = Box.CursorPosition
                if cursor ~= -1 then
                    -- calculate pixel width of text from start to cursor
                    local subtext = string.sub(Box.Text, 1, cursor-1)
                    local width = TextService:GetTextSize(subtext, Box.TextSize, Box.Font, Vector2.new(math.huge, math.huge)).X

                    -- check if we're inside the box with the cursor
                    local currentCursorPos = Box.Position.X.Offset + width

                    -- adjust if necessary
                    if currentCursorPos < PADDING then
                        Box.Position = UDim2.fromOffset(PADDING-width, 0)
                    elseif currentCursorPos > reveal - PADDING - 1 then
                        Box.Position = UDim2.fromOffset(reveal-width-PADDING-1, 0)
                    end
                end
            end
        end

        task.spawn(Update)

        Box:GetPropertyChangedSignal('Text'):Connect(Update)
        Box:GetPropertyChangedSignal('CursorPosition'):Connect(Update)
        Box.FocusLost:Connect(Update)
        Box.Focused:Connect(Update)

        Library:AddToRegistry(Box, {
            TextColor3 = 'FontColor';
        });

        function Textbox:OnChanged(Func)
            Textbox.Changed = Func;
            Func(Textbox.Value);
        end;

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        Options[Idx] = Textbox;

        return Textbox;
    end;

    function Funcs:AddToggle(Idx, Info)
        assert(Info.Text, 'AddInput: Missing `Text` string.')

        local Toggle = {
            Value = Info.Default or false;
            Type = 'Toggle';

            Callback = Info.Callback or function(Value) end;
            Addons = {},
            Risky = Info.Risky,
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        local ToggleOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 13, 0, 13);
            ZIndex = 5;
            Parent = Container;
        });

        Library:AddToRegistry(ToggleOuter, {
            BorderColor3 = 'Black';
        });

        local ToggleInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = ToggleOuter;
        });

        Library:AddToRegistry(ToggleInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });

        local ToggleLabel = Library:CreateLabel({
            Size = UDim2.new(0, 216, 1, 0);
            Position = UDim2.new(1, 6, 0, 0);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 6;
            Parent = ToggleInner;
        });

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 4);
            FillDirection = Enum.FillDirection.Horizontal;
            HorizontalAlignment = Enum.HorizontalAlignment.Right;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ToggleLabel;
        });

        local ToggleRegion = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 170, 1, 0);
            ZIndex = 8;
            Parent = ToggleOuter;
        });

        Library:OnHighlight(ToggleRegion, ToggleOuter,
            { BorderColor3 = 'AccentColor' },
            { BorderColor3 = 'Black' }
        );

        function Toggle:UpdateColors()
            Toggle:Display();
        end;

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, ToggleRegion)
        end

        function Toggle:Display()
            ToggleInner.BackgroundColor3 = Toggle.Value and Library.AccentColor or Library.MainColor;
            ToggleInner.BorderColor3 = Toggle.Value and Library.AccentColorDark or Library.OutlineColor;

            Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and 'AccentColor' or 'MainColor';
            Library.RegistryMap[ToggleInner].Properties.BorderColor3 = Toggle.Value and 'AccentColorDark' or 'OutlineColor';
        end;

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func;
            Func(Toggle.Value);
        end;

        function Toggle:SetValue(Bool)
            Bool = (not not Bool);

            Toggle.Value = Bool;
            Toggle:Display();

            for _, Addon in next, Toggle.Addons do
                if Addon.Type == 'KeyPicker' and Addon.SyncToggleState then
                    Addon.Toggled = Bool
                    Addon:Update()
                end
            end

            Library:SafeCallback(Toggle.Callback, Toggle.Value);
            Library:SafeCallback(Toggle.Changed, Toggle.Value);
            Library:UpdateDependencyBoxes();
        end;

        ToggleRegion.InputBegan:Connect(function(Input)
            if Library:IsClick(Input) and not Library:MouseIsOverOpenedFrame() then
                if not Toggle.Disabled then Toggle:SetValue(not Toggle.Value) end -- Why was it not like this from the start?
                Library:AttemptSave();
            end;
        end);

        if Toggle.Risky then
            Library:RemoveFromRegistry(ToggleLabel)
            ToggleLabel.TextColor3 = Library.RiskColor
            Library:AddToRegistry(ToggleLabel, { TextColor3 = 'RiskColor' })
        end

        Toggle:Display();
        Groupbox:AddBlank(Info.BlankSize or 5 + 2);
        Groupbox:Resize();

        Toggle.TextLabel = ToggleLabel;
        Toggle.Container = Container;
        setmetatable(Toggle, BaseAddons);

        Toggles[Idx] = Toggle;

        Library:UpdateDependencyBoxes();

        return Toggle;
    end;

    function Funcs:AddSlider(Idx, Info)
        assert(Info.Default, 'AddSlider: Missing default value.');
        assert(Info.Text, 'AddSlider: Missing slider text.');
        assert(Info.Min, 'AddSlider: Missing minimum value.');
        assert(Info.Max, 'AddSlider: Missing maximum value.');
        assert(Info.Rounding, 'AddSlider: Missing rounding value.');

        local Slider = {
            Value = Info.Default;
            Min = Info.Min;
            Max = Info.Max;
            Rounding = Info.Rounding;
            MaxSize = 232;
            Type = 'Slider';
            Callback = Info.Callback or function(Value) end;
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        if not Info.Compact then
            Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                ZIndex = 5;
                Parent = Container;
            });

            Groupbox:AddBlank(3);
        end

        local SliderOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 13);
            ZIndex = 5;
            Parent = Container;
        });

        Library:AddToRegistry(SliderOuter, {
            BorderColor3 = 'Black';
        });

        local SliderInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = SliderOuter;
        });

        Library:AddToRegistry(SliderInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });

        local Fill = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderColor3 = Library.AccentColorDark;
            Size = UDim2.new(0, 0, 1, 0);
            ZIndex = 7;
            Parent = SliderInner;
        });

        Library:AddToRegistry(Fill, {
            BackgroundColor3 = 'AccentColor';
            BorderColor3 = 'AccentColorDark';
        });

        local HideBorderRight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Position = UDim2.new(1, 0, 0, 0);
            Size = UDim2.new(0, 1, 1, 0);
            ZIndex = 8;
            Parent = Fill;
        });

        Library:AddToRegistry(HideBorderRight, {
            BackgroundColor3 = 'AccentColor';
        });

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 14;
            Text = 'Infinite';
            ZIndex = 9;
            Parent = SliderInner;
        });

        Library:OnHighlight(SliderOuter, SliderOuter,
            { BorderColor3 = 'AccentColor' },
            { BorderColor3 = 'Black' }
        );

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, SliderOuter)
        end

        function Slider:UpdateColors()
            Fill.BackgroundColor3 = Library.AccentColor;
            Fill.BorderColor3 = Library.AccentColorDark;
        end;

        function Slider:Display()
            local Suffix = Info.Suffix or '';

            if Info.Compact then
                DisplayLabel.Text = Info.Text .. ': ' .. Slider.Value .. Suffix
            elseif Info.HideMax then
                DisplayLabel.Text = string.format('%s', Slider.Value .. Suffix)
            else
                DisplayLabel.Text = string.format('%s/%s', Slider.Value .. Suffix, Slider.Max .. Suffix);
            end

            local X = math.ceil(Library:MapValue(Slider.Value, Slider.Min, Slider.Max, 0, Slider.MaxSize));
            Fill.Size = UDim2.new(0, X, 1, 0);

            HideBorderRight.Visible = not (X == Slider.MaxSize or X == 0);
        end;

        function Slider:OnChanged(Func)
            Slider.Changed = Func;
            Func(Slider.Value);
        end;

        local function Round(Value)
            if Slider.Rounding == 0 then
                return math.floor(Value);
            end;


            return tonumber(string.format('%.' .. Slider.Rounding .. 'f', Value))
        end;

        function Slider:GetValueFromXOffset(X)
            return Round(Library:MapValue(X, 0, Slider.MaxSize, Slider.Min, Slider.Max));
        end;

        function Slider:SetValue(Str)
            local Num = tonumber(Str);

            if (not Num) then
                return;
            end;

            Num = math.clamp(Num, Slider.Min, Slider.Max);

            Slider.Value = Num;
            Slider:Display();

            Library:SafeCallback(Slider.Callback, Slider.Value);
            Library:SafeCallback(Slider.Changed, Slider.Value);
        end;

        SliderInner.InputBegan:Connect(function(Input)
            if not Slider.Disabled and Info.AllowRightClickInput ~= false and Input.UserInputType == Enum.UserInputType.MouseButton2 then
                Library:PromptSlider(Slider, SliderInner)
            end

            if not Slider.Disabled and Library:IsClick(Input) and not Library:MouseIsOverOpenedFrame() then
                local mPos = Mouse.X;
                local gPos = Fill.Size.X.Offset;
                local Diff = mPos - (Fill.AbsolutePosition.X + gPos);

                while Library:IsHeld() do
                    local nMPos = Mouse.X;
                    local nX = math.clamp((gPos + (nMPos - mPos) + Diff) / (Library.DPIScale or 1), 0, Slider.MaxSize);

                    local nValue = Slider:GetValueFromXOffset(nX);
                    local OldValue = Slider.Value;
                    Slider.Value = nValue;

                    Slider:Display();

                    if nValue ~= OldValue then
                        Library:SafeCallback(Slider.Callback, Slider.Value);
                        Library:SafeCallback(Slider.Changed, Slider.Value);
                    end;

                    RenderStepped:Wait();
                end;

                Library:AttemptSave();
            end;
        end);

        Slider:Display();
        Groupbox:AddBlank(Info.BlankSize or 6);
        Groupbox:Resize();

        Options[Idx] = Slider;

        return Slider;
    end;

    function Funcs:AddDropdown(Idx, Info)
        if Info.SpecialType == 'Player' then
            Info.Values = Library:GetPlayerList(Info);
            Info.AllowNull = true;
        elseif Info.SpecialType == 'Team' then
            Info.Values = Library:GetTeamList();
            Info.AllowNull = true;
        end;

        assert(Info.Values, 'AddDropdown: Missing dropdown value list.');
        assert(Info.AllowNull or Info.Default, 'AddDropdown: Missing default value. Pass `AllowNull` as true if this was intentional.')

        if (not Info.Text) then
            Info.Compact = true;
        end;

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            Multi = Info.Multi;
            Type = 'Dropdown';
            SpecialType = Info.SpecialType; -- can be either 'Player' or 'Team'
            Callback = Info.Callback or function(Value) end;
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        local RelativeOffset = 0;

        if not Info.Compact then
            local DropdownLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                ZIndex = 5;
                Parent = Container;
            });

            Groupbox:AddBlank(3);
        end

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA('UIListLayout') then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset;
            end;
        end;

        local DropdownOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            ZIndex = 5;
            Parent = Container;
        });

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = 'Black';
        });

        local DropdownInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        });

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = DropdownInner;
        });

        local DropdownArrow = Library:Create('ImageLabel', {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -16, 0.5, 0);
            Size = UDim2.new(0, 12, 0, 12);
            Image = 'http://www.roblox.com/asset/?id=6282522798';
            ZIndex = 8;
            Parent = DropdownInner;
        });

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            TextSize = 14;
            Text = '--';
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = true;
            ZIndex = 7;
            Parent = DropdownInner;
        });

        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = 'AccentColor' },
            { BorderColor3 = 'Black' }
        );

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, DropdownOuter)
        end

        local MAX_DROPDOWN_ITEMS = Info.MaxVisibleDropdownItems or 8;

        local ListOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        });

        local function RecalculateListPosition()
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 1);
        end;

        local function RecalculateListSize(YSize)
            ListOuter.Size = UDim2.fromOffset(math.max(DropdownOuter.AbsoluteSize.X, Dropdown.ListWidth or 0), YSize or (MAX_DROPDOWN_ITEMS * 20 + 2))
        end;

        RecalculateListPosition();
        RecalculateListSize();

        DropdownOuter:GetPropertyChangedSignal('AbsolutePosition'):Connect(RecalculateListPosition);

        local ListInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        });

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });

        local Scrolling = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',
            BottomImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        });

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = 'AccentColor'
        })

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        });

        function Dropdown:Display()
            local Values = Dropdown.Values;
            local Str = '';

            if Info.Multi then
                for Idx, Value in next, Values do
                    if Dropdown.Value[Value] then
                        Str = Str .. Library:DropdownText(Info, Value, true) .. ', ';
                    end;
                end;

                Str = Str:sub(1, #Str - 2);
            else
                Str = Dropdown.Value and Library:DropdownText(Info, Dropdown.Value, true) or '';
            end;

            ItemList.Text = (Str == '' and '--' or Str);
        end;

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {};

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value);
                end;

                return T;
            else
                return Dropdown.Value and 1 or 0;
            end;
        end;

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values;
            local Buttons = {};

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA('UIListLayout') then
                    Element:Destroy();
                end;
            end;

            local Count = 0;

            for Idx, Value in next, Values do
                if type(Value) == 'table' and Value.Type == 'DropdownDivider' then continue end

                local Table = {};

                Count = Count + 1;

                local Button = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -1, 0, 20);
                    ZIndex = 23;
                    Active = true,
                    Parent = Scrolling;
                });

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = 'MainColor';
                    BorderColor3 = 'OutlineColor';
                });

                local ButtonLabel = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = 14;
                    Text = Library:DropdownText(Info, Value, false);
                    TextXAlignment = Enum.TextXAlignment.Left;
                    ZIndex = 25;
                    Parent = Button;
                });

                Library:OnHighlight(Button, Button,
                    { BorderColor3 = 'AccentColor', ZIndex = 24 },
                    { BorderColor3 = 'OutlineColor', ZIndex = 23 }
                );

                if Dropdown.DisabledValues and table.find(Dropdown.DisabledValues, Value) then ButtonLabel.TextTransparency = 0.5 end

                local Selected;

                if Info.Multi then
                    Selected = Dropdown.Value[Value];
                else
                    Selected = Dropdown.Value == Value;
                end;

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value];
                    else
                        Selected = Dropdown.Value == Value;
                    end;

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or Library.FontColor;
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and 'AccentColor' or 'FontColor';
                end;

                ButtonLabel.InputBegan:Connect(function(Input)
                    if Library:IsClick(Input) then
                        if Dropdown.DisabledValues and table.find(Dropdown.DisabledValues, Value) then return end
                        local Try = not Selected;

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try;

                                if Selected then
                                    Dropdown.Value[Value] = true;
                                else
                                    Dropdown.Value[Value] = nil;
                                end;
                            else
                                Selected = Try;

                                if Selected then
                                    Dropdown.Value = Value;
                                else
                                    Dropdown.Value = nil;
                                end;

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton();
                                end;
                            end;

                            Table:UpdateButton();
                            Dropdown:Display();

                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value);
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value);

                            Library:AttemptSave();
                        end;
                    end;
                end);

                Table:UpdateButton();
                Dropdown:Display();

                Buttons[Button] = Table;
            end;

            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * 20) + 1);

            local Y = math.clamp(Count * 20, 0, MAX_DROPDOWN_ITEMS * 20) + 1;
            RecalculateListSize(Y);
        end;

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues;
            end;

            Dropdown:BuildDropdownList();
        end;

        function Dropdown:OpenDropdown()
            ListOuter.Visible = true;
            Library.OpenedFrames[ListOuter] = true;
            DropdownArrow.Rotation = 180;
        end;

        function Dropdown:CloseDropdown()
            ListOuter.Visible = false;
            Library.OpenedFrames[ListOuter] = nil;
            DropdownArrow.Rotation = 0;
        end;

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func;
            Func(Dropdown.Value);
        end;

        function Dropdown:SetValue(Val)
            if Dropdown.Multi then
                local nTable = {};

                for Value, Bool in next, Val do
                    if table.find(Dropdown.Values, Value) then
                        nTable[Value] = true
                    end;
                end;

                Dropdown.Value = nTable;
            else
                if (not Val) then
                    Dropdown.Value = nil;
                elseif table.find(Dropdown.Values, Val) then
                    Dropdown.Value = Val;
                end;
            end;

            Dropdown:BuildDropdownList();

            Library:SafeCallback(Dropdown.Callback, Dropdown.Value);
            Library:SafeCallback(Dropdown.Changed, Dropdown.Value);
        end;

        DropdownOuter.InputBegan:Connect(function(Input)
            if not Dropdown.Disabled and Library:IsClick(Input) and not Library:MouseIsOverOpenedFrame() then
                if ListOuter.Visible then
                    Dropdown:CloseDropdown();
                else
                    Dropdown:OpenDropdown();
                end;
            end;
        end);

        InputService.InputBegan:Connect(function(Input)
            if Library:IsClick(Input) then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize;

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown();
                end;
            end;
        end);

        Dropdown:BuildDropdownList();
        Dropdown:Display();

        local Defaults = {}

        if type(Info.Default) == 'string' then
            local Idx = table.find(Dropdown.Values, Info.Default)
            if Idx then
                table.insert(Defaults, Idx)
            end
        elseif type(Info.Default) == 'table' then
            for _, Value in next, Info.Default do
                local Idx = table.find(Dropdown.Values, Value)
                if Idx then
                    table.insert(Defaults, Idx)
                end
            end
        elseif type(Info.Default) == 'number' and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index];
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList();
            Dropdown:Display();
        end

        Groupbox:AddBlank(Info.BlankSize or 5);
        Groupbox:Resize();

        Options[Idx] = Dropdown;

        return Dropdown;
    end;

    function Funcs:AddDependencyBox()
        local Depbox = {
            Dependencies = {};
        };
        
        local Groupbox = self;
        local Container = Groupbox.Container;

        local Holder = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, 0);
            Visible = false;
            Parent = Container;
        });

        local Frame = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Visible = true;
            Parent = Holder;
        });

        local Layout = Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Frame;
        });

        function Depbox:Resize()
            Holder.Size = UDim2.new(1, 0, 0, Layout.AbsoluteContentSize.Y);
            Groupbox:Resize();
        end;

        Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
            Depbox:Resize();
        end);

        Holder:GetPropertyChangedSignal('Visible'):Connect(function()
            Depbox:Resize();
        end);

        function Depbox:Update()
            for _, Dependency in next, Depbox.Dependencies do
                local Elem = Dependency[1];
                local Value = Dependency[2];

                if (Elem.Type == 'Toggle' and Elem.Value ~= Value) or (Elem.Type == 'Dropdown' and ((Elem.Multi and not Elem.Value[Value]) or (not Elem.Multi and Elem.Value ~= Value))) then
                    Holder.Visible = false;
                    Depbox:Resize();
                    return;
                end;
            end;

            Holder.Visible = true;
            Depbox:Resize();
        end;

        function Depbox:SetupDependencies(Dependencies)
            for _, Dependency in next, Dependencies do
                assert(type(Dependency) == 'table', 'SetupDependencies: Dependency is not of type `table`.');
                assert(Dependency[1], 'SetupDependencies: Dependency is missing element argument.');
                assert(Dependency[2] ~= nil, 'SetupDependencies: Dependency is missing value argument.');
            end;

            Depbox.Dependencies = Dependencies;
            Depbox:Update();
        end;

        Depbox.Container = Frame;

        setmetatable(Depbox, BaseGroupbox);

        table.insert(Library.DependencyBoxes, Depbox);

        return Depbox;
    end;

    BaseGroupbox.__index = Funcs;
    BaseGroupbox.__namecall = function(Table, Key, ...)
        return Funcs[Key](...);
    end;
end;

-- < Create other UI elements >
do
    Library.NotificationArea = Library:Create('Frame', {
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 0, 0, 40);
        Size = UDim2.new(0, 300, 0, 200);
        ZIndex = 100;
        Parent = ScreenGui;
    });

    Library:Create('UIListLayout', {
        Padding = UDim.new(0, 4);
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Library.NotificationArea;
    });

    local WatermarkOuter = Library:Create('Frame', {
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 100, 0, -25);
        Size = UDim2.new(0, 213, 0, 20);
        ZIndex = 200;
        Visible = false;
        Parent = ScreenGui;
    });

    local WatermarkInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 201;
        Parent = WatermarkOuter;
    });

    Library:AddToRegistry(WatermarkInner, {
        BorderColor3 = 'AccentColor';
    });

    local InnerFrame = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1);
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 202;
        Parent = WatermarkInner;
    });

    local Gradient = Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        });
        Rotation = -90;
        Parent = InnerFrame;
    });

    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
        end
    });

    local WatermarkLabel = Library:CreateLabel({
        Position = UDim2.new(0, 5, 0, 0);
        Size = UDim2.new(1, -4, 1, 0);
        TextSize = 14;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 203;
        Parent = InnerFrame;
    });

    Library.Watermark = WatermarkOuter;
    Library.WatermarkText = WatermarkLabel;
    Library:MakeDraggable(Library.Watermark);



    local KeybindOuter = Library:Create('Frame', {
        AnchorPoint = Vector2.new(0, 0.5);
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 10, 0.5, 0);
        Size = UDim2.new(0, 210, 0, 20);
        Visible = false;
        ZIndex = 100;
        Parent = ScreenGui;
    });

    local KeybindInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = KeybindOuter;
    });

    Library:AddToRegistry(KeybindInner, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    }, true);

    local ColorFrame = Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Size = UDim2.new(1, 0, 0, 2);
        ZIndex = 102;
        Parent = KeybindInner;
    });

    Library:AddToRegistry(ColorFrame, {
        BackgroundColor3 = 'AccentColor';
    }, true);

    local KeybindLabel = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 20);
        Position = UDim2.fromOffset(5, 2),
        TextXAlignment = Enum.TextXAlignment.Left,

        Text = 'Keybinds';
        ZIndex = 104;
        Parent = KeybindInner;
    });

    local KeybindContainer = Library:Create('Frame', {
        BackgroundTransparency = 1;
        Size = UDim2.new(1, 0, 1, -20);
        Position = UDim2.new(0, 0, 0, 20);
        ZIndex = 1;
        Parent = KeybindInner;
    });

    Library:Create('UIListLayout', {
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = KeybindContainer;
    });

    Library:Create('UIPadding', {
        PaddingLeft = UDim.new(0, 5),
        Parent = KeybindContainer,
    })

    Library.KeybindFrame = KeybindOuter;
    Library.KeybindContainer = KeybindContainer;
    Library:MakeDraggable(KeybindOuter);
end;

function Library:SetWatermarkVisibility(Bool)
    Library.Watermark.Visible = Bool;
end;

function Library:SetWatermark(Text)
    local X, Y = Library:GetTextBounds(Text, Library.Font, 14);
    Library.Watermark.Size = UDim2.new(0, X + 15, 0, (Y * 1.5) + 3);
    Library:SetWatermarkVisibility(true)

    Library.WatermarkText.Text = Text;
end;

function Library:Notify(Text, Time)
    local XSize, YSize = Library:GetTextBounds(Text, Library.Font, 14);

    YSize = YSize + 7

    local NotifyOuter = Library:Create('Frame', {
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 100, 0, 10);
        Size = UDim2.new(0, 0, 0, YSize);
        ClipsDescendants = true;
        ZIndex = 100;
        Parent = Library.NotificationArea;
    });

    local NotifyInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = NotifyOuter;
    });

    Library:AddToRegistry(NotifyInner, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    }, true);

    local InnerFrame = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1);
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 102;
        Parent = NotifyInner;
    });

    local Gradient = Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        });
        Rotation = -90;
        Parent = InnerFrame;
    });

    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
        end
    });

    local NotifyLabel = Library:CreateLabel({
        Position = UDim2.new(0, 4, 0, 0);
        Size = UDim2.new(1, -4, 1, 0);
        Text = Text;
        TextXAlignment = Enum.TextXAlignment.Left;
        TextSize = 14;
        ZIndex = 103;
        Parent = InnerFrame;
    });

    local LeftColor = Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Position = UDim2.new(0, -1, 0, -1);
        Size = UDim2.new(0, 3, 1, 2);
        ZIndex = 104;
        Parent = NotifyOuter;
    });

    Library:AddToRegistry(LeftColor, {
        BackgroundColor3 = 'AccentColor';
    }, true);

    pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, XSize + 8 + 4, 0, YSize), 'Out', 'Quad', 0.4, true);

    task.spawn(function()
        wait(Time or 5);

        pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, 0, 0, YSize), 'Out', 'Quad', 0.4, true);

        wait(0.4);

        NotifyOuter:Destroy();
    end);
end;

function Library:CreateWindow(...)
    local Arguments = { ... }
    local Config = { AnchorPoint = Vector2.zero }

    if type(...) == 'table' then
        Config = ...;
    else
        Config.Title = Arguments[1]
        Config.AutoShow = Arguments[2] or false;
    end

    if type(Config.Title) ~= 'string' then Config.Title = 'No title' end
    if type(Config.TabPadding) ~= 'number' then Config.TabPadding = 0 end
    if type(Config.MenuFadeTime) ~= 'number' then Config.MenuFadeTime = 0.2 end

    if typeof(Config.Position) ~= 'UDim2' then Config.Position = UDim2.fromOffset(175, 50) end
    if typeof(Config.Size) ~= 'UDim2' then Config.Size = UDim2.fromOffset(550, 600) end

    if Config.Center then
        Config.AnchorPoint = Vector2.new(0.5, 0.5)
        Config.Position = UDim2.fromScale(0.5, 0.5)
    end

    local Window = {
        Tabs = {};
    };

    local Outer = Library:Create('Frame', {
        AnchorPoint = Config.AnchorPoint,
        BackgroundColor3 = Color3.new(0, 0, 0);
        BorderSizePixel = 0;
        Position = Config.Position,
        Size = Config.Size,
        Visible = false;
        ZIndex = 1;
        Parent = ScreenGui;
    });

    Library:MakeDraggable(Outer, 25);

    local Inner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 1;
        Parent = Outer;
    });

    Library:AddToRegistry(Inner, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'AccentColor';
    });

    local WindowLabel = Library:CreateLabel({
        Position = UDim2.new(0, 7, 0, 0);
        Size = UDim2.new(0, 0, 0, 25);
        Text = Config.Title or '';
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 1;
        Parent = Inner;
    });

    local MainSectionOuter = Library:Create('Frame', {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 25);
        Size = UDim2.new(1, -16, 1, -33);
        ZIndex = 1;
        Parent = Inner;
    });

    Library:AddToRegistry(MainSectionOuter, {
        BackgroundColor3 = 'BackgroundColor';
        BorderColor3 = 'OutlineColor';
    });

    local MainSectionInner = Library:Create('Frame', {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Color3.new(0, 0, 0);
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 0, 0, 0);
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 1;
        Parent = MainSectionOuter;
    });

    Library:AddToRegistry(MainSectionInner, {
        BackgroundColor3 = 'BackgroundColor';
    });

    local TabArea = Library:Create('Frame', {
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 8, 0, 8);
        Size = UDim2.new(1, -16, 0, 21);
        ZIndex = 1;
        Parent = MainSectionInner;
    });

    local TabListLayout = Library:Create('UIListLayout', {
        Padding = UDim.new(0, Config.TabPadding);
        FillDirection = Enum.FillDirection.Horizontal;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = TabArea;
    });

    local TabContainer = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 30);
        Size = UDim2.new(1, -16, 1, -38);
        ZIndex = 2;
        Parent = MainSectionInner;
    });
    

    Library:AddToRegistry(TabContainer, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    });

    function Window:SetWindowTitle(Title)
        WindowLabel.Text = Title;
    end;

    function Window:AddTab(Name)
        local Tab = {
            Groupboxes = {};
            Tabboxes = {};
        };

        local TabButtonWidth = Library:GetTextBounds(Name, Library.Font, 16);

        local TabButton = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            Size = UDim2.new(0, TabButtonWidth + 8 + 4, 1, 0);
            ZIndex = 1;
            Parent = TabArea;
        });

        Library:AddToRegistry(TabButton, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });

        local TabButtonLabel = Library:CreateLabel({
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, -1);
            Text = Name;
            ZIndex = 1;
            Parent = TabButton;
        });

        local Blocker = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 0, 1, 0);
            Size = UDim2.new(1, 0, 0, 1);
            BackgroundTransparency = 1;
            ZIndex = 3;
            Parent = TabButton;
        });

        Library:AddToRegistry(Blocker, {
            BackgroundColor3 = 'MainColor';
        });

        local TabFrame = Library:Create('Frame', {
            Name = 'TabFrame',
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            Visible = false;
            ZIndex = 2;
            Parent = TabContainer;
        });

        local LeftSide = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 8 - 1, 0, 8 - 1);
            Size = UDim2.new(0.5, -12 + 2, 0, 507 + 2);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = '';
            TopImage = '';
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        });

        local RightSide = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0.5, 4 + 1, 0, 8 - 1);
            Size = UDim2.new(0.5, -12 + 2, 0, 507 + 2);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = '';
            TopImage = '';
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        });

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = LeftSide;
        });

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = RightSide;
        });

        for _, Side in next, { LeftSide, RightSide } do
            Side:WaitForChild('UIListLayout'):GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                Side.CanvasSize = UDim2.fromOffset(0, Side.UIListLayout.AbsoluteContentSize.Y);
            end);
        end;

        function Tab:ShowTab()
            for _, Tab in next, Window.Tabs do
                Tab:HideTab();
            end;

            Blocker.BackgroundTransparency = 0;
            TabButton.BackgroundColor3 = Library.MainColor;
            Library.RegistryMap[TabButton].Properties.BackgroundColor3 = 'MainColor';
            TabFrame.Visible = true;
        end;

        function Tab:HideTab()
            Blocker.BackgroundTransparency = 1;
            TabButton.BackgroundColor3 = Library.BackgroundColor;
            Library.RegistryMap[TabButton].Properties.BackgroundColor3 = 'BackgroundColor';
            TabFrame.Visible = false;
        end;

        function Tab:SetLayoutOrder(Position)
            TabButton.LayoutOrder = Position;
            TabListLayout:ApplyLayout();
        end;

        function Tab:AddGroupbox(Info)
            local Groupbox = {};

            local BoxOuter = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 507 + 2);
                ZIndex = 2;
                Parent = Info.Side == 1 and LeftSide or RightSide;
            });

            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = 'BackgroundColor';
                BorderColor3 = 'OutlineColor';
            });

            local BoxInner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            });

            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = 'BackgroundColor';
            });

            local Highlight = Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 5;
                Parent = BoxInner;
            });

            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = 'AccentColor';
            });

            local GroupboxLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 18);
                Position = UDim2.new(0, 4, 0, 2);
                TextSize = 14;
                Text = Info.Name;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 5;
                Parent = BoxInner;
            });

            local Container = Library:Create('Frame', {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 4, 0, 20);
                Size = UDim2.new(1, -4, 1, -20);
                ZIndex = 1;
                Parent = BoxInner;
            });

            Library:Create('UIListLayout', {
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Container;
            });

            function Groupbox:Resize()
                local Size = 0;

                for _, Element in next, Groupbox.Container:GetChildren() do
                    if (not Element:IsA('UIListLayout')) and Element.Visible then
                        Size = Size + Element.Size.Y.Offset;
                    end;
                end;

                BoxOuter.Size = UDim2.new(1, 0, 0, 20 + Size + 2 + 2);
            end;

            Groupbox.Container = Container;
            setmetatable(Groupbox, BaseGroupbox);

            Groupbox:AddBlank(3);
            Groupbox:Resize();

            Tab.Groupboxes[Info.Name] = Groupbox;

            return Groupbox;
        end;

        function Tab:AddLeftGroupbox(Name)
            return Tab:AddGroupbox({ Side = 1; Name = Name; });
        end;

        function Tab:AddRightGroupbox(Name)
            return Tab:AddGroupbox({ Side = 2; Name = Name; });
        end;

        function Tab:AddTabbox(Info)
            local Tabbox = {
                Tabs = {};
            };

            local BoxOuter = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 0);
                ZIndex = 2;
                Parent = Info.Side == 1 and LeftSide or RightSide;
            });

            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = 'BackgroundColor';
                BorderColor3 = 'OutlineColor';
            });

            local BoxInner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            });

            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = 'BackgroundColor';
            });

            local Highlight = Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 10;
                Parent = BoxInner;
            });

            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = 'AccentColor';
            });

            local TabboxButtons = Library:Create('Frame', {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 0, 1);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 5;
                Parent = BoxInner;
            });

            Library:Create('UIListLayout', {
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Left;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TabboxButtons;
            });

            function Tabbox:AddTab(Name)
                local Tab = {};

                local Button = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Color3.new(0, 0, 0);
                    Size = UDim2.new(0.5, 0, 1, 0);
                    ZIndex = 6;
                    Parent = TabboxButtons;
                });

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = 'MainColor';
                });

                local ButtonLabel = Library:CreateLabel({
                    Size = UDim2.new(1, 0, 1, 0);
                    TextSize = 14;
                    Text = Name;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = 7;
                    Parent = Button;
                });

                local Block = Library:Create('Frame', {
                    BackgroundColor3 = Library.BackgroundColor;
                    BorderSizePixel = 0;
                    Position = UDim2.new(0, 0, 1, 0);
                    Size = UDim2.new(1, 0, 0, 1);
                    Visible = false;
                    ZIndex = 9;
                    Parent = Button;
                });

                Library:AddToRegistry(Block, {
                    BackgroundColor3 = 'BackgroundColor';
                });

                local Container = Library:Create('Frame', {
                    BackgroundTransparency = 1;
                    Position = UDim2.new(0, 4, 0, 20);
                    Size = UDim2.new(1, -4, 1, -20);
                    ZIndex = 1;
                    Visible = false;
                    Parent = BoxInner;
                });

                Library:Create('UIListLayout', {
                    FillDirection = Enum.FillDirection.Vertical;
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    Parent = Container;
                });

                function Tab:Show()
                    for _, Tab in next, Tabbox.Tabs do
                        Tab:Hide();
                    end;

                    Container.Visible = true;
                    Block.Visible = true;

                    Button.BackgroundColor3 = Library.BackgroundColor;
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = 'BackgroundColor';

                    Tab:Resize();
                end;

                function Tab:Hide()
                    Container.Visible = false;
                    Block.Visible = false;

                    Button.BackgroundColor3 = Library.MainColor;
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = 'MainColor';
                end;

                function Tab:Resize()
                    local TabCount = 0;

                    for _, Tab in next, Tabbox.Tabs do
                        TabCount = TabCount + 1;
                    end;

                    for _, Button in next, TabboxButtons:GetChildren() do
                        if not Button:IsA('UIListLayout') then
                            Button.Size = UDim2.new(1 / TabCount, 0, 1, 0);
                        end;
                    end;

                    if (not Container.Visible) then
                        return;
                    end;

                    local Size = 0;

                    for _, Element in next, Tab.Container:GetChildren() do
                        if (not Element:IsA('UIListLayout')) and Element.Visible then
                            Size = Size + Element.Size.Y.Offset;
                        end;
                    end;

                    BoxOuter.Size = UDim2.new(1, 0, 0, 20 + Size + 2 + 2);
                end;

                Button.InputBegan:Connect(function(Input)
                    if Library:IsClick(Input) and not Library:MouseIsOverOpenedFrame() then
                        Tab:Show();
                        Tab:Resize();
                    end;
                end);

                Tab.Container = Container;
                Tabbox.Tabs[Name] = Tab;

                setmetatable(Tab, BaseGroupbox);

                Tab:AddBlank(3);
                Tab:Resize();

                -- Show first tab (number is 2 cus of the UIListLayout that also sits in that instance)
                if #TabboxButtons:GetChildren() == 2 then
                    Tab:Show();
                end;

                return Tab;
            end;

            Tab.Tabboxes[Info.Name or ''] = Tabbox;

            return Tabbox;
        end;

        function Tab:AddLeftTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 1; });
        end;

        function Tab:AddRightTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 2; });
        end;

        TabButton.InputBegan:Connect(function(Input)
            if Library:IsClick(Input) then
                Tab:ShowTab();
            end;
        end);

        -- This was the first tab added, so we show it by default.
        if #TabContainer:GetChildren() == 1 then
            Tab:ShowTab();
        end;

        Window.Tabs[Name] = Tab;
        return Tab;
    end;

    local ModalElement = Library:Create('TextButton', {
        BackgroundTransparency = 1;
        Size = UDim2.new(0, 0, 0, 0);
        Visible = true;
        Text = '';
        Modal = false;
        Parent = ScreenGui;
    });

    local TransparencyCache = {};
    local Toggled = false;
    local Fading = false;

    function Library:Toggle()
        if Fading then
            return;
        end;

        local FadeTime = Config.MenuFadeTime;
        Fading = true;
        Toggled = (not Toggled);
        ModalElement.Modal = Toggled;

        if Toggled then
            -- A bit scuffed, but if we're going from not toggled -> toggled we want to show the frame immediately so that the fade is visible.
            Outer.Visible = true;

            task.spawn(function()
                -- TODO: add cursor fade?
                local State = InputService.MouseIconEnabled;

                if InputService.TouchEnabled and not InputService.KeyboardEnabled then return end

                local Cursor = Drawing.new('Triangle');
                Cursor.Thickness = 1;
                Cursor.Filled = true;
                Cursor.Visible = true;

                local CursorOutline = Drawing.new('Triangle');
                CursorOutline.Thickness = 1;
                CursorOutline.Filled = false;
                CursorOutline.Color = Color3.new(0, 0, 0);
                CursorOutline.Visible = true;

                while Toggled and ScreenGui.Parent and Library.ShowCustomCursor and not (InputService.TouchEnabled and not InputService.KeyboardEnabled) do
                    InputService.MouseIconEnabled = false;

                    local mPos = InputService:GetMouseLocation();

                    Cursor.Color = Library.AccentColor;

                    Cursor.PointA = Vector2.new(mPos.X, mPos.Y);
                    Cursor.PointB = Vector2.new(mPos.X + 16, mPos.Y + 6);
                    Cursor.PointC = Vector2.new(mPos.X + 6, mPos.Y + 16);

                    CursorOutline.PointA = Cursor.PointA;
                    CursorOutline.PointB = Cursor.PointB;
                    CursorOutline.PointC = Cursor.PointC;

                    RenderStepped:Wait();
                end;

                InputService.MouseIconEnabled = State;

                Cursor:Remove();
                CursorOutline:Remove();
            end);
        end;

        for _, Desc in next, Outer:GetDescendants() do
            local Properties = {};

            if Desc:IsA('ImageLabel') then
                table.insert(Properties, 'ImageTransparency');
                table.insert(Properties, 'BackgroundTransparency');
            elseif Desc:IsA('TextLabel') or Desc:IsA('TextBox') then
                table.insert(Properties, 'TextTransparency');
            elseif Desc:IsA('Frame') or Desc:IsA('ScrollingFrame') then
                table.insert(Properties, 'BackgroundTransparency');
            elseif Desc:IsA('UIStroke') then
                table.insert(Properties, 'Transparency');
            end;

            local Cache = TransparencyCache[Desc];

            if (not Cache) then
                Cache = {};
                TransparencyCache[Desc] = Cache;
            end;

            for _, Prop in next, Properties do
                if not Cache[Prop] then
                    Cache[Prop] = Desc[Prop];
                end;

                if Cache[Prop] == 1 then
                    continue;
                end;

                TweenService:Create(Desc, TweenInfo.new(FadeTime, Enum.EasingStyle.Linear), { [Prop] = Toggled and Cache[Prop] or 1 }):Play();
            end;
        end;

        task.wait(FadeTime);

        Outer.Visible = Toggled;

        Fading = false;
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input, Processed)
        if type(Library.ToggleKeybind) == 'table' and Library.ToggleKeybind.Type == 'KeyPicker' then
            if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Library.ToggleKeybind.Value then
                task.spawn(Library.Toggle)
            end
        elseif typeof(Library.ToggleKeybind) == 'EnumItem' then
            if Input.KeyCode == Library.ToggleKeybind and not Processed then task.spawn(Library.Toggle) end
        elseif Input.KeyCode == Enum.KeyCode.RightControl or (Input.KeyCode == Enum.KeyCode.RightShift and (not Processed)) then
            task.spawn(Library.Toggle)
        end
    end))

    if Config.AutoShow then task.spawn(Library.Toggle) end

    Window.Holder = Outer;

    return Window;
end;

local function OnPlayerChange()

    for _, Value in next, Options do
        if Value.Type == 'Dropdown' and Value.SpecialType == 'Player' then
            Value:SetValues(Library:GetPlayerList(Value));
        end;
    end;
end;

Library:GiveSignal(Players.PlayerAdded:Connect(OnPlayerChange));
Library:GiveSignal(Players.PlayerRemoving:Connect(OnPlayerChange));

do
    local Elements, Addons = BaseGroupbox.__index, BaseAddons.__index
    local Unloaders = {}
    local Blank = function() end
    local Players = game:GetService('Players')

    Library.Toggles, Library.Options = Toggles, Options
    Library.Buttons, Library.Labels, Library.Tabs = {}, {}, {}
    Library.Unloaded = false
    Library.ShowCustomCursor = true
    Library.DraggableCount = 0

    local Names = { DarkColor = 'Black', RedColor = 'RiskColor', Red = 'RiskColor', DestructiveColor = 'RiskColor' }
    Library.Scheme = setmetatable({}, {
        __index = function(_, Key)
            if Key == 'WhiteColor' then return Color3.new(1, 1, 1) end
            return Library[Names[Key] or Key]
        end,
        __newindex = function(_, Key, Value)
            Library[Names[Key] or Key] = Value
            if Key == 'AccentColor' then Library.AccentColorDark = Library:GetDarkerColor(Value) end
        end,
    })

    local function Strip(Text) return (tostring(Text):gsub('<%/?%a[^<>]*>', '')) end
    local function Rich(Text) return tostring(Text):match('<%/?%a[^<>]*>') ~= nil end
    local function SideIndex(Side) return (Side == 2 or Side == 'Right') and 2 or 1 end
    local function Copy(Info) return type(Info) == 'table' and table.clone(Info) or {} end

    local function Snapshot(Parent)
        local Set = {}
        for _, Child in next, Parent:GetChildren() do Set[Child] = true end
        return Set
    end

    local function Added(Parent, Before)
        local List = {}
        for _, Child in next, Parent:GetChildren() do
            if not Before[Child] then table.insert(List, Child) end
        end
        return List
    end

    local function Capture(Box, Create)
        local Before = Snapshot(Box.Container)
        local Element = Create()
        return Element, Added(Box.Container, Before)
    end

    local function Find(Frames, Class)
        local List = {}
        for _, Frame in next, Frames do
            if Frame:IsA(Class) then table.insert(List, Frame) end
            for _, Child in next, Frame:GetDescendants() do
                if Child:IsA(Class) then table.insert(List, Child) end
            end
        end
        return List
    end

    local function Dim(Labels, Disabled)
        for _, Label in next, Labels do
            local Data = Library.RegistryMap[Label]
            local Color = Disabled and Library:GetDarkerColor(Library.FontColor) or Library.FontColor
            if Data then
                Data.Properties.TextColor3 = Disabled and function() return Library:GetDarkerColor(Library.FontColor) end or 'FontColor'
            end
            Label.TextColor3 = Color
        end
    end

    local function Decorate(Element, Box, Frames, OnDestroy)
        Element.Visible, Element.Groupbox, Element.Frames = true, Box, Frames

        function Element:SetVisible(Visible)
            Element.Visible = Visible
            for _, Frame in next, Frames do Frame.Visible = Visible end
            Box:Resize()
        end

        function Element:Destroy()
            if Element.Destroyed then return end
            Element.Destroyed = true
            for _, Frame in next, Frames do Frame:Destroy() end
            if OnDestroy then OnDestroy() end
            Box:Resize()
        end
    end

    local function Finish(Element, Info, Labels)
        Element.Changed = Element.Changed or Blank
        function Element:AddSettings()
            local Settings = Element.Groupbox:AddDependencyBox()
            Settings:SetupDependencies({})
            return Settings
        end
        function Element:RunChanged(...)
            Library:SafeCallback(Element.Callback, Element.Value, ...)
            Library:SafeCallback(Element.Changed, Element.Value, ...)
        end
        function Element:SetDisabled(Disabled)
            Element.Disabled = Disabled
            Dim(Labels, Disabled)
        end
        if Info.Disabled then Element:SetDisabled(true) end
        if Info.Visible == false then Element:SetVisible(false) end
        return Element
    end

    local function Tip(Info)
        if Info.Disabled and Info.DisabledTooltip then Info.Tooltip = Info.DisabledTooltip end
    end

    local RawToggle = Elements.AddToggle
    function Elements:AddToggle(Idx, Info)
        Info = Copy(Info)
        Info.Text = Info.Text or tostring(Idx)
        Tip(Info)
        local Toggle, Frames = Capture(self, function() return RawToggle(self, Idx, Info) end)
        Decorate(Toggle, self, Frames, function() Toggles[Idx] = nil end)
        function Toggle:SetText(Text) Toggle.TextLabel.Text = Text end
        return Finish(Toggle, Info, { Toggle.TextLabel })
    end
    Elements.AddCheckbox = Elements.AddToggle

    local RawLabel = Elements.AddLabel
    function Elements:AddLabel(First, Second)
        local Idx, Text, Wrap, Visible
        if type(First) == 'table' or type(Second) == 'table' then
            local Params = type(First) == 'table' and First or Second
            Idx = type(First) == 'string' and First or Params.Idx
            Text, Wrap, Visible = Params.Text, Params.DoesWrap, Params.Visible
        else
            Text, Wrap = First, Second
        end
        Text = tostring(Text or '')
        if Text:find('\n') then Wrap = true end

        local Label, Frames = Capture(self, function() return RawLabel(self, Strip(Text), Wrap) end)
        local RawSetText = Label.SetText

        function Label:SetText(Value)
            Value = tostring(Value)
            Label.Text = Value
            RawSetText(Label, Strip(Value))
            if Rich(Value) then
                Label.TextLabel.RichText = true
                Label.TextLabel.Text = Value
            end
        end

        if Rich(Text) then
            Label.TextLabel.RichText = true
            Label.TextLabel.Text = Text
        end

        Label.Text = Text
        if not getmetatable(Label) then setmetatable(Label, BaseAddons) end
        Decorate(Label, self, Frames)
        Label.Display = Blank
        if Idx then Library.Labels[Idx] = Label else table.insert(Library.Labels, Label) end
        if Visible == false then Label:SetVisible(false) end
        return Label
    end

    local function WrapButton(Button, Params, Box, Frames)
        Decorate(Button, Box, Frames)
        function Button:AddKeyPicker(Idx, Info)
            Info = Copy(Info)
            Info.Mode, Info.Modes, Info.SyncToggleState = 'Press', { 'Press' }, false
            local Extra = Info.Callback
            Info.Callback = function()
                if not Button.Disabled then Library:SafeCallback(Params.Func, true) end
                if Extra then Extra() end
            end
            setmetatable({ TextLabel = Button.Label, Addons = {} }, BaseAddons):AddKeyPicker(Idx, Info)
            return Button
        end
        Button.SetIcon, Button.UpdateColors = Blank, Blank
        function Button:SetText(Text) Button.Text = Text; Button.Label.Text = Text end

        local RawSub = Button.AddButton
        if RawSub then
            function Button:AddButton(First, Second)
                local Sub = type(First) == 'table' and table.clone(First) or { Text = First, Func = Second }
                Sub.Func = Sub.Func or Blank
                local SubButton = RawSub(Button, Sub)
                WrapButton(SubButton, Sub, Box, { SubButton.Outer })
                return SubButton
            end
        end

        table.insert(Library.Buttons, Button)
        Finish(Button, Params, { Button.Label })
        if Params.Disabled and Params.DisabledTooltip then Library:AddToolTip(Params.DisabledTooltip, Button.Outer) end

        if Params.Risky then
            Library.RegistryMap[Button.Label].Properties.TextColor3 = 'RiskColor'
            Button.Label.TextColor3 = Library.RiskColor
        end
    end

    local RawButton = Elements.AddButton
    function Elements:AddButton(First, Second)
        local Params = type(First) == 'table' and table.clone(First) or { Text = First, Func = Second }
        Params.Func = Params.Func or Blank
        Params.Text = tostring(Params.Text or '')
        local Button, Frames = Capture(self, function() return RawButton(self, Params) end)
        WrapButton(Button, Params, self, Frames)
        return Button
    end

    local RawDivider = Elements.AddDivider
    function Elements:AddDivider(Params)
        local Text = type(Params) == 'table' and Params.Text or type(Params) == 'string' and Params or nil
        local Divider, Frames = Capture(self, function()
            if Text then RawLabel(self, Text) end
            RawDivider(self)
            return { Type = 'Divider' }
        end)
        Decorate(Divider, self, Frames)
        return Divider
    end

    local RawInput = Elements.AddInput
    function Elements:AddInput(Idx, Info)
        Info = Copy(Info)
        local HasText = Info.Text ~= nil and Info.Text ~= ''
        Info.Text = Info.Text or ''
        if Info.Default ~= nil then Info.Default = tostring(Info.Default) end
        Tip(Info)

        local Input, Frames = Capture(self, function() return RawInput(self, Idx, Info) end)
        local Box = Find(Frames, 'TextBox')[1]
        Decorate(Input, self, Frames, function() Options[Idx] = nil end)

        if not HasText then
            Frames[1].Visible = false
            self:Resize()
        end
        if Info.ClearTextOnFocus == false then Box.ClearTextOnFocus = false end

        local RawSet = Input.SetValue
        function Input:SetValue(Value)
            Value = tostring(Value or '')
            if Value == '' and Info.AllowEmpty == false then Value = tostring(Info.EmptyReset or '---') end
            if Info.VerifyValue and not Info.VerifyValue(Value) then
                Box.Text = Input.Value
                return
            end
            RawSet(Input, Value)
        end
        if Info.ClearTextOnBlur then
            Box.FocusLost:Connect(function(Enter)
                if not Enter and Info.Finished then Box.Text = Input.Value end
            end)
        end
        Input.UpdateColors = Blank
        function Input:SetText(Text) Frames[1].Text = Text end

        Finish(Input, Info, Find(Frames, 'TextLabel'))
        local RawDisable = Input.SetDisabled
        function Input:SetDisabled(Disabled)
            RawDisable(Input, Disabled)
            Box.TextEditable = not Disabled
        end
        if Info.Disabled then Box.TextEditable = false end
        return Input
    end

    local RawSlider = Elements.AddSlider
    function Elements:AddSlider(Idx, Info)
        Info = Copy(Info)
        Info.Text = Info.Text or tostring(Idx)
        Info.Min, Info.Max = Info.Min or 0, Info.Max or 100
        Info.Default = Info.Default or Info.Min
        Info.Rounding = Info.Rounding or 0
        if Info.Prefix then Info.Suffix = Info.Suffix or '' end
        Tip(Info)

        local Slider, Frames = Capture(self, function() return RawSlider(self, Idx, Info) end)
        Decorate(Slider, self, Frames, function() Options[Idx] = nil end)

        local RawDisplay = Slider.Display
        function Slider:Display()
            RawDisplay(Slider)
            local Label = Find(Frames, 'TextLabel')
            Label = Label[#Label]
            if Info.Prefix then
                Label.Text = (Info.Compact and (Info.Text .. ': ') or '') .. Info.Prefix .. Slider.Value .. Info.Suffix
            end
        end
        if Info.Prefix then Slider:Display() end

        function Slider:SetMin(Value) Slider.Min = Value; Slider:SetValue(math.max(Slider.Value, Value)); Slider:Display() end
        function Slider:SetMax(Value) Slider.Max = Value; Slider:SetValue(math.min(Slider.Value, Value)); Slider:Display() end
        function Slider:SetPrefix(Value) Info.Prefix = Value; Info.Suffix = Info.Suffix or ''; Slider:Display() end
        function Slider:SetSuffix(Value) Info.Suffix = Value; Slider:Display() end
        function Slider:SetText(Text)
            Info.Text = Text
            if not Info.Compact then Frames[1].Text = Text end
            Slider:Display()
        end

        return Finish(Slider, Info, Find(Frames, 'TextLabel'))
    end

    function Library:GetPlayerList(Info)
        local List = Players:GetPlayers()
        if Info and Info.ExcludeLocalPlayer then
            local Index = table.find(List, Players.LocalPlayer)
            if Index then table.remove(List, Index) end
        end
        table.sort(List, function(A, B) return A.Name < B.Name end)
        return List
    end

    function Library:GetTeamList()
        local List = game:GetService('Teams'):GetTeams()
        table.sort(List, function(A, B) return A.Name < B.Name end)
        return List
    end

    function Library:DropdownDivider(Title) return { Type = 'DropdownDivider', Text = Title } end

    local RawDropdown = Elements.AddDropdown
    function Elements:AddDropdown(Idx, Info)
        Info = Copy(Info)
        if not Info.SpecialType then
            Info.Values = Info.Values or {}
            if Info.Values[1] == nil and next(Info.Values) ~= nil then
                local Labels, Keys = Info.Values, {}
                for Key in next, Labels do table.insert(Keys, Key) end
                table.sort(Keys, function(A, B) return tostring(Labels[A]) < tostring(Labels[B]) end)
                Info.Labels, Info.Values = Labels, Keys
            end
        end
        if Info.Default == nil then Info.AllowNull = true end
        Tip(Info)

        local Dropdown, Frames = Capture(self, function() return RawDropdown(self, Idx, Info) end)
        Decorate(Dropdown, self, Frames, function() Options[Idx] = nil end)
        Dropdown.ExcludeLocalPlayer = Info.ExcludeLocalPlayer

        local function Resolve(Value)
            if Dropdown.SpecialType and type(Value) == 'string' then
                for _, Item in next, Dropdown.Values do
                    if tostring(Item) == Value then return Item end
                end
            end
            return Value
        end

        local RawSet = Dropdown.SetValue
        function Dropdown:SetValue(Value)
            if Dropdown.Multi then
                local Selected = {}
                for Key, State in next, Value or {} do
                    if type(Key) == 'number' then Selected[Resolve(State)] = true
                    elseif State then Selected[Resolve(Key)] = true end
                end
                RawSet(Dropdown, Selected)
            else
                RawSet(Dropdown, Resolve(Value))
            end
            Library:UpdateDependencyBoxes()
        end

        function Dropdown:AddValues(Values)
            local List = table.clone(Dropdown.Values)
            for _, Value in next, type(Values) == 'table' and Values or { Values } do table.insert(List, Value) end
            Dropdown:SetValues(List)
        end
        function Dropdown:SetText(Text) if not Info.Compact then Frames[1].Text = Text end end

        local function Widest()
            if not Info.AutoWidth then return end
            local Width = 0
            for _, Value in next, Dropdown.Values do
                if type(Value) ~= 'table' then
                    Width = math.max(Width, (Library:GetTextBounds(Library:DropdownText(Info, Value, false), Library.Font, 14)) + 16)
                end
            end
            Dropdown.ListWidth = Width
        end

        local RawSetValues = Dropdown.SetValues
        function Dropdown:SetValues(Values)
            Values = Values or {}
            if Values[1] == nil and next(Values) ~= nil and not Dropdown.SpecialType then
                local Keys = {}
                Info.Labels = Values
                for Key in next, Values do table.insert(Keys, Key) end
                table.sort(Keys, function(A, B) return tostring(Values[A]) < tostring(Values[B]) end)
                Values = Keys
            end
            if Dropdown.Multi then
                for Value in next, Dropdown.Value do
                    if not table.find(Values, Value) then Dropdown.Value[Value] = nil end
                end
            elseif Dropdown.Value ~= nil and not table.find(Values, Dropdown.Value) then
                Dropdown.Value = nil
            end
            Dropdown.Values = Values
            Widest()
            RawSetValues(Dropdown, Values)
            Dropdown:Display()
        end

        function Dropdown:SetDisabledValues(Values)
            Dropdown.DisabledValues = Values or {}
            Dropdown:BuildDropdownList()
        end
        function Dropdown:AddDisabledValues(Values)
            local List = table.clone(Dropdown.DisabledValues)
            for _, Value in next, type(Values) == 'table' and Values or { Values } do table.insert(List, Value) end
            Dropdown:SetDisabledValues(List)
        end
        function Dropdown:RefreshPool() Dropdown:BuildDropdownList() end
        function Dropdown:UpdateColors() Library:UpdateColorsUsingRegistry() end
        Dropdown.RecalculateListSize, Dropdown.SetDragSelect, Dropdown.SetValueImages, Dropdown.AddValueImages = Blank, Blank, Blank, Blank
        Dropdown.DisabledValues = Info.DisabledValues or {}
        Widest()
        if #Dropdown.DisabledValues > 0 or Info.AutoWidth then Dropdown:BuildDropdownList() end

        return Finish(Dropdown, Info, Find(Frames, 'TextLabel'))
    end

    local RawDepBox = Elements.AddDependencyBox
    function Elements:AddDependencyBox()
        local Box = RawDepBox(self)
        Box.Tab, Box.Side = self.Tab, self.Side
        function Box:Destroy()
            local Index = table.find(Library.DependencyBoxes, Box)
            if Index then table.remove(Library.DependencyBoxes, Index) end
            Box.Container.Parent:Destroy()
        end
        return Box
    end

    function Elements:AddDependencyGroupbox()
        local Box = self.Tab:AddGroupbox({ Side = self.Side, Name = '' })
        Box.Dependencies = {}

        function Box:Update()
            local Shown = #Box.Dependencies > 0
            for _, Dependency in next, Box.Dependencies do
                local Element, Value = Dependency[1], Dependency[2]
                if Element.Type == 'Dropdown' and Element.Multi then
                    Shown = Shown and Element.Value[Value] == true
                else
                    Shown = Shown and Element.Value == Value
                end
            end
            Box.Holder.Visible = Shown
        end

        function Box:SetupDependencies(Dependencies)
            Box.Dependencies = Dependencies
            Box:Update()
        end

        Box.Holder.Visible = false
        function Box:Destroy()
            local Index = table.find(Library.DependencyBoxes, Box)
            if Index then table.remove(Library.DependencyBoxes, Index) end
            Box.Holder:Destroy()
        end
        table.insert(Library.DependencyBoxes, Box)
        return Box
    end

    local function Framed(Box, Height, Class, Properties)
        local Outer, Inner, Child
        local Element, Frames = Capture(Box, function()
            Outer = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0); BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -4, 0, Height); ZIndex = 5; Parent = Box.Container;
            })
            Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor; BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset; Size = UDim2.new(1, 0, 1, 0); ZIndex = 6; Parent = Outer;
            })
            Library:AddToRegistry(Inner, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor' })
            if Class then
                Properties.BackgroundTransparency = 1
                Properties.Size = UDim2.new(1, 0, 1, 0)
                Properties.ZIndex = 7
                Properties.Parent = Inner
                Child = Library:Create(Class, Properties)
            end
            Box:AddBlank(5)
            return {}
        end)
        Decorate(Element, Box, Frames)
        Box:Resize()
        function Element:SetHeight(Value) Outer.Size = UDim2.new(1, -4, 0, Value); Box:Resize() end
        return Element, Child, Inner
    end

    function Elements:AddImage(Idx, Info)
        Info = Copy(Info)
        local Element, Image = Framed(self, Info.Height or 100, 'ImageLabel', { Image = Info.Image or ''; ScaleType = Info.ScaleType or Enum.ScaleType.Fit })
        function Element:SetImage(Value) Image.Image = Value end
        function Element:SetColor(Value) Image.ImageColor3 = Value end
        function Element:SetScaleType(Value) Image.ScaleType = Value end
        function Element:SetTransparency(Value) Image.ImageTransparency = Value end
        function Element:SetRectOffset(Value) Image.ImageRectOffset = Value end
        function Element:SetRectSize(Value) Image.ImageRectSize = Value end
        return Element
    end

    function Elements:AddVideo(Idx, Info)
        Info = Copy(Info)
        local Element, Video = Framed(self, Info.Height or 140, 'VideoFrame', { Video = Info.Video or ''; Looped = Info.Looped or false; Volume = Info.Volume or 0.5 })
        function Element:SetVideo(Value) Video.Video = Value end
        function Element:SetLooped(Value) Video.Looped = Value end
        function Element:SetVolume(Value) Video.Volume = Value end
        function Element:SetPlaying(Value) Video.Playing = Value end
        function Element:Play() Video.Playing = true end
        function Element:Pause() Video.Playing = false end
        Video.Playing = Info.Playing or false
        return Element
    end

    function Elements:AddViewport(Idx, Info)
        Info = Copy(Info)
        local Camera = Info.Camera or Instance.new('Camera')
        local Element, View = Framed(self, Info.Height or 200, 'ViewportFrame', { CurrentCamera = Camera })
        local Object
        function Element:SetObject(Value, Clone)
            if Object then Object:Destroy() end
            Object = Value and (Clone == false and Value or Value:Clone())
            if Object then Object.Parent = View end
        end
        function Element:SetCamera(Value) Camera = Value; View.CurrentCamera = Value end
        function Element:SetCameraCFrame(Value) Camera.CFrame = Value end
        function Element:GetCameraCFrame() return Camera.CFrame end
        function Element:SetFieldOfView(Value) Camera.FieldOfView = Value end
        local Distance = 8
        local function Target()
            if not Object then return Vector3.new(0, 0, 0) end
            if Object:IsA('Model') then return Object:GetPivot().Position end
            return Object.Position
        end
        function Element:SetDistance(Value)
            Distance = Value
            Camera.CFrame = CFrame.new(Target() - Camera.CFrame.LookVector * Value, Target())
        end
        function Element:GetDistance() return Distance end
        function Element:Zoom(Delta) Element:SetDistance(math.max(0.5, Distance - Delta)) end
        function Element:Rotate(Yaw, Pitch)
            local Offset = CFrame.Angles(0, math.rad(Yaw or 0), 0) * CFrame.Angles(math.rad(Pitch or 0), 0, 0)
            Camera.CFrame = CFrame.new(Target() + (Offset * Camera.CFrame.LookVector) * -Distance, Target())
        end
        function Element:LookAt(Position) Camera.CFrame = CFrame.new(Camera.CFrame.Position, Position or Target()) end
        Element.Focus = function() Element:SetDistance(Distance) end
        Element.SetInteractive = Blank
        if Info.Object then Element:SetObject(Info.Object, Info.Clone) end
        return Element
    end

    function Elements:AddUIPassthrough(Idx, Info)
        Info = Copy(Info)
        local Element, _, Inner = Framed(self, Info.Height or 24)
        local Current
        function Element:SetInstance(Value)
            if Current then Current.Parent = nil end
            Current = Value
            if Value then Value.Parent = Inner end
        end
        Element:SetInstance(Info.Instance)
        return Element
    end

    local RawColor, RawKey = Addons.AddColorPicker, Addons.AddKeyPicker

    local function Host(Element)
        local Label = Element.TextLabel
        if Label and not Label:FindFirstChildOfClass('UIListLayout') then
            Library:Create('UIListLayout', {
                Padding = UDim.new(0, 4); FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right; SortOrder = Enum.SortOrder.LayoutOrder; Parent = Label;
            })
        end
    end

    function Addons:AddColorPicker(Idx, Info)
        Info = Copy(Info)
        Info.Default = Info.Default or Color3.new(1, 1, 1)
        local Label = self.TextLabel
        Host(self)
        local Before, Floating = Snapshot(Label), Snapshot(ScreenGui)
        RawColor(self, Idx, Info)
        local Parts = Added(Label, Before)
        for _, Part in next, Added(ScreenGui, Floating) do table.insert(Parts, Part) end
        local Picker = Options[Idx]
        Picker.Changed = Picker.Changed or Blank
        function Picker:Update() Picker:Display() end
        function Picker:RunChanged()
            Library:SafeCallback(Picker.Callback, Picker.Value)
            Library:SafeCallback(Picker.Changed, Picker.Value)
        end
        function Picker:Destroy()
            for _, Part in next, Parts do Part:Destroy() end
            Options[Idx] = nil
        end
        return self
    end

    function Addons:AddKeyPicker(Idx, Info)
        Info = Copy(Info)
        Info.Default = Info.Default or 'None'
        Info.Text = Info.Text or tostring(Idx)
        if typeof(Info.Default) == 'EnumItem' then Info.Default = Info.Default.Name end
        if Info.Mode == 'Press' then Info.Modes = { 'Press' } end
        local Label = self.TextLabel
        Host(self)
        local Before, Floating, Listed = Snapshot(Label), Snapshot(ScreenGui), Snapshot(Library.KeybindContainer)
        RawKey(self, Idx, Info)
        local Parts = Added(Label, Before)
        local Entry = Added(Library.KeybindContainer, Listed)
        for _, Part in next, Added(ScreenGui, Floating) do table.insert(Parts, Part) end
        for _, Part in next, Entry do table.insert(Parts, Part) end
        local Picker = Options[Idx]
        local Shown = true
        local RawUpdate = Picker.Update
        function Picker:Update()
            RawUpdate(Picker)
            if not Shown then
                for _, Part in next, Entry do Part.Visible = false end
            end
        end
        function Picker:Display() Picker:Update() end
        function Picker:SetText(Text) Info.Text = Text; Picker:Update() end
        function Picker:SetMenuVisibility(Visible)
            Shown = Visible
            for _, Part in next, Entry do Part.Visible = Visible end
            Picker:Update()
        end
        function Picker:RunChanged()
            Library:SafeCallback(Picker.ChangedCallback, Picker.Value, Picker.Modifiers)
            Library:SafeCallback(Picker.Changed, Picker.Value, Picker.Modifiers)
        end
        function Picker:Destroy()
            Picker.Value = 'None'
            for _, Part in next, Parts do Part:Destroy() end
            Options[Idx] = nil
        end
        Picker.Modifiers = {}
        Picker.Changed, Picker.Clicked = Picker.Changed or Blank, Picker.Clicked or Blank
        if Info.DefaultModifiers then Picker:SetValue({ Picker.Value, Picker.Mode, Info.DefaultModifiers }) end
        return self
    end

    function Addons:AddSettings()
        local Box = self.Groupbox:AddDependencyBox()
        Box:SetupDependencies({})
        return Box
    end

    local RawNotify = Library.Notify
    function Library:Notify(Info, Time)
        local Data = type(Info) == 'table' and table.clone(Info) or { Description = tostring(Info), Time = Time }

        local function Compose()
            local function Tint(Value, Color)
                Value = tostring(Value)
                if not Color or Value == '' then return Value end
                return string.format('<font color="#%s">%s</font>', Color:ToHex(), Value)
            end
            local Text = Tint(Data.Description or '', Data.DescriptionColor)
            if Data.Title and Data.Title ~= '' then
                Text = Text == '' and Tint(Data.Title, Data.TitleColor) or (Tint(Data.Title, Data.TitleColor) .. ': ' .. Text)
            end
            if Data.Steps then Text = string.format('%s [%d/%d]', Text, Data.Step or 0, Data.Steps) end
            return Text
        end

        if Data.SoundId then
            local Sound = Instance.new('Sound')
            Sound.SoundId = type(Data.SoundId) == 'number' and ('rbxassetid://' .. Data.SoundId) or Data.SoundId
            Sound.Volume = Data.Volume or 1
            Sound.PlayOnRemove = true
            Sound.Parent = game:GetService('SoundService')
            Sound:Destroy()
        end
        local Persist = Data.Persist or Data.Steps ~= nil or typeof(Data.Time) == 'Instance'
        local Before = Snapshot(Library.NotificationArea)
        RawNotify(Library, Strip(Compose()), Persist and 1e9 or Data.Time)
        local Frame = Added(Library.NotificationArea, Before)[1]
        local Label = Find({ Frame }, 'TextLabel')[1]
        if Rich(Compose()) then Label.RichText = true; Label.Text = Compose() end

        local Notification = {}
        function Notification:Resize() end
        local function Refresh()
            if Notification.Destroyed then return end
            local X, Y = Library:GetTextBounds(Strip(Compose()), Library.Font, 14)
            Label.Text = Compose()
            Frame.Size = UDim2.new(0, X + 12, 0, Y + 7)
        end
        function Notification:ChangeTitle(Value) Data.Title = Value; Refresh() end
        function Notification:ChangeDescription(Value) Data.Description = Value; Refresh() end
        function Notification:ChangeStep(Value)
            if Data.Steps then Data.Step = math.clamp(Value, 0, Data.Steps); Refresh() end
        end
        function Notification:ChangeTotalSteps(Value) Data.Steps = Value; Refresh() end
        function Notification:Destroy() Notification.Destroyed = true; Frame:Destroy() end
        if typeof(Data.Time) == 'Instance' then Data.Time.Destroying:Connect(Notification.Destroy) end
        return Notification
    end

    function Library:CreateLoading(Info)
        Info = Info or {}
        local N = Library:Notify({ Title = Info.Title or 'Loading', Steps = Info.TotalSteps or 1 })
        return setmetatable({
            SetMessage = function(_, V) N:ChangeTitle(V) end,
            SetDescription = function(_, V) N:ChangeDescription(V) end,
            SetCurrentStep = function(_, V) N:ChangeStep(V) end,
            SetTotalSteps = function(_, V) N:ChangeTotalSteps(V) end,
            Destroy = function() N:Destroy() end,
        }, { __index = function() return Blank end })
    end

    function Library:AddDraggableLabel(Text)
        local Outer = Library.Watermark:Clone()
        local Inner = Outer:FindFirstChildOfClass('Frame')
        local Holder = Inner:FindFirstChildOfClass('Frame')
        local Label = Holder:FindFirstChildOfClass('TextLabel')

        Outer.Position = UDim2.new(0, 100, 0, -25 + 24 * Library.DraggableCount)
        Outer.Visible, Outer.Parent = true, ScreenGui
        Library.DraggableCount += 1
        Library:AddToRegistry(Inner, { BorderColor3 = 'AccentColor' })
        Library:AddToRegistry(Label, { TextColor3 = 'FontColor' })
        Library:MakeDraggable(Outer)

        local Draggable = { SetIcon = Blank, SetIconPosition = Blank }
        function Draggable:SetText(Value)
            Value = tostring(Value)
            local X, Y = Library:GetTextBounds(Strip(Value), Library.Font, 14)
            Outer.Size = UDim2.new(0, X + 15, 0, (Y * 1.5) + 3)
            if Rich(Value) then Label.RichText = true end
            Label.Text = Value
        end
        function Draggable:SetVisible(Visible) Outer.Visible = Visible end
        function Draggable:Destroy() Outer:Destroy() end
        Draggable:SetText(Text or '')
        return Draggable
    end

    function Library:AddDraggableButton(Text, Func)
        local Width = Library:GetTextBounds(tostring(Text), Library.Font, 14)
        local Holder = Library:Create('Frame', {
            BackgroundTransparency = 1; Position = UDim2.fromOffset(100, 60 + 26 * Library.DraggableCount);
            Size = UDim2.fromOffset(Width + 24, 20); ZIndex = 5; Parent = ScreenGui;
        })
        Library.DraggableCount += 1
        Library:MakeDraggable(Holder)

        local Draggable = {}
        local Fake = setmetatable({ Container = Holder, AddBlank = Blank, Resize = Blank }, BaseGroupbox)
        local Button = Fake:AddButton({ Text = tostring(Text), Func = function() Library:SafeCallback(Func, Draggable) end })
        function Draggable:SetText(Value) Button:SetText(Value) end
        function Draggable:Destroy() Holder:Destroy() end
        Draggable.Holder = Holder
        return Draggable
    end

    function Library:SetNotifySide(Side)
        local Area = Library.NotificationArea
        local Layout = Area:FindFirstChildOfClass('UIListLayout')
        local Right = Side == 'Right' or Side == 'TopRight' or Side == 'BottomRight'
        local Bottom = Side == 'BottomLeft' or Side == 'BottomRight'
        Area.AnchorPoint = Vector2.new(Right and 1 or 0, Bottom and 1 or 0)
        Area.Position = UDim2.new(Right and 1 or 0, 0, Bottom and 1 or 0, Bottom and -10 or 40)
        Layout.HorizontalAlignment = Right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left
        Layout.VerticalAlignment = Bottom and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top
    end

    function Library:SetDPIScale(Percent)
        local Scale = (tonumber(Percent) or 100) / 100
        Library.DPIScale = Scale
        local Targets = { Library.KeybindFrame, Library.Watermark, Library.NotificationArea }
        if Library.Window then table.insert(Targets, Library.Window.Holder) end
        for _, Target in next, Targets do
            local UIScale = Target:FindFirstChildOfClass('UIScale')
            if not UIScale and Scale ~= 1 then UIScale = Library:Create('UIScale', { Parent = Target }) end
            if UIScale then UIScale.Scale = Scale end
        end
    end

    function Library:SetFont(Value)
        local Face = typeof(Value) == 'Font'
        if not Face then Library.Font = Value end
        for _, Object in next, ScreenGui:GetDescendants() do
            if Object:IsA('TextLabel') or Object:IsA('TextButton') or Object:IsA('TextBox') then
                if Face then Object.FontFace = Value else Object.Font = Value end
            end
        end
    end

    local KeybindMenu = { Collapsed = false }

    function KeybindMenu:SetVisible(Visible) Library.KeybindFrame.Visible = Visible end
    function KeybindMenu:SetCollapsed(Collapsed)
        KeybindMenu.Collapsed = not not Collapsed
        Library.KeybindContainer.Visible = not KeybindMenu.Collapsed
    end
    function KeybindMenu:ToggleCollapsed() KeybindMenu:SetCollapsed(not KeybindMenu.Collapsed) end
    function KeybindMenu:Destroy() Library.KeybindFrame.Visible = false end
    KeybindMenu.SetVisibilityControl, KeybindMenu.SetSettingsOpen, KeybindMenu.ToggleSettings, KeybindMenu.RefreshSettings = Blank, Blank, Blank, Blank
    Library.KeybindMenu = KeybindMenu

    Library.AddTooltip = Library.AddToolTip
    Library.MouseIsOverFrame = Library.IsMouseOverFrame
    for _, Name in next, { 'GetIcon', 'GetCustomIcon', 'SetIconModule', 'UpdateSearch', 'UpdateAddons', 'SetBackgroundImage' } do
        Library[Name] = Blank
    end

    function Library:GetLighterColor(Color)
        local H, S, V = Color:ToHSV()
        return Color3.fromHSV(H, math.max(0, S - 0.1), math.min(1, V + 0.1))
    end


    local Modifiers = { LeftControl = 'Ctrl', RightControl = 'RCtrl', LeftShift = 'Shift', RightShift = 'RShift', LeftAlt = 'Alt', RightAlt = 'RAlt', Tab = 'Tab', CapsLock = 'Caps' }

    function Library:IsModifier(Key) return Modifiers[Key] ~= nil end

    function Library:HeldModifiers(Except)
        local List = {}
        for _, Name in next, { 'LeftControl', 'RightControl', 'LeftShift', 'RightShift', 'LeftAlt', 'RightAlt' } do
            if Name ~= Except and InputService:IsKeyDown(Enum.KeyCode[Name]) then table.insert(List, Name) end
        end
        return List
    end

    function Library:ModifiersHeld(List)
        for _, Name in next, List or {} do
            if not InputService:IsKeyDown(Enum.KeyCode[tostring(Name):gsub('Enum%.KeyCode%.', '')]) then return false end
        end
        return true
    end

    function Library:KeyText(Key, List)
        local Text = ''
        for _, Name in next, List or {} do Text = Text .. (Modifiers[Name] or tostring(Name)) .. '+' end
        return Text .. tostring(Key)
    end

    function Library:KeyAllowed(Info, Key)
        if Key == 'None' then return true end
        if Info.Blacklisted and table.find(Info.Blacklisted, Key) then return false end
        if Info.Whitelisted and #Info.Whitelisted > 0 and not table.find(Info.Whitelisted, Key) then return false end
        for _, Name in next, Library:HeldModifiers(Key) do
            if Info.BlacklistedModifiers and table.find(Info.BlacklistedModifiers, Name) then return false end
            if Info.WhitelistedModifiers and #Info.WhitelistedModifiers > 0 and not table.find(Info.WhitelistedModifiers, Name) then return false end
        end
        return true
    end

    function Library:DropdownText(Info, Value, Display)
        local Format = Info.FormatListValue
        if Display then Format = Info.FormatDisplayValue end
        Format = Format or Info.FormatValue
        if Format then return tostring(Format(Value)) end
        if Info.Labels and Info.Labels[Value] ~= nil then return tostring(Info.Labels[Value]) end
        return tostring(Value)
    end

    function Library:PromptSlider(Slider, Parent)
        local Box = Library:Create('TextBox', {
            BackgroundColor3 = Library.MainColor; BorderColor3 = Library.AccentColor; Size = UDim2.new(1, 0, 1, 0);
            Font = Library.Font; Text = tostring(Slider.Value); TextColor3 = Library.FontColor; TextSize = 14; ZIndex = 12; Parent = Parent;
        })
        Box:CaptureFocus()
        Box.FocusLost:Connect(function(Enter)
            local Number = tonumber(Box.Text)
            Box:Destroy()
            if Enter and Number then Slider:SetValue(Number) end
        end)
        return Box
    end

    local Floating
    local function Overlay()
        if not Floating then
            Floating = Instance.new('ScreenGui')
            Floating.ZIndexBehavior = Enum.ZIndexBehavior.Global
            Floating.DisplayOrder = 10
            Floating.Parent = game:GetService('CoreGui')
            table.insert(Unloaders, function() Floating:Destroy() end)
        end
        return Floating
    end

    function Library:ExtendPopOut(Object, Holder, Info)
        local Home, Order, Draggable = nil, 0, false
        Object.PopOutWidth, Object.MaxPopOutHeight = Info.PopOutWidth, Info.MaxPopOutHeight
        function Object:SetPoppedOut(State)
            State = not not State
            if State == (Object.PoppedOut == true) then return end
            Object.PoppedOut = State
            if State then
                Home, Order = Holder.Parent, Holder.LayoutOrder
                local Width = Object.PopOutWidth or Holder.AbsoluteSize.X
                Holder.Parent = Overlay()
                Holder.Position = UDim2.fromOffset(120, 120)
                Holder.Size = UDim2.fromOffset(Width, Holder.Size.Y.Offset)
                if not Draggable then Draggable = true; Library:MakeDraggable(Holder) end
            else
                Holder.Parent = Home
                Holder.LayoutOrder = Order
                Holder.Position = UDim2.new(0, 0, 0, 0)
                Holder.Size = UDim2.new(1, 0, 0, Holder.Size.Y.Offset)
            end
        end
        function Object:TogglePoppedOut() Object:SetPoppedOut(not Object.PoppedOut) end
        function Object:SetPopOutWidth(Value) Object.PopOutWidth = Value end
        function Object:SetMaxPopOutHeight(Value) Object.MaxPopOutHeight = Value end
    end

    function Library:NestTabbox(Parent, Info)
        if type(Info) ~= 'table' then Info = { Name = Info } end
        local Tabbox = Parent.Tab:AddTabbox({ Side = Parent.Side, Name = Info.Name })
        Tabbox.Holder.Parent = Parent.Container
        local Gap = Library:Create('Frame', { BackgroundTransparency = 1; Size = UDim2.new(1, 0, 0, 5); Parent = Parent.Container })
        Tabbox.Resized = function() Parent:Resize() end
        local RawDestroy = Tabbox.Destroy
        function Tabbox:Destroy() RawDestroy(Tabbox); Gap:Destroy(); Parent:Resize() end
        Parent:Resize()
        return Tabbox
    end

    function Library:ExtendBox(Box, Info)
        local RawResize = Box.Resize
        local Scroller

        function Box:Resize()
            RawResize(Box)
            if Box.PoppedOut then
                Box.Holder.Size = UDim2.fromOffset(Box.PopOutWidth or Box.Holder.AbsoluteSize.X, Box.Holder.Size.Y.Offset)
            end
            if Box.Collapsed then
                Box.Holder.Size = UDim2.new(Box.Holder.Size.X.Scale, Box.Holder.Size.X.Offset, 0, 24)
            elseif Scroller then
                local Full = Box.Holder.Size.Y.Offset
                local Content = Full - 24
                Box.Container.Size = UDim2.new(1, -4, 0, Content)
                Scroller.CanvasSize = UDim2.new(0, 0, 0, Content)
                local Height = Box.MaxHeight and math.min(Full, Box.MaxHeight) or Full
                Box.Holder.Size = UDim2.new(Box.Holder.Size.X.Scale, Box.Holder.Size.X.Offset, 0, Height)
                Scroller.Size = UDim2.new(1, 0, 0, Height - 24)
            end
        end

        function Box:SetMaxHeight(Value)
            Box.MaxHeight = Value
            if Value and not Scroller then
                Scroller = Library:Create('ScrollingFrame', {
                    BackgroundTransparency = 1; BorderSizePixel = 0; Position = Box.Container.Position; ScrollBarThickness = 3;
                    ScrollBarImageColor3 = Library.AccentColor; ZIndex = 1; Parent = Box.Container.Parent;
                })
                Box.Container.Parent = Scroller
                Box.Container.Position = UDim2.new(0, 4, 0, 0)
            end
            Box:Resize()
        end

        function Box:SetCollapsed(Collapsed)
            Box.Collapsed = not not Collapsed
            Box.Container.Visible = not Box.Collapsed
            if Scroller then Scroller.Visible = not Box.Collapsed end
            Box:Resize()
        end

        function Box:AddTabbox(Options_) return Library:NestTabbox(Box, Options_) end

        Library:ExtendPopOut(Box, Box.Holder, Info)
        if Info.Description then Box:SetDescription(Info.Description) end
        if Info.MaxHeight then Box:SetMaxHeight(Info.MaxHeight) end
        if Info.Collapsed then Box:SetCollapsed(true) end
        if Info.Visible == false then Box:SetVisible(false) end
    end

    Library.Cursor = setmetatable({}, { __index = function() return Blank end })
    for _, Name in next, { 'AddBlank', 'MakeResizable', 'MakeBoxPopOut', 'PlayTabAnimation', 'UpdateNotificationPositions', 'ChangeCursorCrossColor', 'ChangeCursorIcon', 'ChangeCursorIconColor', 'ChangeCursorIconSize', 'ResetCursorCross', 'ResetCursorIcon' } do
        Library[Name] = Blank
    end

    function Library:GetBetterColor(Color, Add)
        local Function = (Color.R * 0.299 + Color.G * 0.587 + Color.B * 0.114) > 0.5 and -1 or 1
        local Amount = (Add or 0) / 255 * Function
        return Color3.new(math.clamp(Color.R + Amount, 0, 1), math.clamp(Color.G + Amount, 0, 1), math.clamp(Color.B + Amount, 0, 1))
    end

    function Library:GetKeyString(Key)
        if typeof(Key) == 'EnumItem' then return Key.Name end
        return tostring(Key)
    end

    function Library:IsInsideFrame(Frame, Position)
        local Point, Size = Frame.AbsolutePosition, Frame.AbsoluteSize
        return Position.X >= Point.X and Position.X <= Point.X + Size.X and Position.Y >= Point.Y and Position.Y <= Point.Y + Size.Y
    end

    function Library:Validate(Table, Template)
        if type(Table) ~= 'table' then return table.clone(Template) end
        for Key, Value in next, Template do
            if Table[Key] == nil then Table[Key] = Value end
        end
        return Table
    end

    function Library:MakeLine(Frame, Info)
        local Line = Library:Create('Frame', {
            AnchorPoint = Info.AnchorPoint or Vector2.new(0, 0); BackgroundColor3 = Library.OutlineColor; BorderSizePixel = 0;
            Position = Info.Position; Size = Info.Size; ZIndex = Info.ZIndex or Frame.ZIndex; Parent = Frame;
        })
        Library:AddToRegistry(Line, { BackgroundColor3 = 'OutlineColor' })
        return Line
    end

    function Library:MakeOutline(Frame)
        local Stroke = Library:Create('UIStroke', { Color = Library.OutlineColor; Thickness = 1; Parent = Frame })
        Library:AddToRegistry(Stroke, { Color = 'OutlineColor' })
        return Stroke
    end
    Library.AddOutline = Library.MakeOutline

    function Library:MakeCover(Holder, Place)
        return Library:Create('Frame', { BackgroundColor3 = Library.MainColor; BorderSizePixel = 0; Size = UDim2.new(1, 0, 0, 4); Parent = Holder })
    end

    function Library:CreateIcon(Icon, Properties, IsButton)
        local Object = Instance.new(IsButton and 'ImageButton' or 'ImageLabel')
        Object.BackgroundTransparency = 1
        Object.Image = type(Icon) == 'number' and ('rbxassetid://' .. Icon) or tostring(Icon or '')
        for Key, Value in next, Properties or {} do Object[Key] = Value end
        return Object
    end

    function Library:ApplyIcon(Target, Icon)
        Target.Image = type(Icon) == 'number' and ('rbxassetid://' .. Icon) or tostring(Icon or '')
    end
    Library.ApplyLucideIcon = Library.ApplyIcon

    function Library:AddDraggableImageButton(Image, Func)
        local Button = Library:AddDraggableButton(' ', Func)
        Button.Holder.Size = UDim2.fromOffset(34, 34)
        Library:CreateIcon(Image, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), ZIndex = 12, Parent = Button.Holder })
        return Button
    end

    function Library:AddDraggableMenu(Title)
        local Holder = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor; BorderColor3 = Library.OutlineColor; Position = UDim2.fromOffset(120, 160);
            Size = UDim2.fromOffset(200, 24); ZIndex = 5; Parent = ScreenGui;
        })
        Library:AddToRegistry(Holder, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor' })
        Library:CreateLabel({ Position = UDim2.fromOffset(6, 2); Size = UDim2.new(1, -12, 0, 18); Text = tostring(Title or ''); TextSize = 14; ZIndex = 6; Parent = Holder })
        local Container = Library:Create('Frame', { BackgroundTransparency = 1; Position = UDim2.fromOffset(4, 22); Size = UDim2.new(1, -8, 0, 0); ZIndex = 6; Parent = Holder })
        local Layout = Library:Create('UIListLayout', { SortOrder = Enum.SortOrder.LayoutOrder; Parent = Container })
        Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
            Holder.Size = UDim2.fromOffset(200, 26 + Layout.AbsoluteContentSize.Y)
        end)
        Library:MakeDraggable(Holder)
        return Holder, Container
    end

    function Library:AddContextMenu(Anchor, Size, Offset, List, Callback)
        local Menu = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor; BorderColor3 = Library.OutlineColor; Visible = false; ZIndex = 14; Parent = ScreenGui;
        })
        Library:AddToRegistry(Menu, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor' })
        local Context = { Menu = Menu, Active = false }
        local Current = type(Offset) == 'function' and Offset() or Offset or { 0, 0 }
        function Context:SetSize(Value)
            Value = type(Value) == 'function' and Value() or Value
            if Value then Menu.Size = Value end
        end
        function Context:SetPosition(Value) Current = Value or Current end
        Context.SetOffset = Context.SetPosition
        function Context:Open()
            local Point = Anchor.AbsolutePosition
            Menu.Position = UDim2.fromOffset(Point.X + Current[1], Point.Y + Anchor.AbsoluteSize.Y + Current[2])
            Context:SetSize(Size)
            Menu.Visible, Context.Active = true, true
            if Callback then Callback(true) end
        end
        function Context:Close()
            Menu.Visible, Context.Active = false, false
            if Callback then Callback(false) end
        end
        function Context:Toggle()
            if Context.Active then Context:Close() else Context:Open() end
        end
        return Context
    end

    function Library:OnUnload(Callback) table.insert(Unloaders, Callback) end

    function Library:Unload()
        if Library.Unloaded then return end
        Library.Unloaded = true
        for Index = #Library.Signals, 1, -1 do table.remove(Library.Signals, Index):Disconnect() end
        for _, Callback in next, Unloaders do
            local Success, Message = pcall(Callback)
            if not Success then warn('[Linoria] unload callback failed: ' .. tostring(Message)) end
        end
        ScreenGui:Destroy()
        getgenv().Library = nil
    end

    local function Install(Window, Config)
        local TabArea, TabLayout, TabContainer
        for _, Object in next, Window.Holder:GetDescendants() do
            if Object:IsA('UIListLayout') and Object.FillDirection == Enum.FillDirection.Horizontal then
                TabArea, TabLayout = Object.Parent, Object
                break
            end
        end
        for _, Object in next, TabArea.Parent:GetChildren() do
            if Object ~= TabArea and Object:IsA('Frame') then TabContainer = Object end
        end

        local RawAddTab = Window.AddTab
        local Width = Window.Holder.Size.X.Offset
        local Count = 0
        local Main = { Area = TabArea, Layout = TabLayout, Container = TabContainer, Tabs = {}, Available = Width - 34, Lines = 1, X = 8, SX = -16, SY = -38, Main = true }

        local function Ordered(Row)
            local List = table.clone(Row.Tabs)
            table.sort(List, function(A, B)
                if A.Button.LayoutOrder == B.Button.LayoutOrder then return A.Index < B.Index end
                return A.Button.LayoutOrder < B.Button.LayoutOrder
            end)
            return List
        end

        local function Relayout(Row)
            local Lines, Used = 1, 0
            for _, Tab in next, Ordered(Row) do
                if Tab.Button.Visible then
                    local W = Tab.Button.Size.X.Offset
                    if Used > 0 and Used + W > Row.Available then Lines, Used = Lines + 1, 0 end
                    Used += W
                end
            end
            if Lines == 1 and Row.Lines == 1 then return end

            local Extra = 21 * (Lines - 1)
            Row.Lines = Lines
            Row.Layout.Wraps = Lines > 1
            Row.Area.Size = UDim2.new(1, -16, 0, 21 * Lines)
            Row.Container.Position = UDim2.new(0, Row.X, 0, 30 + Extra)
            Row.Container.Size = UDim2.new(1, Row.SX, 1, Row.SY - Extra)

            for _, Tab in next, Row.Tabs do
                local W = Tab.Button.Size.X.Offset
                Tab.Button.Size = Lines > 1 and UDim2.new(0, W, 0, 21) or UDim2.new(0, W, 1, 0)
                if Row.Main then
                    for _, Side in next, Tab.Sides do Side.Size = UDim2.new(0.5, -10, 0, 509 - Extra) end
                end
            end
        end

        local function SetActive(Tab, Active)
            Tab.Blocker.BackgroundTransparency = Active and 0 or 1
            Tab.Button.BackgroundColor3 = Active and Library.MainColor or Library.BackgroundColor
            Library.RegistryMap[Tab.Button].Properties.BackgroundColor3 = Active and 'MainColor' or 'BackgroundColor'
            Tab.Frame.Visible = Active
        end

        local function Build(Name)
            local AreaBefore, ContainerBefore = Snapshot(TabArea), Snapshot(TabContainer)
            local Existing = Window.Tabs[Name]
            local Tab = RawAddTab(Window, Name)
            Count += 1
            Tab.Name, Tab.Index, Tab.Sides = Name, Count, {}
            Tab.Button = Added(TabArea, AreaBefore)[1]
            Tab.Frame = Added(TabContainer, ContainerBefore)[1]
            for _, Child in next, Tab.Frame:GetChildren() do
                if Child:IsA('ScrollingFrame') then table.insert(Tab.Sides, Child) end
            end
            Tab.ButtonLabel = Tab.Button:FindFirstChildOfClass('TextLabel')
            Tab.Blocker = Tab.Button:FindFirstChildOfClass('Frame')
            return Tab, Existing
        end

        local function Extend(Tab, Row)
            local RawGroupbox, RawTabbox = Tab.AddGroupbox, Tab.AddTabbox

            local function Guard()
                if Tab.HasSubTabs then
                    error(string.format('Tab %q uses SubTabs, add this to a subtab instead', Tab.Name), 3)
                end
            end

            function Tab:AddGroupbox(Info)
                Guard()
                if type(Info) ~= 'table' then Info = { Name = Info } end
                local Side = SideIndex(Info.Side)
                local Before = Snapshot(Tab.Sides[Side])
                local Box = RawGroupbox(Tab, { Side = Side, Name = tostring(Info.Name or '') })
                Box.Holder = Added(Tab.Sides[Side], Before)[1]
                Box.Tab, Box.Side = Tab, Side
                local Title = Find({ Box.Holder }, 'TextLabel')[1]

                function Box:SetVisible(Visible) Box.Holder.Visible = Visible end
                function Box:Show() Box.Holder.Visible = true end
                function Box:Hide() Box.Holder.Visible = false end
                function Box:SetTitle(Text) Title.Text = Text end
                function Box:SetDescription(Text)
                    if Box.Description then Box.Description:SetText(Text)
                    else Box.Description = Box:AddLabel(Text, true) end
                end
                function Box:SetCollapsed(Collapsed)
                    Box.Collapsed = Collapsed
                    Box.Container.Visible = not Collapsed
                    if Collapsed then Box.Holder.Size = UDim2.new(1, 0, 0, 24) else Box:Resize() end
                end
                function Box:ToggleCollapsed() Box:SetCollapsed(not Box.Collapsed) end
                function Box:Destroy() Box.Holder:Destroy() end
                Box.RefreshBoxHolderLayout, Box.RefreshPopOutPlaceholder = Blank, Blank
                Library:ExtendBox(Box, Info)
                return Box
            end

            function Tab:AddTabbox(Info)
                Guard()
                if type(Info) ~= 'table' then Info = { Name = Info } end
                local Side = SideIndex(Info.Side)
                local Before = Snapshot(Tab.Sides[Side])
                local Tabbox = RawTabbox(Tab, { Side = Side, Name = Info.Name })
                local Holder = Added(Tab.Sides[Side], Before)[1]
                local RawBoxTab = Tabbox.AddTab
                function Tabbox:AddTab(Name)
                    local BoxTab = RawBoxTab(Tabbox, tostring(Name))
                    BoxTab.Tab, BoxTab.Side = Tab, Side
                    return BoxTab
                end
                function Tabbox:Destroy() Holder:Destroy() end
                Tabbox.Holder = Holder
                local RawAdd = Tabbox.AddTab
                function Tabbox:AddTab(Name)
                    local Page = RawAdd(Tabbox, Name)
                    local RawPageResize = Page.Resize
                    function Page:Resize()
                        RawPageResize(Page)
                        if Tabbox.Resized then Tabbox.Resized() end
                    end
                    function Page:AddTabbox(Info) return Library:NestTabbox(Page, Info) end
                    function Page:Destroy() Holder:Destroy() end
                    Page.SetMaxHeight, Page.UpdateCorners = Blank, Blank
                    return Page
                end
                function Tabbox:Resize() end
                Tabbox.UpdateCorners, Tabbox.RefreshPopOutPlaceholder = Blank, Blank
                Library:ExtendPopOut(Tabbox, Holder, type(Info) == 'table' and Info or {})
                Tabbox.SetMaxHeight = Blank
                return Tabbox
            end

            function Tab:UpdateWarningBox(Info)
                Guard()
                if not Tab.Warning then
                    local Box = Tab:AddGroupbox({ Side = 1, Name = 'Warning' })
                    Box.Holder.LayoutOrder = -1
                    Tab.Warning = { Box = Box, Label = Box:AddLabel('', true) }
                end
                local Warning = Tab.Warning
                if type(Info.IsNormal) == 'boolean' then Warning.IsNormal = Info.IsNormal end
                if Info.Title then Warning.Box:SetTitle(Info.Title) end
                if Info.Text then Warning.Label:SetText(Info.Text) end
                local Title = Find({ Warning.Box.Holder }, 'TextLabel')[1]
                local Color = Warning.IsNormal and 'FontColor' or 'RiskColor'
                Library.RegistryMap[Title].Properties.TextColor3 = Color
                Title.TextColor3 = Library[Color]
                if type(Info.Visible) == 'boolean' then Warning.Box.Holder.Visible = Info.Visible end
            end

            function Tab:SetOrder(Order)
                Tab.Button.LayoutOrder = Order
                Row.Layout:ApplyLayout()
                Relayout(Row)
            end
            function Tab:SetTooltip(Text) Library:AddToolTip(Text, Tab.Button) end
            function Tab:SetName(Text)
                Tab.ButtonLabel.Text = Text
                local W = Library:GetTextBounds(Text, Library.Font, 16)
                Tab.Button.Size = UDim2.new(0, W + 12, Tab.Button.Size.Y.Scale, Tab.Button.Size.Y.Offset)
                Relayout(Row)
            end
            function Tab:SetVisible(Visible)
                Tab.Button.Visible = Visible
                if not Visible and Tab.Frame.Visible then
                    Tab:HideTab()
                    for _, Other in next, Ordered(Row) do
                        if Other ~= Tab and Other.Button.Visible then Other:ShowTab() break end
                    end
                end
                Relayout(Row)
            end
            function Tab:Destroy()
                Tab:SetVisible(false)
                local Index = table.find(Row.Tabs, Tab)
                if Index then table.remove(Row.Tabs, Index) end
                for _, Registry in next, { Window.Tabs, Library.Tabs } do
                    for Key, Value in next, Registry do
                        if Value == Tab then Registry[Key] = nil end
                    end
                end
                Tab.Button:Destroy()
                Tab.Frame:Destroy()
                Relayout(Row)
            end
            function Tab:Hide() Tab:HideTab() end
            Tab.SetIcon, Tab.Resize, Tab.RefreshSides, Tab.Hover, Tab.UpdateTabInfo = Blank, Blank, Blank, Blank, Blank
        end

        local function SubRow(Parent)
            local Area = Library:Create('Frame', {
                BackgroundTransparency = 1; Position = UDim2.new(0, 8, 0, 8);
                Size = UDim2.new(1, -16, 0, 21); ZIndex = 3; Parent = Parent.Frame;
            })
            local Layout = Library:Create('UIListLayout', {
                Padding = UDim.new(0, Config.TabPadding or 0); FillDirection = Enum.FillDirection.Horizontal;
                SortOrder = Enum.SortOrder.LayoutOrder; Parent = Area;
            })
            local Container = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor; BorderColor3 = Library.OutlineColor;
                Position = UDim2.new(0, 0, 0, 30); Size = UDim2.new(1, 0, 1, -30); ZIndex = 2; Parent = Parent.Frame;
            })
            Library:AddToRegistry(Container, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor' })
            return { Area = Area, Layout = Layout, Container = Container, Tabs = {}, Available = Width - 50, Lines = 1, X = 0, SX = 0, SY = -30 }
        end

        function Window:AddTab(First, Icon)
            local Info = type(First) == 'table' and First or { Name = First, Icon = Icon }
            local Name = tostring(Info.Name or 'Tab')
            local Tab, Existing = Build(Name)
            if Existing then Window.Tabs[Name .. ' ' .. Count] = Existing end

            Tab.SubTabs, Tab.HasSubTabs = {}, false
            table.insert(Main.Tabs, Tab)
            Extend(Tab, Main)

            local RawShow = Tab.ShowTab
            function Tab:ShowTab()
                RawShow(Tab)
                Library.ActiveTab = Tab.ActiveSubTab or Tab
            end
            function Tab:Show() Tab:ShowTab() end

            function Tab:AddSubTab(SubFirst, SubIcon)
                local SubInfo = type(SubFirst) == 'table' and SubFirst or { Name = SubFirst, Icon = SubIcon }
                local SubName = tostring(SubInfo.Name or 'SubTab')

                if not Tab.Row then
                    Tab.HasSubTabs = true
                    Tab.Row = SubRow(Tab)
                    for _, Side in next, Tab.Sides do Side.Visible = false end
                end

                local Row = Tab.Row
                local Sub, Old = Build(SubName)
                Window.Tabs[SubName] = Old

                Sub.ParentTab = Tab
                Sub.Button.Parent = Row.Area
                Sub.Frame.Parent = Row.Container
                Sub.Button.ZIndex += 2
                for _, Object in next, Sub.Button:GetDescendants() do
                    if Object:IsA('GuiObject') then Object.ZIndex += 2 end
                end
                for _, Side in next, Sub.Sides do Side.Size = UDim2.new(0.5, -10, 1, -18) end

                function Sub:ShowTab()
                    for _, Other in next, Row.Tabs do
                        if Other ~= Sub then SetActive(Other, false) end
                    end
                    SetActive(Sub, true)
                    Tab.ActiveSubTab = Sub
                    if Tab.Frame.Visible then Library.ActiveTab = Sub end
                end
                function Sub:Show() Tab:ShowTab(); Sub:ShowTab() end

                SetActive(Sub, false)
                table.insert(Row.Tabs, Sub)
                table.insert(Tab.SubTabs, Sub)
                Extend(Sub, Row)
                if SubInfo.Order then Sub:SetOrder(SubInfo.Order) end
                if SubInfo.Tooltip then Sub:SetTooltip(SubInfo.Tooltip) end
                if #Row.Tabs == 1 then Sub:ShowTab() end
                Relayout(Row)
                Library.Tabs[Name .. '/' .. SubName] = Sub
                return Sub
            end

            if Info.SubTabs then
                Tab.HasSubTabs = true
                for _, Side in next, Tab.Sides do Side.Visible = false end
            end
            if Info.Order then Tab:SetOrder(Info.Order) end
            if Info.Tooltip then Tab:SetTooltip(Info.Tooltip) end
            if Tab.Frame.Visible then Library.ActiveTab = Tab end

            Relayout(Main)
            if Main.Lines > 1 then
                for _, Side in next, Tab.Sides do Side.Size = UDim2.new(0.5, -10, 0, 509 - 21 * (Main.Lines - 1)) end
            end

            Library.Tabs[Name] = Tab
            return Tab
        end

        function Window:AddKeyTab(First, Icon)
            local Info = type(First) == 'table' and First or { Name = First, Icon = Icon }
            local Tab = Window:AddTab({ Name = Info.Name or 'Key', Order = Info.Order })
            local Box = Tab:AddGroupbox({ Side = 1, Name = Info.Name or 'Key' })
            for _, Method in next, { 'AddLabel', 'AddButton', 'AddDivider', 'AddInput', 'AddToggle', 'AddSlider', 'AddDropdown', 'AddImage', 'AddCheckbox', 'AddDependencyBox', 'AddDependencyGroupbox', 'AddUIPassthrough', 'AddVideo', 'AddViewport' } do
                Tab[Method] = function(_, ...) return Box[Method](Box, ...) end
            end
            Tab.UpdateCorners = Blank
            local Keys = 0
            function Tab:AddKeyBox(A, B)
                Keys += 1
                local Index = 'KeyBox_' .. tostring(Info.Name) .. Keys
                local Input = Box:AddInput(Index, { Text = 'Key', Placeholder = 'Key', ClearTextOnFocus = false })
                Options[Index] = nil
                Box:AddButton('Execute', function()
                    if type(A) == 'string' then B(Input.Value == A, Input.Value) else A(Input.Value) end
                end)
            end
            return Tab
        end

        local Hidden, Current

        function Window:AddDialog(Idx, Info)
            Info = Info or {}
            if Current then Current:Dismiss() end

            if not Hidden then
                local Old
                Hidden, Old = Build('Dialog')
                Window.Tabs.Dialog = Old
                Hidden.Button.Visible, Hidden.Frame.Visible = false, false
                Extend(Hidden, Main)
            end

            local Holder = Library:Create('Frame', {
                BackgroundTransparency = 1; AnchorPoint = Vector2.new(0.5, 0.5); Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.new(0.7, 0, 0, 0); ZIndex = 2; Parent = TabArea.Parent;
            })
            local Dialog = Hidden:AddGroupbox({ Side = 1, Name = Info.Title or 'Dialog' })
            local Footer = {}
            local RawResize = Dialog.Resize
            Dialog.Holder.Parent = Holder

            function Dialog:Resize()
                RawResize(Dialog)
                Holder.Size = UDim2.new(0.7, 0, 0, Dialog.Holder.Size.Y.Offset)
            end

            local Description = Dialog:AddLabel(Info.Description or '', true)
            function Dialog:SetDescription(Text) Description:SetText(Text) end

            function Dialog:Dismiss()
                if Current ~= Dialog then return end
                Current = nil
                Holder:Destroy()
                TabArea.Visible, TabContainer.Visible = true, true
            end

            function Dialog:SetButtonOrder(Id, Order)
                for Index, Object in next, Footer[Id].Frames do Object.LayoutOrder = 100 + Order * 2 + Index end
            end

            function Dialog:AddFooterButton(Id, Button)
                local Made = Dialog:AddButton({
                    Text = Button.Title or tostring(Id),
                    Risky = Button.Variant == 'Destructive',
                    Func = function()
                        if Button.Callback then Button.Callback(Dialog) end
                        if Info.AutoDismiss ~= false then Dialog:Dismiss() end
                    end,
                })
                Footer[Id] = Made
                Dialog:SetButtonOrder(Id, Button.Order or 0)
                if Button.WaitTime then
                    Made:SetDisabled(true)
                    task.delay(Button.WaitTime, function()
                        if not Made.Destroyed then Made:SetDisabled(false) end
                    end)
                end
            end

            function Dialog:RemoveFooterButton(Id)
                if Footer[Id] then Footer[Id]:Destroy(); Footer[Id] = nil end
            end
            function Dialog:SetButtonDisabled(Id, Disabled)
                if Footer[Id] then Footer[Id]:SetDisabled(Disabled) end
            end

            for Id, Button in next, Info.FooterButtons or {} do Dialog:AddFooterButton(Id, Button) end

            Current = Dialog
            TabArea.Visible, TabContainer.Visible = false, false
            Dialog:Resize()
            return Dialog
        end

        Window.AddCustomTab = Window.AddTab
        function Window:ChangeTitle(Title) Window:SetWindowTitle(Title) end
        function Window:Toggle(State) Library.Toggle(State) end
        function Window:SetAlwaysOnTop(Enabled) ScreenGui.DisplayOrder = Enabled and 999999 or 0 end
        function Window:IsSidebarCompacted() return false end
        function Window:GetSidebarWidth() return 0 end
        for _, Method in next, { 'SetFooter', 'SetBackgroundImage', 'SetCornerRadius', 'SetSnapping', 'SetAnimations', 'SetCompact', 'SetSidebarWidth', 'ShowTabInfo', 'HideTabInfo', 'RefreshTitleSize' } do
            Window[Method] = Blank
        end
    end

    local RawCreate = Library.CreateWindow
    function Library:CreateWindow(First, ...)
        local Config = First
        if type(First) == 'table' then
            Config = table.clone(First)
            if Config.AutoShow == nil then Config.AutoShow = true end
            if Config.ShowCustomCursor ~= nil then Library.ShowCustomCursor = Config.ShowCustomCursor end
            if Config.ToggleKeybind then Library.ToggleKeybind = Config.ToggleKeybind end
        end

        local Window = RawCreate(Library, Config, ...)
        Library.Window = Window
        Install(Window, type(Config) == 'table' and Config or {})

        local RawMenu = Library.Toggle
        Library.Toggle = function(A, B)
            local State
            if type(B) == 'boolean' then State = B elseif type(A) == 'boolean' then State = A end
            if State ~= nil and State == Window.Holder.Visible then return end
            RawMenu(Library)
        end

        if type(Config) == 'table' and Config.NotifySide then Library:SetNotifySide(Config.NotifySide) end
        local Options_ = type(Config) == 'table' and Config or {}
        if InputService.TouchEnabled and not InputService.KeyboardEnabled and Options_.ShowMobileButtons ~= false then
            local Button = Library:AddDraggableButton('Toggle UI', function() Library.Toggle() end)
            if Options_.MobileButtonsSide == 'Right' then Button.Holder.Position = UDim2.new(1, -110, 0, 60) end
        end
        if Options_.Font then Library:SetFont(Options_.Font) end
        if Options_.AlwaysOnTop then Window:SetAlwaysOnTop(true) end
        return Window
    end
end

getgenv().Library = Library
return Library