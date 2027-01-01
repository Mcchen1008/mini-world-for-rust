-- Flip the lever built by circuit_exercise.lua (bit 3 of its data), as a
-- click on it would.
local W = CurWorld
local d = W:getBlockData(CX, CY, CZ + 3)
W:setBlockData(CX, CY, CZ + 3, d % 16 >= 8 and d - 8 or d + 8)
return "lever flipped"
