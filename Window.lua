
        Library.Window = function(self, Data)
            Data = Data or { }

            local HideLogo = Data.HideLogo or Data.hidelogo or Data.Logo == false or Data.logo == false

            local Window = {
                Name = Data.Name or Data.name or "Window",
                SubName = Data.SubName or Data.subname or Data.SubTitle or Data.subtitle or Data.Subtitle or "",
                Logo = (not HideLogo) and (Data.Logo or Data.logo or self.DefaultHeaderLogo or "rbxassetid://81441172534384") or nil,

                Pages = { },
                Panes = { },
                ActivePane = nil,
                FlyoutPage = nil,
                Items = { },
                SidebarGroups = { },
                SidebarGroupCount = 0,
                VisualRefreshers = { },
                IsOpen = false,
                IsMaximized = false,
                IsSidebarCollapsed = false,
                SidebarCollapseEnabled = Data.SidebarCollapseEnabled ~= false and Data.sidebarcollapseenabled ~= false,
                -- Mobile defaults (smaller widget) — overridable via Data.*
                ExpandedSidebarWidth = Data.SidebarWidth or Data.sidebarwidth or (Library:IsMobileClient() and 170 or 240),
                CollapsedSidebarWidth = Data.CollapsedSidebarWidth or Data.collapsedsidebarwidth or (Library:IsMobileClient() and 52 or 72),
                SidebarGap = Data.SidebarGap or Data.sidebargap or (Library:IsMobileClient() and 8 or 12),
                DefaultSidebarCollapsed = Data.DefaultSidebarCollapsed == true or Data.defaultsidebarcollapsed == true or Library:IsMobileClient(),
                RestorePosition = nil,
                RestoreSize = nil
            }

            local SearchIcon = Data.SearchIcon or Data.searchicon or "search"
            if self.ResolveIcon then
                SearchIcon = self:ResolveIcon(SearchIcon)
            end

            if type(SearchIcon) ~= "string" or (not SearchIcon:match("^rbxassetid://") and not SearchIcon:match("^https?://")) then
                SearchIcon = "rbxassetid://6031154871"
            end

            local HasSubtitle = Window.SubName ~= ""
            local HasLogo = type(Window.Logo) == "string" and Window.Logo ~= ""
            local HeaderLogoSize = Data.HeaderLogoSize or Data.headerlogosize or Data.LogoSize or Data.logosize or self.DefaultHeaderLogoSize or 28
            local BrandPrimary, BrandSecondary = tostring(Window.Name):match("^(%S+)%s+(.+)$")

            if type(HeaderLogoSize) ~= "number" then
                HeaderLogoSize = 28
            end

            if not BrandPrimary then
                BrandPrimary = Window.Name
                BrandSecondary = nil
            end

            local HeaderHeight = 46
            local PagesCardTop = 74
            local CompactTitle = tostring(BrandPrimary):sub(1, 1) .. (BrandSecondary and tostring(BrandSecondary):sub(1, 1) or "")
            local WindowControlCount = Window.SidebarCollapseEnabled and 4 or 3
            local WindowControlsWidth = (WindowControlCount * 30) + ((WindowControlCount - 1) * 6)
            local SubtitleRightInset = WindowControlsWidth + 68
            local ContentOffset = Window.ExpandedSidebarWidth + Window.SidebarGap

            -- Mobile: smaller window so it fits on phones/tablets without
            -- requiring the user to resize manually. Min size also smaller
            -- so user can shrink further if desired.
            local _isMobileWin = Library:IsMobileClient()
            local _winW = _isMobileWin and 560 or 960
            local _winH = _isMobileWin and 360 or 560
            local _minW = _isMobileWin and 480 or 860
            local _minH = _isMobileWin and 320 or 520

            local Items = { } do
                Items["MainFrame"] = Instances:Create("Frame", {
                    Parent = Library.Holder.Instance,
                    Name = "\0",
                    AnchorPoint = Vector2New(0.5, 0.5),
                    Position = UDim2.new(0.5, 0, 0.5, 0),
                    BorderColor3 = FromRGB(0, 0, 0),
                    Size = UDim2FromOffset(_winW, _winH),
                    BorderSizePixel = 0,
                    BackgroundTransparency = 1
                })

                Items["MainFrame"]:MakeDraggable()
                Items["MainFrame"]:MakeResizeable(Vector2New(_minW, _minH), Vector2New(9999, 9999))

                -- Screen fit: on phones and in windowed mode the fixed-size window can be larger
                -- than the viewport. A UIScale shrinks it (never enlarges) so it always fits,
                -- and re-fits when the viewport or the window size changes. Opt out with
                -- `AutoScale = false`; `MinScale` (default 0.4) caps how small it may get.
                Items["FitScale"] = Instances:Create("UIScale", {
                    Parent = Items["MainFrame"].Instance,
                    Name = "\0",
                    Scale = 1
                })

                Window.AutoScale = Data.AutoScale ~= false and Data.autoscale ~= false
                Window.MinScale = tonumber(Data.MinScale or Data.minscale) or 0.4

                function Window:FitToScreen()
                    local Fit = Items["FitScale"].Instance

                    if not Window.AutoScale or Window.IsMaximized then
                        Fit.Scale = 1
                        return 1
                    end

                    local Screen = Library.Holder.Instance.AbsoluteSize

                    if Screen.X <= 0 or Screen.Y <= 0 then
                        local Camera = Workspace.CurrentCamera
                        Screen = Camera and Camera.ViewportSize or Screen
                    end

                    if Screen.X <= 0 or Screen.Y <= 0 then
                        return Fit.Scale
                    end

                    local Frame = Items["MainFrame"].Instance
                    local BaseW = math.max(1, Frame.Size.X.Offset)
                    local BaseH = math.max(1, Frame.Size.Y.Offset)
                    local Scale = math.min(1, (Screen.X - 24) / BaseW, (Screen.Y - 24) / BaseH)

                    Fit.Scale = MathClamp(Scale, Window.MinScale, 1)
                    return Fit.Scale
                end

                Window:FitToScreen()

                Library:Connect(Library.Holder.Instance:GetPropertyChangedSignal("AbsoluteSize"), function()
                    Window:FitToScreen()
                end)

                Library:Connect(Items["MainFrame"].Instance:GetPropertyChangedSignal("Size"), function()
                    Window:FitToScreen()
                end)

                Items["Sidebar"] = Instances:Create("Frame", {
                    Parent = Items["MainFrame"].Instance,
                    Name = "\0",
                    BackgroundColor3 = Library.Theme["Panel"],
                    BorderColor3 = FromRGB(0, 0, 0),
                    Size = UDim2.new(0, Window.ExpandedSidebarWidth, 1, 0),
                    BorderSizePixel = 0
                }):AddToTheme({BackgroundColor3 = 'Panel'})

                Instances:Create("UICorner", {
                    Parent = Items["Sidebar"].Instance,
                    Name = "\0",
                    CornerRadius = UDimNew(0, 18)
                })

                Instances:Create("UIStroke", {
                    Parent = Items["Sidebar"].Instance,
                    Name = "\0",
                    Color = Library.Theme["OutlineSoft"],
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                }):AddToTheme({Color = 'OutlineSoft'})

                Items["Top"] = Instances:Create("Frame", {
                    Parent = Items["Sidebar"].Instance,
                    Name = "\0",
                    BackgroundTransparency = 1,
                    BorderColor3 = FromRGB(0, 0, 0),
                    Position = UDim2FromOffset(16, 16),
                    Size = UDim2.new(1, -32, 0, HeaderHeight),
                    BorderSizePixel = 0
                })

                Items["TopContent"] = Instances:Create("Frame", {
                    Parent = Items["Top"].Instance,
                    Name = "\0",
                    AnchorPoint = Vector2New(0.5, 0.5),
                    Position = UDim2.new(0.5, 0, 0.5, 0),
                    Size = UDim2.new(0, 0, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundTransparency = 1,
                    BorderColor3 = FromRGB(0, 0, 0),
                    BorderSizePixel = 0
                })

                Items["TopContentLayout"] = Instances:Create("UIListLayout", {
                    Parent = Items["TopContent"].Instance,
                    Name = "\0",
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDimNew(0, 0),
                    SortOrder = Enum.SortOrder.LayoutOrder
                })

                if HasLogo then
                    Items["Logo"] = Instances:Create("ImageLabel", {
                        Parent = Items["TopContent"].Instance,
                        Name = "\0",
                        ScaleType = Enum.ScaleType.Fit,
                        ImageColor3 = Library.Theme["Text"],
                        BorderColor3 = FromRGB(0, 0, 0),
                        Image = Window.Logo,
                        BackgroundTransparency = 1,
                        Size = UDim2FromOffset(HeaderLogoSize, HeaderLogoSize),
                        BorderSizePixel = 0
                    }):AddToTheme({ImageColor3 = 'Text'})
                else
                    Items["Logo"] = Instances:Create("Frame", {
                        Parent = Items["TopContent"].Instance,
                        Name = "\0",
                        Visible = false,
                        BackgroundTransparency = 1,
                        BorderColor3 = FromRGB(0, 0, 0),
                        Size = UDim2FromOffset(0, 0),
                        BorderSizePixel = 0
                    })
                end

                Items["Brand"] = Instances:Create("Frame", {
                    Parent = Items["TopContent"].Instance,
                    Name = "\0",
                    Size = UDim2.new(0, 0, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundTransparency = 1,
                    BorderColor3 = FromRGB(0, 0, 0),
                    BorderSizePixel = 0
                })

                Items["BrandLayout"] = Instances:Create("UIListLayout", {
                    Parent = Items["Brand"].Instance,
                    Name = "\0",
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDimNew(0, BrandSecondary and 12 or 0),
                    SortOrder = Enum.SortOrder.LayoutOrder
                })

                Items["Title"] = Instances:Create("TextLabel", {
                    Parent = Items["Brand"].Instance,
                    Name = "\0",
                    FontFace = Library.BrandFont or Library.TitleFont or Library.Font,
                    Font = Library.BrandFontEnum or Library.TitleFontEnum or Enum.Font.GothamBold,
                    TextColor3 = Library.Theme["Accent"],
                    BorderColor3 = FromRGB(0, 0, 0),
                    Text = BrandPrimary,
                    Size = UDim2.new(0, 0, 0, 32),
                    BorderSizePixel = 0,
                    BackgroundTransparency = 1,
                    TextWrapped = false,
                    AutomaticSize = Enum.AutomaticSize.X,
                    TextSize = 36,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Center
                }):AddToTheme({TextColor3 = 'Accent'})

                if BrandSecondary then
                    Items["TitleSecondary"] = Instances:Create("TextLabel", {
                        Parent = Items["Brand"].Instance,
                        Name = "\0",
                        FontFace = Library.BrandFont or Library.TitleFont or Library.Font,
                        Font = Library.BrandFontEnum or Library.TitleFontEnum or Enum.Font.GothamBold,
                        TextColor3 = Library.Theme["Accent"],
                        BorderColor3 = FromRGB(0, 0, 0),
                        Text = BrandSecondary,
                        Size = UDim2.new(0, 0, 0, 32),
                        BorderSizePixel = 0,
                        BackgroundTransparency = 1,
                        TextWrapped = false,
                        AutomaticSize = Enum.AutomaticSize.X,
                        TextSize = 36,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextYAlignment = Enum.TextYAlignment.Center
                    }):AddToTheme({TextColor3 = 'Accent'})
                end

                Items["CompactBadge"] = Instances:Create("TextLabel", {
                    Parent = Items["Top"].Instance,
                    Name = "\0",
                    Visible = false,
                    FontFace = Library.BrandFont or Library.TitleFont or Library.Font,
                    Font = Library.BrandFontEnum or Library.TitleFontEnum or Enum.Font.GothamBold,
                    TextColor3 = Library.Theme["Accent"],
                    BorderColor3 = FromRGB(0, 0, 0),
                    Text = CompactTitle ~= "" and CompactTitle or tostring(Window.Name):sub(1, 1),
                    Size = UDim2.new(0, 0, 0, 24),
                    BorderSizePixel = 0,
                    BackgroundTransparency = 1,
                    AutomaticSize = Enum.AutomaticSize.X,
                    AnchorPoint = Vector2New(0.5, 0.5),
                    Position = UDim2.new(0.5, 0, 0.5, 0),
                    TextSize = 22,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextYAlignment = Enum.TextYAlignment.Center
                }):AddToTheme({TextColor3 = 'Accent'})

                Items["PagesCard"] = Instances:Create("Frame", {
                    Parent = Items["Sidebar"].Instance,
                    Name = "\0",
                    Position = UDim2FromOffset(8, PagesCardTop),
                    Size = UDim2.new(1, -16, 1, -(PagesCardTop + 8)),
                    BorderColor3 = FromRGB(0, 0, 0),
                    BorderSizePixel = 0,
                    BackgroundColor3 = Library.Theme["Surface"]
                }):AddToTheme({BackgroundColor3 = 'Surface'})

                Instances:Create("UICorner", {
                    Parent = Items["PagesCard"].Instance,
                    Name = "\0",
                    CornerRadius = UDimNew(0, 16)
                })

                Instances:Create("UIStroke", {
                    Parent = Items["PagesCard"].Instance,
                    Name = "\0",
                    Color = Library.Theme["OutlineSoft"],
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                }):AddToTheme({Color = 'OutlineSoft'})

                Items["Pages"] = Instances:Create("ScrollingFrame", {
                    Parent = Items["PagesCard"].Instance,
                    Name = "\0",
                    Active = true,
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    BorderSizePixel = 0,
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                    ScrollBarImageColor3 = Library.Theme["Accent"],
                    BorderColor3 = FromRGB(0, 0, 0),
                    ScrollBarThickness = 0,
                    Size = UDim2.new(1, -24, 1, -24),
                    BackgroundTransparency = 1,
                    Position = UDim2FromOffset(12, 12)
                }):AddToTheme({ScrollBarImageColor3 = 'Accent'})

                Instances:Create("UIListLayout", {
                    Parent = Items["Pages"].Instance,
                    Name = "\0",
                    -- Match inner-group button padding (4) so tabs across
                    -- different groups look identical to tabs in same group.
                    Padding = UDimNew(0, 4),
                    SortOrder = Enum.SortOrder.LayoutOrder
                })

                Items["ContentShell"] = Instances:Create("Frame", {
                    Parent = Items["MainFrame"].Instance,
                    Name = "\0",
                    BackgroundColor3 = Library.Theme["Background"],
                    Position = UDim2FromOffset(ContentOffset, 0),
                    BorderColor3 = FromRGB(0, 0, 0),
                    Size = UDim2.new(1, -ContentOffset, 1, 0),
                    BorderSizePixel = 0
                }):AddToTheme({BackgroundColor3 = 'Background'})

                Instances:Create("UICorner", {
                    Parent = Items["ContentShell"].Instance,
                    Name = "\0",
                    CornerRadius = UDimNew(0, 18)
                })

                Instances:Create("UIStroke", {
                    Parent = Items["ContentShell"].Instance,
                    Name = "\0",
                    Color = Library.Theme["OutlineSoft"],
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                }):AddToTheme({Color = 'OutlineSoft'})

                Items["WindowControls"] = Instances:Create("Frame", {
                    Parent = Items["ContentShell"].Instance,
                    Name = "\0",
                    BackgroundTransparency = 1,
                    BorderColor3 = FromRGB(0, 0, 0),
                    AnchorPoint = Vector2New(1, 0),
                    Position = UDim2.new(1, -18, 0, 12),
                    Size = UDim2FromOffset(WindowControlsWidth, 24),
                    BorderSizePixel = 0
                })

                Instances:Create("UIListLayout", {
                    Parent = Items["WindowControls"].Instance,
                    Name = "\0",
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    Padding = UDimNew(0, 6),
                    SortOrder = Enum.SortOrder.LayoutOrder
                })

                Items["Subtitle"] = Instances:Create("TextLabel", {
                    Parent = Items["ContentShell"].Instance,
                    Name = "\0",
                    Visible = HasSubtitle,
                    FontFace = Library.Font,
                    TextColor3 = Library.Theme["TextMuted"],
                    TextTransparency = 0,
                    Text = Window.SubName,
                    Size = UDim2.new(1, -SubtitleRightInset, 0, 22),
                    BorderColor3 = FromRGB(0, 0, 0),
                    BorderSizePixel = 0,
                    BackgroundTransparency = 1,
                    Position = UDim2FromOffset(20, 14),
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextSize = 17
                }):AddToTheme({TextColor3 = 'TextMuted'})

                local function ResolveWindowControlIcon(Name)
                    if self.ResolveIcon then
                        return self:ResolveIcon(Name)
                    end

                    return Name
                end

                local function CreateWindowControl(IconName)
                    local Button = Instances:Create("TextButton", {
                        Parent = Items["WindowControls"].Instance,
                        Name = "\0",
                        FontFace = Library.Font,
                        TextColor3 = Library.Theme["Text"],
                        TextTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        BackgroundColor3 = Library.Theme["Element"],
                        BackgroundTransparency = 0.06,
                        Size = UDim2FromOffset(30, 24),
                        BorderColor3 = FromRGB(0, 0, 0),
                        BorderSizePixel = 0,
                        TextSize = 14
                    }):AddToTheme({BackgroundColor3 = 'Element', TextColor3 = 'Text'})

                    Instances:Create("UICorner", {
                        Parent = Button.Instance,
                        Name = "\0",
                        CornerRadius = UDimNew(0, 8)
                    })

                    Instances:Create("UIStroke", {
                        Parent = Button.Instance,
                        Name = "\0",
                        Color = Library.Theme["OutlineSoft"],
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                    }):AddToTheme({Color = 'OutlineSoft'})

                    local Icon = Instances:Create("ImageLabel", {
                        Parent = Button.Instance,
                        Name = "\0",
                        BackgroundTransparency = 1,
                        BorderColor3 = FromRGB(0, 0, 0),
                        Image = ResolveWindowControlIcon(IconName),
                        ImageTransparency = 0.2,
                        AnchorPoint = Vector2New(0.5, 0.5),
                        Position = UDim2.new(0.5, 0, 0.5, 0),
                        Size = UDim2FromOffset(14, 14),
                        BorderSizePixel = 0
                    }):AddToTheme({ImageColor3 = 'Text'})

                    return Button, Icon
                end

                if Window.SidebarCollapseEnabled then
                    Items["SidebarButton"], Items["SidebarToggleIcon"] = CreateWindowControl("chevrons-left")
                end

                Items["MinimizeButton"], Items["MinimizeIcon"] = CreateWindowControl("minus")
                Items["ExpandButton"], Items["ExpandIcon"] = CreateWindowControl("maximize-2")
                Items["CloseButton"], Items["CloseIcon"] = CreateWindowControl("x")

                Items["TopDivider"] = Instances:Create("Frame", {
                    Parent = Items["ContentShell"].Instance,
                    Name = "\0",
                    BorderColor3 = FromRGB(0, 0, 0),
                    Position = UDim2FromOffset(20, 48),
                    Size = UDim2.new(1, -40, 0, 1),
                    BorderSizePixel = 0,
                    BackgroundColor3 = Library.Theme["OutlineSoft"]
                }):AddToTheme({BackgroundColor3 = 'OutlineSoft'})

                Items["Content"] = Instances:Create("Frame", {
                    Parent = Items["ContentShell"].Instance,
                    Name = "\0",
                    BackgroundTransparency = 1,
                    Position = UDim2FromOffset(0, 58),
                    BorderColor3 = FromRGB(0, 0, 0),
                    Size = UDim2.new(1, 0, 1, -58),
                    BorderSizePixel = 0
                })

                -- ── Sub-tab flyout ───────────────────────────────────────
                -- With the sidebar collapsed there is no room for the inline accordion, so
                -- the sub-tabs come out in a floating panel beside the tab's icon. The
                -- SubList is reparented here (same buttons, same state) and handed back on
                -- close.
                Items["Flyout"] = Instances:Create("Frame", {
                    Parent = Items["MainFrame"].Instance,
                    Name = "\0",
                    Visible = false,
                    BackgroundColor3 = Library.Theme["Panel"],
                    BorderColor3 = FromRGB(0, 0, 0),
                    BorderSizePixel = 0,
                    Position = UDim2FromOffset(0, 0),
                    Size = UDim2.new(0, 196, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    ZIndex = 60
                }):AddToTheme({BackgroundColor3 = 'Panel'})

                Instances:Create("UICorner", {
                    Parent = Items["Flyout"].Instance,
                    Name = "\0",
                    CornerRadius = UDimNew(0, 14)
                })

                Instances:Create("UIStroke", {
                    Parent = Items["Flyout"].Instance,
                    Name = "\0",
                    Color = Library.Theme["Outline"],
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                }):AddToTheme({Color = 'Outline'})

                Instances:Create("UIPadding", {
                    Parent = Items["Flyout"].Instance,
                    Name = "\0",
                    PaddingTop = UDimNew(0, 10),
                    PaddingBottom = UDimNew(0, 10),
                    PaddingLeft = UDimNew(0, 10),
                    PaddingRight = UDimNew(0, 10)
                })

                Instances:Create("UIListLayout", {
                    Parent = Items["Flyout"].Instance,
                    Name = "\0",
                    Padding = UDimNew(0, 6),
                    SortOrder = Enum.SortOrder.LayoutOrder
                })

                Items["FlyoutTitle"] = Instances:Create("TextLabel", {
                    Parent = Items["Flyout"].Instance,
                    Name = "\0",
                    FontFace = Library.Font,
                    TextColor3 = Library.Theme["TextMuted"],
                    TextTransparency = 0.15,
                    Text = "",
                    Size = UDim2.new(1, 0, 0, 14),
                    BackgroundTransparency = 1,
                    BorderColor3 = FromRGB(0, 0, 0),
                    BorderSizePixel = 0,
                    LayoutOrder = 1,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextSize = 13,
                    ZIndex = 61
                }):AddToTheme({TextColor3 = 'TextMuted'})

                -- ── Loading overlay ──────────────────────────────────────
                -- Sits on top of every Window child while the host script is
                -- adding tabs/sections. Hidden by Window:HideLoading() — or
                -- auto-fades after 4s as a safety net.
                Items["LoadingOverlay"] = Instances:Create("Frame", {
                    Parent = Items["MainFrame"].Instance,
                    Name = "\0",
                    BackgroundColor3 = Library.Theme["Panel"],
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 1, 0),
                    Position = UDim2.new(0, 0, 0, 0),
                    ZIndex = 100,
                }):AddToTheme({BackgroundColor3 = 'Panel'})

                Instances:Create("UICorner", {
                    Parent = Items["LoadingOverlay"].Instance,
                    Name = "\0",
                    CornerRadius = UDimNew(0, 12),
                })

                Items["LoadingLogo"] = Instances:Create("ImageLabel", {
                    Parent = Items["LoadingOverlay"].Instance,
                    Name = "\0",
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2New(0.5, 0.5),
                    Position = UDim2.new(0.5, 0, 0.5, -64),
                    Size = UDim2FromOffset(96, 96),
                    Image = "rbxthumb://type=Asset&id=105411783129601&w=420&h=420",
                    ZIndex = 101,
                })

                Items["LoadingTitle"] = Instances:Create("TextLabel", {
                    Parent = Items["LoadingOverlay"].Instance,
                    Name = "\0",
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2New(0.5, 0.5),
                    Position = UDim2.new(0.5, 0, 0.5, 8),
                    Size = UDim2FromOffset(400, 32),
                    FontFace = Library.Font,
                    Text = (Window.Name and Window.Name .. " — Loading…") or "Loading…",
                    TextColor3 = Library.Theme["TextStrong"] or Library.Theme["Text"],
                    TextSize = 22,
                    ZIndex = 101,
                }):AddToTheme({TextColor3 = 'Text'})

                Items["LoadingSub"] = Instances:Create("TextLabel", {
                    Parent = Items["LoadingOverlay"].Instance,
                    Name = "\0",
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2New(0.5, 0.5),
                    Position = UDim2.new(0.5, 0, 0.5, 36),
                    Size = UDim2FromOffset(400, 18),
                    FontFace = Library.Font,
                    Text = "preparing the interface",
                    TextColor3 = Library.Theme["TextMuted"],
                    TextSize = 13,
                    TextTransparency = 0.15,
                    ZIndex = 101,
                }):AddToTheme({TextColor3 = 'TextMuted'})

                -- Tiny animated dots after the subtitle text
                task.spawn(function()
                    local dots = {"", ".", "..", "..."}
                    local i = 1
                    while Items["LoadingOverlay"] and Items["LoadingOverlay"].Instance and Items["LoadingOverlay"].Instance.Parent do
                        if Items["LoadingSub"] and Items["LoadingSub"].Instance and Items["LoadingSub"].Instance.Parent then
                            Items["LoadingSub"].Instance.Text = "preparing the interface" .. dots[i]
                        end
                        i = (i % #dots) + 1
                        task.wait(0.3)
                    end
                end)

                Window.IsLoading = true

                Window.Items = Items
            end

            function Window:GetSidebarGroup(Name)
                Name = tostring(Name or "")

                local GroupKey = Name ~= "" and Name or "__default"
                if Window.SidebarGroups[GroupKey] then
                    return Window.SidebarGroups[GroupKey]
                end

                Window.SidebarGroupCount += 1

                -- Group labels disabled: tabs render as a flat list with no
                -- "Settings" / category headers between them.
                local HasLabel = false
                local GroupItems = { } do
                    GroupItems["Group"] = Instances:Create("Frame", {
                        Parent = Items["Pages"].Instance,
                        Name = "\0",
                        BackgroundTransparency = 1,
                        BorderColor3 = FromRGB(0, 0, 0),
                        Size = UDim2.new(1, 0, 0, 0),
                        BorderSizePixel = 0,
                        AutomaticSize = Enum.AutomaticSize.Y
                    })

                    GroupItems["Group"].Instance.LayoutOrder = Window.SidebarGroupCount
                    GroupItems.HasLabel = HasLabel

                    GroupItems["Layout"] = Instances:Create("UIListLayout", {
                        Parent = GroupItems["Group"].Instance,
                        Name = "\0",
                        Padding = UDimNew(0, HasLabel and 10 or 0),
                        SortOrder = Enum.SortOrder.LayoutOrder
                    })

                    GroupItems["Label"] = Instances:Create("TextLabel", {
                        Parent = GroupItems["Group"].Instance,
                        Name = "\0",
                        Visible = HasLabel,
                        FontFace = Library.Font,
                        TextColor3 = Library.Theme["TextMuted"],
                        TextTransparency = 0.05,
                        Text = Name,
                        Size = UDim2.new(1, 0, 0, 14),
                        BackgroundTransparency = 1,
                        BorderColor3 = FromRGB(0, 0, 0),
                        BorderSizePixel = 0,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextSize = 14
                    }):AddToTheme({TextColor3 = 'TextMuted'})

                    GroupItems["Buttons"] = Instances:Create("Frame", {
                        Parent = GroupItems["Group"].Instance,
                        Name = "\0",
                        BackgroundTransparency = 1,
                        BorderColor3 = FromRGB(0, 0, 0),
                        Size = UDim2.new(1, 0, 0, 0),
                        BorderSizePixel = 0,
                        AutomaticSize = Enum.AutomaticSize.Y
                    })

                    Instances:Create("UIListLayout", {
                        Parent = GroupItems["Buttons"].Instance,
                        Name = "\0",
                        Padding = UDimNew(0, 4),
                        SortOrder = Enum.SortOrder.LayoutOrder
                    })
                end

                Window.SidebarGroups[GroupKey] = GroupItems

                if type(Window.RefreshSidebarGroupLayout) == "function" then
                    Window:RefreshSidebarGroupLayout(GroupItems)
                end

                return GroupItems
            end

            -- ══════════════════════════════════════════════════════════════
            -- Panes (tabs + sub-tabs)
            -- ══════════════════════════════════════════════════════════════
            -- A "pane" is anything occupying the content area: a tab with no children, or
            -- a sub-tab. Activation is centralised here so the accordion, the rail and the
            -- sidebar highlights stay in sync with what is on screen.

            function Window:RegisterPane(Pane)
                if type(Pane) ~= "table" then
                    return
                end

                TableInsert(Window.Panes, Pane)
                return Pane
            end

            function Window:ActivatePane(Pane, Animate)
                if type(Pane) ~= "table" or not Pane.IsPane then
                    return
                end

                -- Clicking a tab that only acts as a container opens the sub-tab that was
                -- active last (or the first one).
                if type(Pane.GetDefaultPane) == "function" then
                    Pane = Pane:GetDefaultPane() or Pane
                end

                local UseTween = Animate ~= false
                local OwnerPage = Pane.IsSubTab and Pane.Parent or Pane
                local Dirty = { }

                for _, Other in next, Window.Panes do
                    if Other ~= Pane and (Other.Active or Other.Hovered) then
                        Other.Active = false
                        Other.Hovered = false
                        Dirty[Other] = true
                    end
                end

                if not Pane.Active or Pane.Hovered then
                    Dirty[Pane] = true
                end

                Pane.Active = true
                Pane.Hovered = false
                Window.ActivePane = Pane

                if Pane.IsSubTab then
                    OwnerPage.LastActiveSub = Pane
                end

                for _, Page in next, Window.Pages do
                    local ChildActive = (Page == OwnerPage) and Pane.IsSubTab and true or false

                    if Page.ChildActive ~= ChildActive then
                        Page.ChildActive = ChildActive
                        Dirty[Page] = true
                    end
                end

                for Item in next, Dirty do
                    if type(Item.RefreshVisualState) == "function" then
                        Item:RefreshVisualState(UseTween)
                    end
                end

                for _, Page in next, Window.Pages do
                    if type(Page.SetExpanded) == "function" then
                        local ShouldExpand = (Page == OwnerPage) and Page:HasSubTabs()

                        if Page.Expanded ~= ShouldExpand then
                            Page:SetExpanded(ShouldExpand, UseTween)
                        end
                    end
                end

                if type(OwnerPage.RefreshRailThumb) == "function" then
                    OwnerPage:RefreshRailThumb(UseTween)
                end

                return Pane
            end

            -- ══════════════════════════════════════════════════════════════
            -- Flyout de sub-tabs (sidebar colapsada)
            -- ══════════════════════════════════════════════════════════════

            -- The ScreenGui uses ZIndexBehavior.Global, so the floating panel only sits in
            -- front if all its descendants rise with it.
            function Window:ApplyFlyoutZIndex(Root, Value)
                if not Root then
                    return
                end

                if Root:IsA("GuiObject") then
                    Root.ZIndex = Value
                end

                for _, Descendant in next, Root:GetDescendants() do
                    if Descendant:IsA("GuiObject") then
                        Descendant.ZIndex = Value
                    end
                end
            end

            function Window:CloseFlyout()
                local Page = Window.FlyoutPage

                if not Page then
                    return
                end

                Window.FlyoutPage = nil

                local Metrics = Library.SubTabMetrics
                local SubList = Page.Items and Page.Items["SubList"]
                local Padding = Page.Items and Page.Items["SubListPadding"]

                if SubList and SubList.Instance then
                    Window:ApplyFlyoutZIndex(SubList.Instance, 1)
                    SubList.Instance.Parent = Page.Items["SubHolder"].Instance
                end

                if Padding and Padding.Instance then
                    Padding.Instance.PaddingTop = UDimNew(0, Metrics.PadTop)
                    Padding.Instance.PaddingBottom = UDimNew(0, Metrics.PadBottom)
                    Padding.Instance.PaddingLeft = UDimNew(0, Metrics.IndentLeft)
                end

                Items["Flyout"].Instance.Visible = false

                if type(Page.RefreshSubHolder) == "function" then
                    Page:RefreshSubHolder(false)
                end
            end

            function Window:OpenFlyout(Page)
                if type(Page) ~= "table" or type(Page.HasSubTabs) ~= "function" or not Page:HasSubTabs() then
                    return
                end

                Window:CloseFlyout()
                Window.FlyoutPage = Page

                local Metrics = Library.SubTabMetrics
                local SubList = Page.Items["SubList"]
                local Padding = Page.Items["SubListPadding"]
                local Count = #Page.SubTabs

                Padding.Instance.PaddingTop = UDimNew(0, 0)
                Padding.Instance.PaddingBottom = UDimNew(0, 0)
                Padding.Instance.PaddingLeft = UDimNew(0, 0)

                SubList.Instance.LayoutOrder = 2
                SubList.Instance.Parent = Items["Flyout"].Instance
                Window:ApplyFlyoutZIndex(SubList.Instance, 61)

                Items["FlyoutTitle"].Instance.Text = tostring(Page.Name or "")

                -- AutomaticSize.Y only resolves next frame, so the height for the clamp is
                -- computed by hand.
                local FlyoutHeight = 20 + 14 + 6 + (Count * Metrics.Height) + ((Count - 1) * Metrics.Gap)
                local MainFrame = Items["MainFrame"].Instance
                local Button = Page.Items["Inactive"].Instance
                local OffsetY = Button.AbsolutePosition.Y - MainFrame.AbsolutePosition.Y - 6
                local MaxY = MathClamp(MainFrame.AbsoluteSize.Y - FlyoutHeight - 10, 10, 99999)

                Items["Flyout"].Instance.Position = UDim2FromOffset(
                    Window.CollapsedSidebarWidth + 8,
                    MathClamp(OffsetY, 10, MaxY)
                )
                Items["Flyout"].Instance.Visible = true

                if type(Page.RefreshSubHolder) == "function" then
                    Page:RefreshSubHolder(false)
                end
            end

            function Window:ToggleFlyout(Page)
                if Window.FlyoutPage == Page then
                    Window:CloseFlyout()
                    return
                end

                Window:OpenFlyout(Page)
            end

            -- Clique fora fecha o flyout.
            Library:Connect(UserInputService.InputBegan, function(Input)
                if not Window.FlyoutPage then
                    return
                end

                if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                    return
                end

                local Flyout = Items["Flyout"].Instance
                local Position = Input.Position
                local TopLeft = Flyout.AbsolutePosition
                local BottomRight = TopLeft + Flyout.AbsoluteSize

                local InsideFlyout = Position.X >= TopLeft.X and Position.X <= BottomRight.X
                    and Position.Y >= TopLeft.Y and Position.Y <= BottomRight.Y

                if InsideFlyout then
                    return
                end

                -- The tab's own button is handled by its own handler (toggle).
                local Button = Window.FlyoutPage.Items["Inactive"].Instance
                local ButtonTopLeft = Button.AbsolutePosition
                local ButtonBottomRight = ButtonTopLeft + Button.AbsoluteSize

                local InsideButton = Position.X >= ButtonTopLeft.X and Position.X <= ButtonBottomRight.X
                    and Position.Y >= ButtonTopLeft.Y and Position.Y <= ButtonBottomRight.Y

                if InsideButton then
                    return
                end

                Window:CloseFlyout()
            end)

            function Window:RefreshSidebarHeaderLayout()
                local Collapsed = Window.IsSidebarCollapsed
                local ShowLogo = Collapsed and HasLogo

                if Items["Logo"] then
                    Items["Logo"].Instance.Visible = ShowLogo
                    Items["Logo"].Instance.Size = ShowLogo and UDim2FromOffset(HeaderLogoSize, HeaderLogoSize) or UDim2FromOffset(0, 0)
                end

                if Items["Brand"] then
                    Items["Brand"].Instance.Visible = not Collapsed
                    Items["Brand"].Instance.AutomaticSize = (not Collapsed) and Enum.AutomaticSize.X or Enum.AutomaticSize.None
                    Items["Brand"].Instance.Size = (not Collapsed) and UDim2.new(0, 0, 1, 0) or UDim2FromOffset(0, 0)
                end

                if Items["TopContentLayout"] then
                    Items["TopContentLayout"].Instance.Padding = UDimNew(0, ShowLogo and 10 or 0)
                end

                if Items["BrandLayout"] then
                    Items["BrandLayout"].Instance.Padding = UDimNew(0, (not Collapsed and BrandSecondary) and 12 or 0)
                end

                Items["TopContent"].Instance.Visible = not Collapsed or ShowLogo
                Items["CompactBadge"].Instance.Visible = Collapsed and not HasLogo
                Items["Title"].Instance.Visible = not Collapsed

                if Items["TitleSecondary"] then
                    Items["TitleSecondary"].Instance.Visible = not Collapsed
                end
            end

            function Window:RefreshSidebarGroupLayout(GroupItems)
                if type(GroupItems) ~= "table" then
                    return
                end

                local ShowLabel = GroupItems.HasLabel and not Window.IsSidebarCollapsed

                if GroupItems["Label"] then
                    GroupItems["Label"].Instance.Visible = ShowLabel
                end

                if GroupItems["Layout"] then
                    GroupItems["Layout"].Instance.Padding = UDimNew(0, ShowLabel and 10 or 0)
                end
            end

            function Window:RefreshSidebarPageLayout(Page)
                if type(Page) ~= "table" or type(Page.Items) ~= "table" then
                    return
                end

                local PageItems = Page.Items
                local Collapsed = Window.IsSidebarCollapsed
                local IsActiveOrHovered = Page.Active or Page.Hovered

                if PageItems["Text"] then
                    PageItems["Text"].Instance.Visible = not Collapsed
                    PageItems["Text"].Instance.TextTransparency = Collapsed and 1 or (Page.Active and 0 or 0.22)
                    PageItems["Text"].Instance.Position = UDim2.new(0, 44, 0.5, 0)
                end

                if PageItems["Background"] then
                    PageItems["Background"].Instance.AnchorPoint = Collapsed and Vector2New(0.5, 0.5) or Vector2New(0, 0)
                    PageItems["Background"].Instance.Position = Collapsed and UDim2.new(0.5, 0, 0.5, 0) or UDim2.new(0, 0, 0, 0)
                    PageItems["Background"].Instance.Size = Collapsed and UDim2FromOffset(42, 42) or UDim2.new(1, 0, 1, 0)
                end

                if PageItems["Stroke"] then
                    PageItems["Stroke"].Instance.Transparency = Collapsed and (IsActiveOrHovered and 0.25 or 1) or PageItems["Stroke"].Instance.Transparency
                end

                if PageItems["AccentBar"] then
                    PageItems["AccentBar"].Instance.Visible = not Collapsed
                end

                if PageItems["Icon"] then
                    PageItems["Icon"].Instance.AnchorPoint = Collapsed and Vector2New(0.5, 0.5) or Vector2New(0, 0.5)
                    PageItems["Icon"].Instance.Position = Collapsed and UDim2.new(0.5, 0, 0.5, 0) or UDim2.new(0, 16, 0.5, 0)
                    PageItems["Icon"].Instance.Size = Collapsed and UDim2FromOffset(18, 18) or UDim2FromOffset(16, 16)
                end
            end

            function Window:RefreshSidebarLayout(Animate)
                local SidebarWidth = Window.IsSidebarCollapsed and Window.CollapsedSidebarWidth or Window.ExpandedSidebarWidth
                local NewContentOffset = SidebarWidth + Window.SidebarGap
                local SidebarTweenInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

                if Items["SidebarToggleIcon"] then
                    Items["SidebarToggleIcon"].Instance.Image = Library:ResolveIcon(Window.IsSidebarCollapsed and "chevrons-right" or "chevrons-left")
                end

                Window:RefreshSidebarHeaderLayout()

                for _, GroupItems in next, Window.SidebarGroups do
                    Window:RefreshSidebarGroupLayout(GroupItems)
                end

                for _, Page in next, Window.Pages do
                    if type(Page.RefreshVisualState) == "function" then
                        Page:RefreshVisualState(false)
                    else
                        Window:RefreshSidebarPageLayout(Page)
                    end

                    -- Collapsing the sidebar closes the inline accordion (no room for it);
                    -- expanding back reopens the active tab's.
                    if type(Page.RefreshSubHolder) == "function" then
                        Page:RefreshSubHolder(false)
                    end
                end

                if Animate then
                    Items["Sidebar"]:Tween(SidebarTweenInfo, {Size = UDim2.new(0, SidebarWidth, 1, 0)})
                    Items["ContentShell"]:Tween(SidebarTweenInfo, {
                        Position = UDim2FromOffset(NewContentOffset, 0),
                        Size = UDim2.new(1, -NewContentOffset, 1, 0)
                    })
                else
                    Items["Sidebar"].Instance.Size = UDim2.new(0, SidebarWidth, 1, 0)
                    Items["ContentShell"].Instance.Position = UDim2FromOffset(NewContentOffset, 0)
                    Items["ContentShell"].Instance.Size = UDim2.new(1, -NewContentOffset, 1, 0)
                end
            end

            function Window:SetSidebarCollapsed(Bool)
                Bool = Bool and true or false

                if Window.IsSidebarCollapsed == Bool then
                    return
                end

                Window:CloseFlyout()

                Window.IsSidebarCollapsed = Bool
                Window:RefreshSidebarLayout(true)
            end

            function Window:ToggleSidebar()
                Window:SetSidebarCollapsed(not Window.IsSidebarCollapsed)
            end

            function Window:RegisterVisualRefresher(Callback)
                if type(Callback) ~= "function" then
                    return
                end

                TableInsert(Window.VisualRefreshers, Callback)
                return Callback
            end

            function Window:RefreshVisualStates()
                for _, Callback in next, Window.VisualRefreshers do
                    Library:SafeCall(Callback)
                end
            end

            function Window:SetCenter()
                local CenterPosition = Items["MainFrame"].Instance.AbsolutePosition
                task.wait()
                Items["MainFrame"].Instance.AnchorPoint = Vector2New(0, 0)

                Items["MainFrame"].Instance.Position = UDim2.new(0, CenterPosition.X, 0, CenterPosition.Y)
            end

            function Window:SetMaximized(Bool)
                if Window.IsMaximized == Bool then
                    return
                end

                Window.IsMaximized = Bool
                Window:FitToScreen()

                if Items["ExpandIcon"] then
                    Items["ExpandIcon"].Instance.Image = self:ResolveIcon(Window.IsMaximized and "minimize-2" or "maximize-2")
                end

                if Bool then
                    Window.RestorePosition = Items["MainFrame"].Instance.Position
                    Window.RestoreSize = Items["MainFrame"].Instance.Size

                    local ScreenSize = Library.Holder.Instance.AbsoluteSize
                    local NewPosition = UDim2FromOffset(12, 12)
                    local NewSize = UDim2FromOffset(ScreenSize.X - 24, ScreenSize.Y - 24)

                    Items["MainFrame"]:Tween(TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        Position = NewPosition
                    })
                    Items["MainFrame"]:Tween(TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        Size = NewSize
                    })
                else
                    Items["MainFrame"]:Tween(TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        Position = Window.RestorePosition or UDim2FromOffset(60, 60)
                    })
                    Items["MainFrame"]:Tween(TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        Size = Window.RestoreSize or UDim2FromOffset(960, 560)
                    })
                end
            end

            function Window:ToggleMaximize()
                Window:SetMaximized(not Window.IsMaximized)
            end

            -- When the user drags a maximised window, it returns to its previous size and
            -- ends up positioned under the cursor — standard OS window behaviour
            -- (Windows/macOS). The position is set immediately (so MakeDraggable's drag
            -- maths captures the right point), but the size animates smoothly.
            Items["MainFrame"].OnDragStarted = function(Input)
                if not Window.IsMaximized then
                    return
                end

                Window.IsMaximized = false
                if Items["ExpandIcon"] then
                    Items["ExpandIcon"].Instance.Image = Window:ResolveIcon("maximize-2")
                end

                local RestoreSize = Window.RestoreSize or UDim2FromOffset(960, 560)
                local Frame = Items["MainFrame"].Instance

                local TargetWidth = RestoreSize.X.Offset
                if TargetWidth == 0 then
                    TargetWidth = Frame.AbsoluteSize.X
                end

                -- Places the window with the cursor near the centre of the title bar —
                -- instantly, so as not to break the drag delta capture.
                local AnchorOffsetX = TargetWidth * Frame.AnchorPoint.X
                local AnchorOffsetY = 20 * Frame.AnchorPoint.Y
                local NewX = Input.Position.X - (TargetWidth / 2) + AnchorOffsetX
                local NewY = Input.Position.Y - 20 + AnchorOffsetY

                Frame.Position = UDim2FromOffset(NewX, math.max(0, NewY))

                -- Tween the Size only (the position is being updated by the drag, so it cannot
                -- be animated without conflicting with MakeDraggable).
                TweenService:Create(
                    Frame,
                    TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                    { Size = RestoreSize }
                ):Play()
            end

            function Window:SetOpen(Bool)
                Bool = Bool and true or false

                if Window.IsOpen == Bool then
                    return
                end

                Window.IsOpen = Bool

                if Window.IsOpen then 
                    Window:RefreshVisualStates()
                end

                Items["MainFrame"].Instance.Visible = Window.IsOpen
            end

            local function ConnectWindowControl(Button, HoverTransparency, Callback)
                Button:Connect("MouseEnter", function()
                    Button:Tween(nil, {BackgroundTransparency = HoverTransparency or 0})
                end)

                Button:Connect("MouseLeave", function()
                    Button:Tween(nil, {BackgroundTransparency = 0.06})
                end)

                Button:Connect("MouseButton1Down", Callback)
            end

            if Items["SidebarButton"] then
                ConnectWindowControl(Items["SidebarButton"], 0, function()
                    Window:ToggleSidebar()
                end)
            end

            ConnectWindowControl(Items["MinimizeButton"], 0, function()
                Window:SetOpen(false)
            end)

            ConnectWindowControl(Items["ExpandButton"], 0, function()
                Window:ToggleMaximize()
            end)

            ConnectWindowControl(Items["CloseButton"], 0, function()
                Library:Unload()
            end)

            Library:Connect(UserInputService.InputBegan, function(Input)
                if tostring(Input.KeyCode) == Library.MenuKeybind or tostring(Input.UserInputType) == Library.MenuKeybind then
                    Window:SetOpen(not Window.IsOpen)
                end
            end)

            Window:RefreshSidebarLayout(false)

            if Window.DefaultSidebarCollapsed then
                Window.IsSidebarCollapsed = true
                Window:RefreshSidebarLayout(false)
            end

            Window:SetCenter()
            task.wait()
            Window:SetOpen(true)
            return setmetatable(Window, Library)
        end
