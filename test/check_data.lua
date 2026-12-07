-- offline checks for the mapping tables that are packaged into dist
package.path = package.path ..
  ';./lua/?.lua;./overrides/?.lua;./lua/convert-charsets/convert-charsets/?.lua' ..
  ';./dist/charcode-lua/?.lua;./charcode-lua/?.lua'

local function count(t)
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  return n
end

local failures = 0
local function check(ok, message)
  if not ok then
    failures = failures + 1
    print("NG: " .. message)
  end
end

local override_entries = {
  MAC_DEVANAGA = 202,
  MAC_GUJARATI = 188,
  MAC_GURMUKHI = 179,
  MAC_ARABIC = 223,
  MAC_FARSI = 223,
  MAC_HEBREW = 223,
}
for name, expected in pairs(override_entries) do
  local map = require(name .. "_to_UNICODE")
  local actual = count(map)
  check(actual == expected, string.format("%s entries=%d expected=%d", name, actual, expected))
end

local function expect(name, key, value)
  local map = require(name .. "_to_UNICODE")
  local got = map[key]
  local ok
  if type(value) == "table" then
    ok = type(got) == "table" and #got == #value
    if ok then
      for i = 1, #value do
        if got[i] ~= value[i] then ok = false end
      end
    end
  else
    ok = got == value
  end
  check(ok, string.format("%s[0x%X] = %s", name, key, tostring(got)))
end

expect("MAC_ARABIC", 0xB0, 0x0660)
expect("MAC_FARSI", 0xB0, 0x06F0)
expect("MAC_HEBREW", 0xB0, 0x0030)
expect("MAC_DEVANAGA", 0xA1E9, 0x0950)
expect("MAC_GUJARATI", 0xA1E9, 0x0AD0)
expect("MAC_GURMUKHI", 0xE8E8, { 0x0A4D, 0x200C })

local gb2312 = require("GB2312_to_UNICODE")
check(count(gb2312) == 7573, "GB2312 entries=" .. count(gb2312))
check(gb2312[0xA1A3] == 0x3002, "GB2312 A1A3")
check(gb2312[0xA1A4] == 0x30FB, "GB2312 A1A4")
check(gb2312[0xA1AA] == 0x2015, "GB2312 A1AA")
check(gb2312[0x80] == nil, "GB2312 has no 0x80 extension")
check(gb2312[0xD7FA] == nil, "GB2312 has no D7FA extension")

if failures > 0 then
  print(string.format("Data check failed: %d", failures))
  os.exit(1)
end
print("Data check passed")
