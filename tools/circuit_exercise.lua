-- Build a small circuit next to the player (run with `--lua-at` after the
-- world was entered; the positions are kept in CX / CY / CZ for the other
-- circuit_* scripts):
--   row z:    power block → wire → wire → lamp
--   row z+2:  sticky piston (facing east) with a stone in front of it
--   row z+3:  a lever on a stone block, next to the piston
local px, py, pz = CurMainPlayer:getPosition()
CX = math.floor(px / 100) + 3
CY = math.floor(py / 100) + 1
CZ = math.floor(pz / 100)
local W = CurWorld
W:setBlockAll(CX, CY, CZ, 415, 0)
W:setBlockAll(CX + 1, CY, CZ, 706, 0)
W:setBlockAll(CX + 2, CY, CZ, 706, 0)
W:setBlockAll(CX + 3, CY, CZ, 707, 0)
W:setBlockAll(CX, CY, CZ + 2, 718, 1)
W:setBlockAll(CX + 1, CY, CZ + 2, 104, 0)
W:setBlockAll(CX, CY - 1, CZ + 3, 104, 0)
W:setBlockAll(CX, CY, CZ + 3, 724, 4)
-- a bangalore touching the power block lights its fuse at once
W:setBlockAll(CX - 1, CY, CZ, 834, 0)
return string.format("circuit built at (%d, %d, %d)", CX, CY, CZ)
