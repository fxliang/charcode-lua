local unpack = table.unpack
-- add package path: prefer source tree, fall back to built dist (flat layout)
package.path = package.path ..
  ';./lua/?.lua;./overrides/?.lua;./lua/convert-charsets/convert-charsets/?.lua' ..
  ';./dist/charcode-lua/?.lua;./charcode-lua/?.lua'

local charcode = require('charcode')
local FilterText = charcode.FilterText
local conv_to_utf = charcode.conv_to_utf
local conv_from_utf = charcode.conv_from_utf

local passed, failed = 0, 0

local function record(ok, label)
  if ok then
    passed = passed + 1
  else
    failed = failed + 1
    print("NG: " .. label)
  end
end

local function test_filtertext(str, cs, ee, esp)
  local info = string.format("text = %s, charsets = %s, is_emoji_enabled = %s", str, cs, tostring(ee))
  local res = FilterText(str, cs, ee)
  record(res == esp, string.format("%s, result = %s, expected = %s", info, tostring(res), tostring(esp)))
end

local function test_conv(str, charset)
  local ns = conv_from_utf(str, charset)
  local ostr = conv_to_utf(ns, charset)
  record(str == ostr, string.format("convert '%s' with %s, result is '%s'", str, charset, ostr))
end

-- test FilterText
test_filtertext("🐮逼", 'gbk', true, true)
test_filtertext("荣罒", 'gb2312', true, false)
test_filtertext("荣耀", 'gb2312', false, true)
test_filtertext("荣耀", 'gbk+mac_japanese', false, true)
test_filtertext("荣罒😀😁", 'gb2312+gbk', true, true)
test_filtertext("荣罒😀😁", 'gb2312+gbk', false, false)
test_filtertext("荣罒𤘺😀😁", 'gb2312+gbk', true, false)
test_filtertext("荣罒𤘺😀😁", 'cjk', true, true)
test_filtertext("荣罒𤘺😀😁", 'cjk', false, true)
test_filtertext("中州韻輸入法引擎😀😁", 'cp950+gbk', false, false)
test_filtertext("中州韻輸入法引擎😀😁", 'utf8', true, true)
test_filtertext("中州韻輸入法引擎😀😁", 'bigd5', true, false)
test_filtertext("こんにちは、世界！", 'cp932', false, true)
test_filtertext("こんにちは、世界！😀😁😂", 'cp932', false, false)
test_filtertext("こんにちは、世界！😀😁😂", 'mac_japanese', false, false)
test_filtertext("こんにちは、世界！😀😁😂", 'cp932', true, true)

-- regression: emoji must not short-circuit the remaining characters
test_filtertext("😀𤘺", 'gbk', true, false)
-- regression: '+' must be a per-character union of charsets
test_filtertext("éЖ", 'cp1252+cp1251', false, true)
-- regression: the full GB2312 symbol block is present
test_filtertext("中。", 'gb2312', false, true)

-- regression: single-byte charsets must not be split as two bytes
record(conv_to_utf(string.char(0xE9), 'cp1252') == 'é', "single byte cp1252 decode")
record(conv_from_utf('é', 'cp1252') == string.char(0xE9), "single byte cp1252 encode")
-- regression: empty and NUL inputs must not crash or be dropped
record(conv_to_utf("", 'cp936') == "", "empty native input")
record(conv_to_utf(string.char(0) .. "A", 'cp936') == string.char(0) .. "A", "NUL byte is preserved")
-- regression: root-level overrides fix the packaged Apple mapping tables
record(conv_to_utf(string.char(0xB0), 'mac_arabic') == utf8.char(0x0660), "MAC_ARABIC direction-mark entry")
record(conv_to_utf(string.char(0xB0), 'mac_farsi') == utf8.char(0x06F0), "MAC_FARSI direction-mark entry")
record(conv_to_utf(string.char(0xA1, 0xE9), 'mac_devanaga') == utf8.char(0x0950), "MAC_DEVANAGA multi-byte key")
record(conv_to_utf(string.char(0xE8, 0xE8), 'mac_gurmukhi') == utf8.char(0x0A4D, 0x200C), "MAC_GURMUKHI sequence value")

-- regression: unknown charset names are rejected (fail-closed)
record(charcode.is_supported_charset('gbk') == true, "is_supported_charset gbk")
record(charcode.is_supported_charset('cjk') == true, "is_supported_charset cjk")
record(charcode.is_supported_charset('utf8') == true, "is_supported_charset utf8")
record(charcode.is_supported_charset('bigd5') == false, "is_supported_charset unknown")

-- regression: lossy conversions are reported instead of silently dropped
local lossy, lossy_ok = conv_from_utf("A" .. utf8.char(0x1F600) .. "B", 'cp936')
record(lossy == "A?B" and lossy_ok == false, "unmappable char is replaced and reported")
local dropped = conv_from_utf("A" .. utf8.char(0x1F600) .. "B", 'cp936', {on_unmappable = 'drop'})
record(dropped == "AB", "unmappable char can be dropped")
record(not pcall(conv_from_utf, utf8.char(0x1F600), 'cp936', {on_unmappable = 'error'}),
  "unmappable char can raise")
local invalid, invalid_ok = conv_to_utf(string.char(0xA1), 'cp936')
record(invalid == utf8.char(0xFFFD) and invalid_ok == false, "invalid byte is replaced and reported")
local passthrough = conv_to_utf(string.char(0xA1), 'cp936', {on_invalid = 'passthrough'})
record(passthrough == utf8.char(0xA1), "invalid byte can pass through")
record(not pcall(conv_to_utf, string.char(0xA1), 'cp936', {on_invalid = 'error'}),
  "invalid byte can raise")
-- regression: reverse-map collisions pick the deterministic byte sequence
record(conv_from_utf(utf8.char(0x222A), 'cp932') == string.char(0x81, 0xBE),
  "cp932 reverse collision is deterministic")

-- regression: cached charset parsing keeps the original precedence rules
test_filtertext("😀", 'bigd5', true, true)
test_filtertext("", 'bigd5', true, false)
test_filtertext("😀A", 'bigd5', true, false)
test_filtertext("中", 'utf8+bigd5', false, true)
test_filtertext("中", 'bigd5+utf8', false, false)
test_filtertext(string.char(0xFF), 'utf8', false, false)
test_filtertext(string.char(0xFF), 'cjk', false, true)
test_filtertext("中国人abc", 'gb2312+gbk', false, true)
test_filtertext("中国人abc", 'gb2312+gbk', false, true)
-- regression: emoji component table and range boundaries are exact
test_filtertext("1", 'bigd5', true, true)
test_filtertext("A", 'bigd5', true, false)
test_filtertext(utf8.char(0x1F321), 'bigd5', true, true)
test_filtertext(utf8.char(0x1F322), 'bigd5', true, false)

-- gbk codes for 中国人abc
local gbk = {0xd6, 0xd0, 0xb9, 0xfa, 0xc8, 0xcb, 0x61, 0x62, 0x63}
local gbkBytes = string.char(unpack(gbk))
record(conv_to_utf(gbk, 'cp936') == '中国人abc', "convert by array")
record(conv_to_utf(gbkBytes, 'cp936') == '中国人abc', "convert by string")

-- test conversions
test_conv("中国人abc", 'cp936')
test_conv("中國人abc", 'big5')
test_conv("こんにちは、世界！", 'cp932')
test_conv("こんにちは、世界！", 'mac_japanese')
test_conv("즐거운 시간 되세요", 'cp949')
test_conv("즐거운 시간 되세요", 'mac_korean')

local memoryUsage = collectgarbage("count")
print(string.format("\nTotal memory usage: %.2f KB", memoryUsage))
print(string.format("Passed: %d, Failed: %d", passed, failed))
if failed > 0 then os.exit(1) end
