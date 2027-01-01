-- Report the circuit built by circuit_exercise.lua (run with --lua-after).
local W = CurWorld
local function bit3(x, y, z)
    return W:getBlockData(x, y, z) % 16 >= 8
end
return string.format(
    "lamp=%d wire1=%d wire2=%d | resistor=%d wire=%d lamp=%d | comparatorOn=%s wire=%d lamp=%d | lightOn=%s wire=%d lamp=%d | distanceOn=%s | piston=%d front=%d",
    W:getBlockID(CX + 3, CY, CZ + 1), W:getBlockData(CX + 1, CY, CZ + 1), W:getBlockData(CX + 2, CY, CZ + 1),
    W:getBlockData(CX + 1, CY, CZ + 5), W:getBlockData(CX + 2, CY, CZ + 5), W:getBlockID(CX + 3, CY, CZ + 5),
    tostring(bit3(CX + 1, CY, CZ + 7)), W:getBlockData(CX + 2, CY, CZ + 7), W:getBlockID(CX + 3, CY, CZ + 7),
    tostring(bit3(CX - 3, CY, CZ + 5)), W:getBlockData(CX - 4, CY, CZ + 5), W:getBlockID(CX - 5, CY, CZ + 5),
    tostring(bit3(CX - 3, CY - 1, CZ + 4)),
    W:getBlockData(CX + 2, CY, CZ - 2), W:getBlockID(CX + 2, CY, CZ - 1))
