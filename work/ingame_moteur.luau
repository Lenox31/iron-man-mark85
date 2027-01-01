--[[
Armure portee dans Build a Boat for Treasure, dans un onglet de la fenetre du F/A-18. Genere par work/ingame.py.
1. Build : l'Autobuild pose chaque plaque a plat sur ton terrain, en grille carree, avec les blocs de TON inventaire.
2. Equip : le PropertiesTool du jeu les libere sur place (reglage Anchored), sans Launch ; elles volent vers leur membre
   et le suivent, puis le jetpack vient dans le dos. Unequip : trajet inverse, puis elles sont ancrees de nouveau.
Avatar R6 ou R15. Le plan est lu en ligne, en memoire : rien n'est ecrit sur la machine.
Jamais teste en jeu. Le mouvement suppose que ton client simule tes blocs liberes ; c'est verifie si l'executeur le permet.
]]
local PLAN = --[[PLAN]]nil
local DATA = --[[DATA]]nil
local CONFIG = {
	URL = "https://raw.githubusercontent.com/Lenox31/iron-man-mark85/main/outputs/INGAME/" .. PLAN .. ".Build",
	PANEL_URL = "https://raw.githubusercontent.com/Lenox31/F-A-18/main/LANCER.luau",
	FLIGHT = 0.8, STEP = 0.16, ARC = 1.1, HIDE_BODY = true,          -- memes reglages que la version Studio
	GAP = 0.6, MARGIN = 4, LIFT = 0.05,          -- studs : entre deux plaques, au bord du terrain, au-dessus du sol
	JETPACK = "JetPack",
	RELEASE_WAIT = 6, CONTROL_WAIT = 8, CHUNK = 150,          -- secondes, secondes, blocs par demande
}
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
local goals, total, last = {}, 0, 0          -- ID du bloc -> plaque, place sur le membre R6
for index, p in ipairs(DATA) do
	last = math.max(last, p.stage)
	local x, y, z = 0, 0, 0
	for _, b in ipairs(p.blocks) do
		goals[b[1]] = { panel = index, cf = CFrame.new(b[2], b[3], b[4]) * CFrame.Angles(b[5], b[6], b[7]) }
		x, y, z = x + b[2], y + b[3], z + b[4]
		total += 1
	end
	p.middle = Vector3.new(x / #p.blocks, y / #p.blocks, z / #p.blocks)
end
-- boite qui contient des blocs { cf, size }
local function bounds(list)
	local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, b in ipairs(list) do
		local c, s = { b.cf:GetComponents() }, { b.size.X / 2, b.size.Y / 2, b.size.Z / 2 }
		for axis = 1, 3 do
			local r = 1 + axis * 3
			local half = math.abs(c[r]) * s[1] + math.abs(c[r + 1]) * s[2] + math.abs(c[r + 2]) * s[3]
			lo[axis], hi[axis] = math.min(lo[axis], c[axis] - half), math.max(hi[axis], c[axis] + half)
		end
	end
	return Vector3.new(lo[1], lo[2], lo[3]), Vector3.new(hi[1], hi[2], hi[3])
end
-- groupes de blocs -> memes blocs couches sur leur face la plus fine, en grille carree de cases egales (repere du terrain)
-- les groupes "upright" (jetpack) restent debout, a droite de la grille
local function gridUp(groups, width, depth, ground)
	local plates, extras, cellX, cellZ = {}, {}, 0, 0
	for _, group in ipairs(groups) do
		local lo, hi = bounds(group.list)
		local d, turn = hi - lo, CFrame.new(0, 0, 0)
		if group.upright then extras[#extras + 1] = group
		else
			plates[#plates + 1] = group
			if d.Z <= d.X and d.Z <= d.Y then turn = CFrame.Angles(group.out.Z >= 0 and -math.pi / 2 or math.pi / 2, 0, 0)
			elseif d.X < d.Y then turn = CFrame.Angles(0, 0, group.out.X >= 0 and math.pi / 2 or -math.pi / 2) end
		end
		for _, b in ipairs(group.list) do b.cf = turn * b.cf end
		lo, hi = bounds(group.list)
		group.lo, group.size = lo, hi - lo
		if not group.upright then cellX, cellZ = math.max(cellX, group.size.X + CONFIG.GAP), math.max(cellZ, group.size.Z + CONFIG.GAP) end
	end
	local cell = math.max(cellX, cellZ)          -- cases carrees si le terrain le permet
	local side = math.ceil(math.sqrt(#plates))
	if side * cell <= width and math.ceil(#plates / side) * cell <= depth then cellX, cellZ = cell, cell end
	local extraX = 0
	for _, group in ipairs(extras) do extraX += group.size.X + CONFIG.GAP end
	local columns = math.clamp(math.floor((width - extraX) / cellX), 1, side)
	local rows = math.ceil(#plates / columns)
	local left, back = -(columns * cellX + extraX) / 2, -rows * cellZ / 2
	local function put(group, x, z)          -- x, z : centre voulu
		local move = Vector3.new(x - group.size.X / 2, ground + CONFIG.LIFT, z - group.size.Z / 2) - group.lo
		for _, b in ipairs(group.list) do b.cf = b.cf + move end
	end
	for index, group in ipairs(plates) do
		local column, row = (index - 1) % columns, math.floor((index - 1) / columns)
		put(group, left + (column + 0.5) * cellX, back + (row + 0.5) * cellZ)
	end
	local x, tall = left + columns * cellX, rows * cellZ
	for _, group in ipairs(extras) do
		put(group, x + (group.size.X + CONFIG.GAP) / 2, 0)
		x += group.size.X + CONFIG.GAP
		tall = math.max(tall, group.size.Z)
	end
	return columns * cellX + extraX <= width and tall <= depth, columns, rows
end

-- ===== etat =====
local say, refresh = function(_) end, function() end
local items, pieces = nil, {}          -- blocs poses par l'Autobuild ; ensembles soudes a deplacer
local worn, moving, building, loop, died = false, false, false, nil, nil
local hidden = {}          -- objet -> { propriete, valeur d'origine }
local function reveal()
	local list = hidden
	hidden = {}          -- vide d'abord : plus rien n'est recache pendant la remise en etat
	for o, saved in pairs(list) do pcall(function() o[saved[1]] = saved[2] end) end
end
local function hide(o, property, off)
	if hidden[o] then return false end
	hidden[o] = { property, o[property] }
	o[property] = off
	return true
end
local function conceal(character)
	for _, o in ipairs(character:GetDescendants()) do
		if (o:IsA("BasePart") or o:IsA("Decal")) and not o:FindFirstAncestorOfClass("Tool") and o.Name ~= "HumanoidRootPart" then hide(o, "Transparency", 1) end
	end
end
local function partOf(item) return item.model and item.model.Parent and item.model:FindFirstChild("PPart") or nil end
local function controlled(part) return not isnetworkowner or isnetworkowner(part) end

-- ===== pose au sol avec l'inventaire =====
local function arrange(list)
	local zone = workspace:FindFirstChild(tostring(player.TeamColor) .. "Zone")
	if not zone then error("No plot found for your team", 0) end
	local groups, extra = {}, {}
	for index, p in ipairs(DATA) do groups[index] = { list = {}, out = Vector3.new(-p.middle.X, 0, -p.middle.Z) } end          -- le plan regarde vers +Z, l'avatar vers -Z
	for _, item in ipairs(list) do
		local goal = goals[item.id]
		local entry = { item = item, cf = item.cf, size = item.size or Vector3.new(3, 3, 3) }
		if goal and item.size then table.insert(groups[goal.panel].list, entry)
		else extra[#extra + 1] = { list = { entry }, out = Vector3.new(0, 0, 1), upright = true } end
	end
	for _, group in ipairs(groups) do if #group.list == 0 then error("The plan does not match this script", 0) end end
	for _, group in ipairs(extra) do groups[#groups + 1] = group end
	local fits, columns, rows = gridUp(groups, zone.Size.X - 2 * CONFIG.MARGIN, zone.Size.Z - 2 * CONFIG.MARGIN, zone.Size.Y / 2)
	if not fits then error("Your plot is too small for this suit", 0) end
	for _, group in ipairs(groups) do for _, entry in ipairs(group.list) do entry.item.cf = entry.cf end end
	return columns, rows
end
local function construct()
	local autobuild = env.Autobuild
	if not autobuild then error("Autobuild is not loaded yet, try again in a few seconds", 0) end
	local state = autobuild.state
	if state.busy then error("Autobuild is already working", 0) end
	say("Loading the plan...")
	autobuild.choose({ path = CONFIG.URL, name = PLAN, online = true })          -- online : l'Autobuild le garde en memoire
	local list = state.items
	if state.path ~= CONFIG.URL or state.name ~= PLAN or not list then error("Plan not found online: private repository or no connection", 0) end
	local metal = 0
	for _, item in ipairs(list) do if goals[item.id] then metal += 1 end end
	if metal ~= total then error("The plan does not match this script", 0) end
	state.shift, state.turn, state.moved = Vector3.zero, 0, false
	for _, item in ipairs(list) do item.collide = true if item.kind == CONFIG.JETPACK then item.transparency = 1 end end          -- jetpack invisible pour tous (PropertiesTool, Transparency) ; collisions : sinon les plaques liberees traversent le sol ; ton client coupe leurs collisions pendant le port
	local columns, rows = arrange(list)
	local _, _, missing = autobuild.survey(list)
	local blocking, pack = {}, true
	for _, text in ipairs(missing) do
		if text:find(CONFIG.JETPACK, 1, true) then pack = false else blocking[#blocking + 1] = text end
	end
	if #blocking > 0 then error("You are missing: " .. table.concat(blocking, ", "), 0) end          -- rien n'est pose si les plaques ne sont pas toutes possibles
	local done, ok, result = false, false, nil
	say(("Building a %d x %d grid..."):format(columns, rows))
	autobuild.run(function()
		ok, result = pcall(autobuild.build)
		done = true
		if not ok then error(result, 0) end
	end)
	while not done do task.wait(0.1) end
	if not ok then error(tostring(result), 0) end
	items = list
	local placed = 0
	for _, item in ipairs(list) do if goals[item.id] and partOf(item) then placed += 1 end end
	if placed < total then error(("%d / %d blocks placed: Clear plot, then Build again"):format(placed, total), 0) end
	say("Ready. Stand near the plates and press Equip" .. (pack and "" or "\nNo JetPack in your inventory"))
end

-- ===== membres : R6 tel quel, R15 recalcule sur les proportions de l'avatar =====
local R6_SIZE = { Head = Vector3.new(1.2, 1.2, 1.2), Torso = Vector3.new(2, 2, 1) }
local GROUPS = { Head = { "Head" }, Torso = { "UpperTorso", "LowerTorso" } }
for _, side in ipairs({ "Left", "Right" }) do
	for _, name in ipairs({ "Arm", "Leg" }) do
		R6_SIZE[side .. " " .. name] = Vector3.new(1, 2, 1)
		GROUPS[side .. " " .. name] = { side .. "Upper" .. name, side .. "Lower" .. name, side .. (name == "Arm" and "Hand" or "Foot") }
	end
end
local function restPose(character)          -- place des membres au repos, sans l'animation en cours
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then error("Your character is not ready", 0) end
	local pose, joints, named = { [root] = CFrame.new(0, 0, 0) }, {}, {}
	local function link(a, atA, b, atB) if a and b and a ~= b then joints[#joints + 1] = { a, atA, b, atB } end end
	for _, o in ipairs(character:GetDescendants()) do
		if o:IsA("Motor6D") then link(o.Part0, o.C0, o.Part1, o.C1)
		elseif o:IsA("AnimationConstraint") then          -- articulations recentes de Roblox
			local a, b = o.Attachment0, o.Attachment1
			if a and b then link(a.Parent, a.CFrame, b.Parent, b.CFrame) end
		elseif o:IsA("Attachment") and o.Name:find("RigAttachment", 1, true) and o.Parent and o.Parent.Parent == character then
			local other = named[o.Name]          -- meme repere sur les deux membres qui se touchent
			if other then link(other.Parent, other.CFrame, o.Parent, o.CFrame) else named[o.Name] = o end
		end
	end
	local changed = true
	while changed do
		changed = false
		for _, k in ipairs(joints) do
			local a, atA, b, atB = k[1], k[2], k[3], k[4]
			if pose[a] and not pose[b] then pose[b] = pose[a] * atA * atB:Inverse() changed = true
			elseif pose[b] and not pose[a] then pose[a] = pose[b] * atB * atA:Inverse() changed = true end
		end
	end
	for _, part in ipairs(character:GetChildren()) do          -- dernier recours : la posture du moment
		if part:IsA("BasePart") and not pose[part] then pose[part] = root.CFrame:ToObjectSpace(part.CFrame) end
	end
	return pose
end
local function fit(character, r15)
	local out = {}
	if not r15 then
		for id, goal in pairs(goals) do out[id] = { limb = character:FindFirstChild(DATA[goal.panel].limb), cf = goal.cf } end
		return out
	end
	local pose, boxes = restPose(character), {}
	for name, list in pairs(GROUPS) do
		local entries = {}
		for _, partName in ipairs(list) do
			local part = character:FindFirstChild(partName)
			if part and pose[part] then entries[#entries + 1] = { cf = pose[part], size = part.Size } end
		end
		if #entries == 0 then error("Your avatar has no " .. name, 0) end
		local lo, hi = bounds(entries)
		boxes[name] = { middle = Vector3.new((lo.X + hi.X) / 2, (lo.Y + hi.Y) / 2, (lo.Z + hi.Z) / 2), size = hi - lo }
	end
	for id, goal in pairs(goals) do
		local p = DATA[goal.panel]
		local limb, b, six = character:FindFirstChild(p.r15), boxes[p.limb], R6_SIZE[p.limb]
		if not (limb and pose[limb]) then error("Your avatar has no " .. p.r15, 0) end
		local m = p.middle
		local target = Vector3.new(m.X * b.size.X / six.X, m.Y * b.size.Y / six.Y, m.Z * b.size.Z / six.Z)          -- la plaque se decale, sa taille ne change pas
		out[id] = { limb = limb, cf = pose[limb]:Inverse() * (goal.cf + (b.middle + target - m)) }
	end
	return out
end

-- ===== liberer ou ancrer avec le PropertiesTool : Anchored est une bascule, donc seulement les blocs qui different =====
local stands = {}          -- place au sol de chaque bloc avant d'etre libere
local function differing(anchored)
	local list = {}
	for _, item in ipairs(items or {}) do
		local part = partOf(item)
		if part and part.Anchored ~= anchored then list[#list + 1] = item.model end
	end
	return list
end
local function setAnchored(anchored)
	local list = differing(anchored)
	if #list == 0 then return true end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = character and character:FindFirstChild("PropertiesTool") or player.Backpack:FindFirstChild("PropertiesTool")
	local remote = tool and tool:FindFirstChild("SetPropertieRF")
	if not (humanoid and humanoid.Health > 0 and remote) then return false, "You need the PropertiesTool to free the plates" end
	if tool.Parent ~= character then tool.Parent = character task.wait(0.35) end
	for _ = 1, 2 do
		for at = 1, #list, CONFIG.CHUNK do
			local models = table.move(list, at, math.min(at + CONFIG.CHUNK - 1, #list), 1, {})
			task.spawn(function() pcall(function() remote:InvokeServer("Anchored", models) end) end)
		end
		local start = os.clock()
		repeat task.wait(0.05) list = differing(anchored) until #list == 0 or os.clock() - start > CONFIG.RELEASE_WAIT
		if #list == 0 then break end
	end
	pcall(function() humanoid:UnequipTools() end)
	return #list == 0, ("The game kept %d blocks %s"):format(#list, anchored and "free" or "anchored")
end

-- ===== regroupement : un ensemble soude = une piece a deplacer =====
local function collect(places)
	if not items then error("Press Build first", 0) end
	local found, seen, owned, lost = {}, {}, 0, 0
	for _, item in ipairs(items) do
		local goal = goals[item.id]
		local part = goal and partOf(item)
		if part then
			if part.Anchored then error("Some plates are still anchored: press Equip again", 0) end
			local root = part.AssemblyRootPart or part
			local piece = seen[root]
			if not piece then
				local place = places[item.id]
				piece = { part = part, panel = goal.panel, stage = DATA[goal.panel].stage, limb = place.limb, cf = place.cf, parts = {} }
				seen[root] = piece
				found[#found + 1] = piece
				if controlled(root) then owned += 1 end
			elseif piece.panel ~= goal.panel then
				error("Two plates are welded together: Clear plot, then Build again", 0)
			end
			piece.parts[#piece.parts + 1] = part
		elseif goal then
			lost += 1
		end
	end
	if #found == 0 then error("No plate found: Build the suit again", 0) end
	return found, lost, owned
end
local function move(part, target, velocity)
	local root = part.AssemblyRootPart or part
	root.CFrame = target * part.CFrame:ToObjectSpace(root.CFrame)
	root.AssemblyLinearVelocity = velocity
	root.AssemblyAngularVelocity = Vector3.zero
end

-- ===== jetpack : amene dans le dos, active par ce que le modele propose vraiment, puis cache =====
local gear = {}          -- connexions actives pendant le port
local function dropGear() for _, c in ipairs(gear) do c:Disconnect() end table.clear(gear) end
local function listen(signal, callback) gear[#gear + 1] = signal:Connect(callback) end
-- pieces, images, jauges (affichages, reperes 3D, faisceaux) ; flammes et fumee gardees. Le jeu met les jauges a jour : on les recache.
local function hideGear(o)
	local property, off
	if o:IsA("BasePart") or o:IsA("Decal") then property, off = "Transparency", 1
	elseif o:IsA("LayerCollector") or o:IsA("Beam") then property, off = "Enabled", false
	elseif o:IsA("GuiBase3d") then property, off = "Visible", false end
	if property and hide(o, property, off) then
		listen(o:GetPropertyChangedSignal(property), function() if hidden[o] and o[property] ~= off then o[property] = off end end)
	end
end
local function hideAll(root)
	hideGear(root)
	for _, o in ipairs(root:GetDescendants()) do hideGear(o) end
	listen(root.DescendantAdded, hideGear)
end
local function trigger(o, character, root)
	if o:IsA("ProximityPrompt") and fireproximityprompt then
		o.HoldDuration, o.RequiresLineOfSight, o.MaxActivationDistance = 0, false, 50
		fireproximityprompt(o)
	elseif o:IsA("ClickDetector") and fireclickdetector then fireclickdetector(o)
	elseif o:IsA("TouchTransmitter") and firetouchinterest then
		for _, body in ipairs({ root, character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") }) do
			firetouchinterest(body, o.Parent, 0)
			task.wait()          -- contact et fin de contact dans la meme image : le serveur peut ne rien voir
			firetouchinterest(body, o.Parent, 1)
		end
	end
end
local function wornPack(character)
	for _, o in ipairs(character:GetChildren()) do if o.Name:lower():find("jetpack", 1, true) then return o end end
	return nil
end
local function takeJetpack(character, humanoid)
	local part
	for _, item in ipairs(items or {}) do if item.kind == CONFIG.JETPACK then part = partOf(item) end end
	local already = wornPack(character)
	if already then hideAll(already) return "JetPack equipped" end
	if not part then return "No JetPack" end
	local root, model, added, trace = character:FindFirstChild("HumanoidRootPart"), part.Parent, false, {}
	hideAll(model)
	local function note(text)
		if #trace < 12 then trace[#trace + 1] = text print("[Suit] " .. text) end
	end
	listen(character.DescendantAdded, function(o)          -- ce que le jeu accroche a l'avatar
		if o:IsA("Sound") or o:IsA("Animation") then return end
		note("added " .. o.ClassName .. ":" .. o.Name)
		hideGear(o)
		if not added then added = true if worn then say("Suit on. JetPack equipped") end end
	end)
	listen(player.Backpack.ChildAdded, function(o)          -- ou un outil qu'il donne
		note("tool " .. o.Name)
		if o:IsA("Tool") then task.defer(function() if worn and o.Parent == player.Backpack then humanoid:EquipTool(o) end end) end
	end)
	local content = {}
	for _, o in ipairs(model:GetDescendants()) do
		content[#content + 1] = o.ClassName .. ":" .. o.Name
		if o:IsA("ClickDetector") then listen(o.MouseClick, function() note("click " .. o.Parent.Name) end)
		elseif o:IsA("ProximityPrompt") then listen(o.Triggered, function() note("prompt " .. o.Parent.Name) end) end
	end
	print("[Suit] JetPack = " .. table.concat(content, ", "))
	local home, free = root.CFrame, not part.Anchored and controlled(part.AssemblyRootPart or part)
	for _ = 1, 30 do
		if not (worn and part.Parent and root.Parent) or added then break end
		if free then move(part, root.CFrame * CFrame.new(0, 0, 1.2), root.AssemblyLinearVelocity)
		else root.CFrame = part.CFrame + Vector3.new(0, 2, 0) end          -- pas controle : c'est l'avatar qui va au jetpack
		for _, o in ipairs(model:GetDescendants()) do if not added then pcall(trigger, o, character, root) end end
		task.wait(0.1)
	end
	if not free and root.Parent then root.CFrame = home end
	if added then return "JetPack equipped" end
	note("auto-equip failed")
	return "Take the JetPack by hand once, then send the [Suit] lines (F9)"
end

-- ===== posture en vol : l'avatar "tombe" avec le jetpack, donc bras leves ; on garde sa posture de repos =====
-- Les animations jouees par ton client sur ton avatar sont repliquees par Roblox : les autres joueurs voient la meme chose.
local swapped, calmLinks = {}, {}          -- Animation -> identifiant d'origine ; connexions
local function animationsIn(holder, name)
	local folder, list = holder and holder:FindFirstChild(name), {}
	for _, o in ipairs(folder and folder:GetChildren() or {}) do if o:IsA("Animation") then list[#list + 1] = o end end
	return list
end
local function uncalm()
	for _, c in ipairs(calmLinks) do c:Disconnect() end
	table.clear(calmLinks)
	for animation, id in pairs(swapped) do pcall(function() animation.AnimationId = id end) end
	table.clear(swapped)
end
local function calm(character, humanoid)
	uncalm()
	local holder, animator = character:FindFirstChild("Animate"), humanoid:FindFirstChildOfClass("Animator")
	local idle = animationsIn(holder, "idle")[1]
	if not (idle and animator) then return end
	local rest, falling, known = idle.AnimationId, {}, {}
	for _, folder in ipairs(holder:GetChildren()) do for _, o in ipairs(animationsIn(holder, folder.Name)) do known[o.AnimationId] = true end end
	for _, name in ipairs({ "fall", "jump" }) do
		for _, o in ipairs(animationsIn(holder, name)) do
			if o.AnimationId ~= rest then
				falling[o.AnimationId], swapped[o] = true, o.AnimationId
				o.AnimationId = rest          -- le script Animate de Roblox recharge tout seul
			end
		end
	end
	local function check(track)
		local id = track.Animation and track.Animation.AnimationId
		if not id then return end
		if falling[id] then track:Stop(0.2)
		elseif not known[id] then          -- une animation propre au jeu : on la signale sans y toucher
			known[id] = true
			print("[Suit] animation du jeu = " .. id .. " (" .. tostring(track.Name) .. ")")
		end
	end
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do check(track) end
	calmLinks[1] = animator.AnimationPlayed:Connect(check)
end

-- ===== port =====
local function restore() for _, piece in ipairs(pieces) do for part, collide in pairs(piece.collide or {}) do if part.Parent then part.CanCollide = collide end end end end
local function halt()
	if loop then loop:Disconnect() loop = nil end
	if died then died:Disconnect() died = nil end
	restore()
	uncalm()
	dropGear()
	reveal()
	worn, moving = false, false
	refresh()
end
local function animate(character, putOn, finished)
	local start = os.clock()
	for _, piece in ipairs(pieces) do
		piece.from, piece.at = nil, launchTime(putOn and piece.stage or last - piece.stage + 1)
	end
	if loop then loop:Disconnect() end
	moving = true
	refresh()
	loop = RunService.Heartbeat:Connect(function()
		if not character:IsDescendantOf(workspace) then halt() say("Suit stopped") return end
		local now, pending = os.clock() - start, 0
		for _, piece in ipairs(pieces) do
			local limb = piece.limb
			if piece.part.Parent and limb.Parent then          -- un bloc detruit est ignore
				local t = (now - piece.at) / CONFIG.FLIGHT
				if t < 1 then pending += 1 end
				local body, speed = limb.CFrame * piece.cf, limb.AssemblyLinearVelocity
				if t < 0 then
					move(piece.part, putOn and piece.stand or body, putOn and Vector3.zero or speed)
				else
					piece.from = piece.from or piece.part.CFrame
					local target = putOn and body or piece.stand          -- recalcule a chaque image : le joueur peut bouger
					move(piece.part, t >= 1 and target or poseAt(piece.from, target, t), putOn and speed or Vector3.zero)
				end
			end
		end
		if pending == 0 and moving then moving = false finished() refresh() end          -- la boucle continue : elle tient les plaques en place
	end)
end
local function toggle()
	if moving or building then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then error("Your character is not ready", 0) end
	if worn then
		uncalm()
		dropGear()
		reveal()
		say("Removing the suit...")
		animate(character, false, function()
			building = true
			task.spawn(function()          -- les plaques restent tenues a leur place pendant que le jeu les ancre
				local ok, done = pcall(setAnchored, true)
				building = false
				if worn then halt() say(ok and done and "Suit removed" or "Suit removed, some plates are still loose") end
			end)
		end)
		return
	end
	if not items then error("Press Build first", 0) end
	local function prepare()
		local places = fit(character, humanoid.RigType == Enum.HumanoidRigType.R15)
		for _, item in ipairs(items) do
			local part = partOf(item)
			if part and part.Anchored then stands[part] = part.CFrame end
		end
		say("Freeing the plates...")
		local free, problem = setAnchored(false)
		if not free then error(problem, 0) end
		say("Taking control of the plates...")
		local found, lost, owned
		local start = os.clock()
		repeat
			found, lost, owned = collect(places)
			if owned == #found then return found, lost end
			task.wait(0.2)
		until os.clock() - start > CONFIG.CONTROL_WAIT
		error(("You only control %d plates out of %d: stand closer and retry"):format(owned, #found), 0)
	end
	building = true
	local ok, found, lost = pcall(prepare)
	if not ok then pcall(setAnchored, true) end          -- rien ne reste libre apres un echec
	building = false
	if not ok then error(found, 0) end
	pieces = found
	for _, piece in ipairs(pieces) do
		piece.stand, piece.collide = stands[piece.part] or piece.part.CFrame, {}
		for _, part in ipairs(piece.parts) do piece.collide[part] = part.CanCollide part.CanCollide = false end
	end
	died = humanoid.Died:Connect(function() halt() say("Suit stopped") end)
	say("Assembling...")
	animate(character, true, function()
		worn = true
		if CONFIG.HIDE_BODY then conceal(character) end
		pcall(calm, character, humanoid)
		local note = lost > 0 and ("Suit on, %d blocks missing"):format(lost) or "Suit on"
		say(note)
		task.spawn(function()
			local ok, pack = pcall(takeJetpack, character, humanoid)
			if worn then say(note .. ". " .. (ok and pack or "JetPack error: " .. tostring(pack))) end
		end)
	end)
end

-- ===== onglet dans la fenetre du F/A-18 =====
if not (env.PlanePanel and env.PlanePanel.addPage) then
	loadstring(game:HttpGet(CONFIG.PANEL_URL))()
	local start = os.clock()
	while not (env.PlanePanel and env.PlanePanel.addPage) and os.clock() - start < 30 do task.wait(0.2) end
end
local panel = env.PlanePanel
if not (panel and panel.addPage) then error("[Suit] the F/A-18 window did not open, or it is an old version: run again in 5 minutes") end
local page = panel.addPage("Suit", 190)
local function text(class, label, x, y, w, h)
	local o = Instance.new(class)
	o.Position, o.Size, o.Text, o.TextSize, o.Font = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), label, 15, Enum.Font.BuilderSansMedium
	o.TextColor3, o.BackgroundColor3, o.BackgroundTransparency, o.BorderSizePixel, o.TextWrapped = Color3.fromRGB(241, 248, 255), Color3.fromRGB(6, 15, 25), 0.2, 0, true
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, 11), o
	o.Parent = page
	return o
end
local status = text("TextLabel", ("%d plates, %d blocks.\nBuild lays them on your plot."):format(#DATA, total), 14, 4, 360, 84)
say = function(message) status.Text = message end
local function button(label, x, work)
	local o = text("TextButton", label, x, 100, 174, 44)
	o.BackgroundColor3, o.TextColor3 = Color3.fromRGB(95, 232, 224), Color3.fromRGB(6, 15, 25)
	o.Activated:Connect(function()
		if building then return end
		local ok, problem = pcall(work)
		if not ok then say(tostring(problem)) end
	end)
	return o
end
button("Build", 14, function()
	if moving or worn then error("Unequip the suit first", 0) end
	building = true
	local ok, problem = pcall(construct)
	building = false
	if not ok then error(problem, 0) end
end)
local equip = button("Equip", 200, toggle)
refresh = function() equip.Text = worn and "Unequip" or "Equip" end
env.ArmureStop = function()
	env.ArmureStop = nil
	halt()
	refresh = function() end
	pcall(function() page:ClearAllChildren() end)
end
page.Destroying:Connect(function() if env.ArmureStop then env.ArmureStop() end end)          -- Stop all ferme tout
