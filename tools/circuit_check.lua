-- Report the circuit built by circuit_exercise.lua.
local W = CurWorld
return string.format(
    "lamp=%d wire1=%d wire2=%d lampPowered=%s piston=%d front=%d lever=%d pistonPowered=%s",
    W:getBlockID(CX + 3, CY, CZ), W:getBlockData(CX + 1, CY, CZ), W:getBlockData(CX + 2, CY, CZ),
    tostring(W:getBlockPowerStatus({ x = CX + 3, y = CY, z = CZ })),
    W:getBlockData(CX, CY, CZ + 2), W:getBlockID(CX + 1, CY, CZ + 2),
    W:getBlockData(CX, CY, CZ + 3), tostring(W:getBlockPowerStatus({ x = CX, y = CY, z = CZ + 2 })))
