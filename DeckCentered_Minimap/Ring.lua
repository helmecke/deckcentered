-- Draws the ring around the minimap. tools/ring-art.lua reads the measures.
local ADDON_NAME, ns = ...

-- In the minimap's units while it is 198 wide: the band lies just outside the
-- 215 wide frame art, with a dark edge on both sides.
local MAP_WIDTH = 198
local INNER, EDGE, BAND = 108, 1, 3
-- The widths of the pictures, in units and in pixels.
local SPAN, ART_SIZE = 230, 512
local GLOW_SIZE, GLOW_ART = 14, 64
