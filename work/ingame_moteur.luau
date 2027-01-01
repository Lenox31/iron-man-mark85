--[[
Armure portee dans Build a Boat for Treasure. Genere par work/ingame.py : modifier le generateur ou work/ingame_moteur.luau.
1. Construire : l'Autobuild du F/A-18 pose les plaques avec les outils du jeu et les blocs de TON inventaire.
2. Lancer le bateau dans le jeu, pour que les plaques ne soient plus ancrees.
3. Enfiler / retirer : les plaques volent vers leur membre, le suivent, puis reviennent.
Il faut : la fenetre du F/A-18 ouverte et un avatar R6. Le plan est lu en ligne, en memoire : rien n'est ecrit sur la machine.
Jamais teste en jeu. Le mouvement suppose que ton client simule tes blocs lances (verifie avant chaque depart si l'executeur le permet).
]]
local PLAN = --[[PLAN]]nil
local DATA = --[[DATA]]nil
local CONFIG = { FLIGHT = 0.8, STEP = 0.16, ARC = 1.1, HIDE_BODY = true, URL = "https://raw.githubusercontent.com/Lenox31/iron-man-mark85/main/outputs/INGAME/" .. PLAN .. ".Build" }          -- memes reglages que la version Studio
local RunService = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.ArmureStop then pcall(env.ArmureStop) end

-- ===== calcul pur =====
local function ease(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function launchTime(stage) return (stage - 1) * CONFIG.STEP end
local function poseAt(from, to, t)
	local k = ease(t)
	return from:Lerp(to, k) + Vector3.new(0, CONFIG.ARC * 4 * k * (1 - k), 0)
end
local goals, total, last = {}, 0, 0          -- ID du bloc -> membre, etape, plaque, place sur le membre
for index, p in ipairs(DATA) do
	last = math.max(last, p.stage)
	for _, b in ipairs(p.blocks) do
		goals[b[1]] = { limb = p.limb, stage = p.stage, panel = index, cf = CFrame.new(b[2], b[3], b[4]) * CFrame.Angles(b[5], b[6], b[7]) }
		total += 1
	end
end

-- ===== etat =====
local say = function(_) end
local items, pieces = nil, {}          -- blocs poses par l'Autobuild ; ensembles soudes a deplacer
local worn, moving, building, loop, died = false, false, false, nil, nil
local hidden = {}
local function reveal()
	for item, alpha in pairs(hidden) do if item.Parent then item.Transparency = alpha end end
	table.clear(hidden)
end
local function conceal(character)
	for _, item in ipairs(character:GetDescendants()) do
		if (item:IsA("BasePart") or item:IsA("Decal")) and not item:FindFirstAncestorOfClass("Tool") then
			hidden[item] = item.Transparency
			item.Transparency = 1
		end
	end
end
local function partOf(item) return item.model and item.model.Parent and item.model:FindFirstChild("PPart") or nil end

-- ===== construction avec l'inventaire =====
local function construct()
	local autobuild = env.Autobuild
	if not autobuild then error("ouvre d'abord la fenetre du F/A-18 (LANCER.luau)", 0) end
	if autobuild.state.busy then error("l'Autobuild travaille deja", 0) end
	say("Lecture du plan en ligne...")
	autobuild.choose({ path = CONFIG.URL, name = PLAN, online = true })          -- online : l'Autobuild le garde en memoire
	if autobuild.state.path ~= CONFIG.URL then error("plan introuvable en ligne : depot prive ou connexion coupee", 0) end
	local list = autobuild.state.items
	if autobuild.state.name ~= PLAN or not list or #list ~= total then error("plan illisible ou different de ce script", 0) end
	local _, _, missing, outside = autobuild.survey(list)
	if #missing > 0 then error("il te manque : " .. table.concat(missing, ", "), 0) end          -- rien n'est pose si le stock ne suffit pas
	if outside > 0 then error(outside .. " blocs hors du terrain : deplace le plan dans l'onglet Autobuild", 0) end
	local done, ok, result = false, false, nil
	say("Construction avec ton inventaire...")
	autobuild.run(function()
		ok, result = pcall(autobuild.build)
		done = true
		if not ok then error(result, 0) end
	end)
	while not done do task.wait(0.1) end
	if not ok then error(tostring(result), 0) end
	items = list
	if result.placed < total then error(("%d / %d blocs poses : refais Clear plot puis Construire"):format(result.placed, total), 0) end
	say(("%d blocs poses. Lance le bateau, puis Enfiler"):format(result.placed))
end

-- ===== regroupement : un ensemble soude = une piece a deplacer =====
local function collect()
	if not items then error("construis l'armure d'abord", 0) end
	local found, seen, owned, lost = {}, {}, 0, 0
	for _, item in ipairs(items) do
		local part, goal = partOf(item), goals[item.id]
		if part and goal then
			if part.Anchored then error("lance le bateau d'abord : les plaques sont encore ancrees", 0) end
			local root = part.AssemblyRootPart or part
			local piece = seen[root]
			if not piece then
				piece = { part = part, goal = goal, parts = {} }
				seen[root] = piece
				found[#found + 1] = piece
				if not isnetworkowner or isnetworkowner(root) then owned += 1 end
			elseif piece.goal.panel ~= goal.panel then
				error("deux plaques sont soudees ensemble : refais Clear plot puis Construire", 0)
			end
			piece.parts[#piece.parts + 1] = part
		else
			lost += 1
		end
	end
	if #found == 0 then error("aucune plaque trouvee : reconstruis l'armure", 0) end
	if owned < #found then error(("ton client ne controle que %d plaques sur %d : approche-toi et reessaie"):format(owned, #found), 0) end
	return found, lost
end
local function move(piece, target, velocity)
	local root = piece.part.AssemblyRootPart or piece.part
	root.CFrame = target * piece.part.CFrame:ToObjectSpace(root.CFrame)
	root.AssemblyLinearVelocity = velocity
	root.AssemblyAngularVelocity = Vector3.zero
end

-- ===== port =====
local function halt()
	if loop then loop:Disconnect() loop = nil end
	if died then died:Disconnect() died = nil end
	reveal()
	worn, moving = false, false
end
local function restore() for _, piece in ipairs(pieces) do for part, collide in pairs(piece.collide or {}) do if part.Parent then part.CanCollide = collide end end end end
local function animate(character, putOn, finished)
	local start = os.clock()
	for _, piece in ipairs(pieces) do
		piece.from, piece.at = nil, launchTime(putOn and piece.goal.stage or last - piece.goal.stage + 1)
	end
	if loop then loop:Disconnect() end
	moving = true
	loop = RunService.Heartbeat:Connect(function()
		if putOn and not character:IsDescendantOf(workspace) then restore() halt() say("Armure arretee") return end
		local now, pending = os.clock() - start, 0
		for _, piece in ipairs(pieces) do
			local limb = character:FindFirstChild(piece.goal.limb)
			if piece.part.Parent and (limb or not putOn) then          -- un bloc detruit est ignore
				local t = (now - piece.at) / CONFIG.FLIGHT
				if t < 1 then pending += 1 end
				local body = limb and limb.CFrame * piece.goal.cf
				if t < 0 then
					if putOn then move(piece, piece.stand, Vector3.zero) elseif body then move(piece, body, limb.AssemblyLinearVelocity) end
				else
					piece.from = piece.from or piece.part.CFrame
					local target = putOn and body or piece.stand          -- recalcule a chaque image : le joueur peut bouger
					move(piece, t >= 1 and target or poseAt(piece.from, target, t), putOn and limb.AssemblyLinearVelocity or Vector3.zero)
				end
			end
		end
		if pending == 0 and moving then moving = false finished() end
	end)
end
local function toggle()
	if moving or building then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then error("ton personnage n'est pas pret", 0) end
	if not worn then
		if humanoid.RigType ~= Enum.HumanoidRigType.R6 then error("avatar R6 necessaire", 0) end
		local lost
		pieces, lost = collect()
		for _, piece in ipairs(pieces) do
			piece.stand, piece.collide = piece.part.CFrame, {}
			for _, part in ipairs(piece.parts) do piece.collide[part] = part.CanCollide part.CanCollide = false end
		end
		died = humanoid.Died:Connect(function() restore() halt() say("Armure arretee") end)
		say("Assemblage...")
		animate(character, true, function()
			worn = true
			if CONFIG.HIDE_BODY then conceal(character) end
			say(lost > 0 and ("Armure portee, %d blocs manquants"):format(lost) or "Armure portee")
		end)
	else
		reveal()
		say("Retrait...")
		animate(character, false, function() restore() halt() say("Armure retiree") end)
	end
end

-- ===== fenetre =====
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "ArmureJeu", false, 60
local card = Instance.new("Frame")
card.Size, card.Position, card.BackgroundColor3, card.BorderSizePixel = UDim2.fromOffset(300, 128), UDim2.new(0, 20, 1, -160), Color3.fromRGB(18, 28, 40), 0
card.Active, card.Parent = true, gui
local function text(class, label, x, y, w, h)
	local o = Instance.new(class)
	o.Position, o.Size, o.Text, o.TextSize, o.Font = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), label, 14, Enum.Font.BuilderSansMedium
	o.TextColor3, o.BackgroundColor3, o.BorderSizePixel, o.TextWrapped = Color3.fromRGB(240, 246, 252), Color3.fromRGB(40, 62, 82), 0, true
	o.Parent = card
	return o
end
local status = text("TextLabel", total .. " blocs dans le plan", 10, 8, 280, 62)
status.BackgroundTransparency = 1
say = function(message) status.Text = message end
local function button(label, x, work)
	text("TextButton", label, x, 80, 135, 36).Activated:Connect(function()
		if building then return end
		local ok, problem = pcall(work)
		if not ok then say(tostring(problem)) end
	end)
end
button("1. Construire", 10, function()
	if moving or worn then error("retire l'armure d'abord", 0) end
	building = true
	local ok, problem = pcall(construct)
	building = false
	if not ok then error(problem, 0) end
end)
button("2. Enfiler / retirer", 155, toggle)
gui.Parent = (gethui and gethui()) or player:WaitForChild("PlayerGui")
env.ArmureStop = function() restore() halt() gui:Destroy() env.ArmureStop = nil end
