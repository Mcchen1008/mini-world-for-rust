-- Build a circuit playground next to the player (run with `--lua-at` after
-- the world was entered; the positions are kept in CX / CY / CZ for
-- circuit_check.lua and circuit_toggle.lua). Rows run along x:
--   z+1:  power block | wire | wire | lamp
--   z+5:  power block | wire | resistor | wire | lamp
--   z+7:  emitter | comparator (input west) | wire | lamp
--   z+5:  ... and west of the player: light sensor (facing east) | wire | lamp
--   x-3:  a distance sensor at the player's height facing north: its beam
--         runs through the player's cell, so it switches on
--   z-2:  a sticky piston facing south with a stone in front and a lever
--         beside it (seen from the side by the default camera)
local px, py, pz = CurMainPlayer:getPosition()
CX = math.floor(px / 100) + 3
CY = math.floor(py / 100) + 1
CZ = math.floor(pz / 100)
local W = CurWorld
-- the automated click that enters the world also lands on the game canvas and
-- places the held wire two blocks ahead: remove it, it would make a T with
-- the lamp row (and a T-junctioned wire conducts nothing, as in the original)
W:setBlockAll(CX + 2, CY, CZ + 1, 0, 0)
W:setBlockAll(CX, CY, CZ + 1, 415, 0)
W:setBlockAll(CX + 1, CY, CZ + 1, 706, 0)
W:setBlockAll(CX + 2, CY, CZ + 1, 706, 0)
W:setBlockAll(CX + 3, CY, CZ + 1, 707, 0)
W:setBlockAll(CX - 1, CY, CZ + 5, 415, 0)
W:setBlockAll(CX, CY, CZ + 5, 706, 0)
W:setBlockAll(CX + 1, CY, CZ + 5, 1034, 0)
W:setBlockAll(CX + 2, CY, CZ + 5, 706, 0)
W:setBlockAll(CX + 3, CY, CZ + 5, 707, 0)
W:setBlockAll(CX, CY, CZ + 7, 717, 1)
W:setBlockAll(CX + 1, CY, CZ + 7, 704, 0)
W:setBlockAll(CX + 2, CY, CZ + 7, 706, 0)
W:setBlockAll(CX + 3, CY, CZ + 7, 707, 0)
W:setBlockAll(CX - 3, CY, CZ + 5, 1169, 1)
W:setBlockAll(CX - 4, CY, CZ + 5, 706, 0)
W:setBlockAll(CX - 5, CY, CZ + 5, 707, 0)
for dz = 1, 3 do
    W:setBlockAll(CX - 3, CY - 1, CZ + dz, 0, 0)
end
W:setBlockAll(CX - 3, CY - 1, CZ + 4, 1168, 2)
W:setBlockAll(CX + 2, CY, CZ - 1, 104, 0)
W:setBlockAll(CX + 2, CY, CZ - 2, 718, 3)
W:setBlockAll(CX + 1, CY - 1, CZ - 2, 104, 0)
W:setBlockAll(CX + 1, CY, CZ - 2, 724, 4)
return string.format("circuit built at (%d, %d, %d)", CX, CY, CZ)
