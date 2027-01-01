-- Flip the lever beside the south-facing piston built by circuit_exercise.lua
-- (bit 3 of its data), as a click on it would.
local W = CurWorld
local d = W:getBlockData(CX + 1, CY, CZ - 2)
W:setBlockData(CX + 1, CY, CZ - 2, d % 16 >= 8 and d - 8 or d + 8)
return "lever flipped"
