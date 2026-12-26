-- Shared Noctalia desktop-widget grid dimensions.
-- Native Settings owns each instance's output, position and box dimensions.
return {
  column = 304,
  gap = 16,
  sizes = {
    ["1x1"] = { 304, 112 },
    ["1x2"] = { 304, 240 },
    ["2x1"] = { 624, 112 },
    ["2x2"] = { 624, 240 },
  },
}
