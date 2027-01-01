-- Depuis la racine du dépôt : lune run work/export_jetpack.luau
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local source = fs.readFile("outputs/Mark85_V3_SansNeon_Assemblee.build")
local _, last = assert(string.find(source, "LP_BUILD", 1, true))
local blocks = serde.decode("json", source:sub(last + 1)).MetalBlock
assert(#blocks == 1077, "La géométrie source a changé")
table.sort(blocks, function(a, b) return a.ID < b.ID end)
for id, block in ipairs(blocks) do
    assert(block.ID == id and block.Anchored and not block.CanCollide, "Bloc inattendu " .. id)
end

-- Liaison géométrique entre nuque et casque, sans attache à l'avatar.
local neck = table.clone(blocks[1])
neck.ID = #blocks + 1
neck.Position = {0, 5.1, -0.565}
neck.Size = {0.24, 0.42, 0.1}
neck.Rotation = {0, 0, 0}
neck.Color = {0.16, 0.18, 0.23}
neck.Transparency = 1
neck.ShowShadow = false
table.insert(blocks, neck)

local data = {
    MetalBlock = blocks,
    JetPack = {{
        ID = #blocks + 1,
        Position = {4, 2.1, 0},
        Rotation = {0, 0, 0},
        Anchored = true,
        CanCollide = true,
        ShowShadow = true,
    }},
}
local counts, total = {}, 0
for kind, rows in pairs(data) do
    local need = 0
    for _, row in ipairs(rows) do
        local s = row.Size
        need += if s then math.max(1, math.ceil(s[1] * s[2] * s[3] / 8 - 1e-9)) else 1
    end
    counts[kind] = {Count = #rows, Need = need}
    total += need
end

local header = {Total = #blocks + 1, Need = total, Blocks = counts}
local plan = source:match("^(.-)LP_LIST") .. "LP_LIST\n" .. serde.encode("json", header)
    .. "\n\nLP_BUILD\n" .. serde.encode("json", data)
if not fs.isDir("plans") then fs.writeDir("plans") end
fs.writeFile("plans/Mark85_Rouge.Build", plan)
print("Mark85_Rouge.Build", #blocks, "MetalBlock + 1 JetPack")
