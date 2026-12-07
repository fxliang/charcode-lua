local char, byte, gmatch, sub, upper = string.char, string.byte, string.gmatch, string.sub, string.upper
local next, pairs, ipairs, type, assert = next, pairs, ipairs, type, assert
local floor = math.floor
local stdin, stdout, stderr, open, close, read, write = io.stdin, io.stdout, io.stderr, io.open, io.close, io.read,
io.write
local table_insert, table_concat = table.insert, table.concat
local unpack = table.unpack or unpack
local setmetatable = setmetatable
local utf8 = require('utf8')

local REPLACEMENT_CHAR = utf8.char(0xFFFD)

local reverse_map_cache = setmetatable({}, { __mode = 'k' })
local value_set_cache = setmetatable({}, { __mode = 'k' })

-- collect utf-8 code points into arr; raises on invalid input (for pcall)
local function collect_unicode_codepoints(ustring, arr)
  local count = 0
  for _, cp in utf8.codes(ustring) do
    count = count + 1
    arr[count] = cp
  end
end

-- convert utf-8 string to unicode array
local function utf8_string_to_unicode_array(ustring)
  local arr = {}
  if type(ustring) ~= 'string' then return arr end
  if not pcall(collect_unicode_codepoints, ustring, arr) then return nil end
  return arr
end

-- check if a char is cjk character
local function is_extended_cjk(ch)
  if not ch then return false end
  return ((ch >= 0x3400 and ch <= 0x4DBF) or  -- CJK Unified Ideographs Extension A
  (ch >= 0x20000 and ch <= 0x2A6DF) or    -- CJK Unified Ideographs Extension B
  (ch >= 0x2A700 and ch <= 0x2B73F) or    -- CJK Unified Ideographs Extension C
  (ch >= 0x2B740 and ch <= 0x2B81F) or    -- CJK Unified Ideographs Extension D
  (ch >= 0x2B820 and ch <= 0x2CEAF) or    -- CJK Unified Ideographs Extension E
  (ch >= 0x2CEB0 and ch <= 0x2EBEF) or    -- CJK Unified Ideographs Extension F
  (ch >= 0x30000 and ch <= 0x3134F) or    -- CJK Unified Ideographs Extension G
  (ch >= 0x31350 and ch <= 0x323AF) or    -- CJK Unified Ideographs Extension H
  (ch >= 0x2EBF0 and ch <= 0x2EE5D) or    -- CJK Unified Ideographs Extension I
  (ch >= 0x3300 and ch <= 0x33FF) or      -- CJK Compatibility
  (ch >= 0xFE30 and ch <= 0xFE4F) or      -- CJK Compatibility Forms
  (ch >= 0xF900 and ch <= 0xFAFF) or      -- CJK Compatibility Ideographs
  (ch >= 0x2F800 and ch <= 0x2FA1F))      -- CJK Compatibility Ideographs Supplement
end

-- scan for an extended cjk code point; raises on invalid utf-8 (for pcall)
local function scan_extended_cjk(ustring)
  for _, cp in utf8.codes(ustring) do
    if is_extended_cjk(cp) then return true end
  end
  return false
end

-- if str contains extended cjk
local function contains_extended_cjk(str)
  if type(str) ~= 'string' then return false end
  local ok, found = pcall(scan_extended_cjk, str)
  return ok and found
end

-- logic in librime/src/rime/gear/charset_filter.cc, CharsetFilter::FilterText
local function CharsetFilterFilter_FilterText(text)
  return not contains_extended_cjk(text)
end

-- normalize charset names
local charset_names = {
  ["GSM"] = "GSM0338",
  -- cstools:cstocs
  ["UTF8"] = "UTF_8",
  ["GBK"] = "CP936",
  ["GB2312"] = "GB2312",
  ["BIG5"] = "CP950",
  ["IL1"] = "8859_1",
  ["IL2"] = "8859_2",
  ["PC1"] = "CP850",
  ["PC2"] = "CP852",
  ["1250"] = "CP1250",
  ["1252"] = "CP1252",
  ["MACCE"] = "MAC_CENTEURO",
  -- konwert
  ["ISO1"] = "8859_1",
  ["ISO2"] = "8859_2",
  ["ISO3"] = "8859_3",
  ["ISO4"] = "8859_4",
  ["ISO5"] = "8859_5",
  ["ISO6"] = "8859_6",
  ["ISO7"] = "8859_7",
  ["ISO8"] = "8859_8",
  ["ISO9"] = "8859_9",
  ["ISO10"] = "8859_10",
  ["ISO11"] = "8859_11",
  ["ISO12"] = "8859_12",
  ["ISO13"] = "8859_13",
  ["ISO14"] = "8859_14",
  ["ISO15"] = "8859_15",
  ["ISO16"] = "8859_16",
  ["ISOLATIN1"] = "8859_1",
  ["ISOLATIN2"] = "8859_2",
  ["ISOLATIN3"] = "8859_3",
  ["ISOLATIN4"] = "8859_4",
  ["ISOLATIN5"] = "8859_5",
  ["ISOLATIN6"] = "8859_6",
  ["ISOLATIN7"] = "8859_7",
  ["ISOLATIN8"] = "8859_8",
  ["ISOLATIN9"] = "8859_9",
  ["DOSGREEK"] = "CP737",
  ["DOSBALTIC"] = "CP775",
  ["DOSLATIN1"] = "CP850",
  ["DOSLATIN2"] = "CP852",
  ["DOSCYR"] = "CP855",
  ["DOSTUR"] = "CP857",
  ["DOSICELAND"] = "CP861",
  ["DOSHEBREW"] = "CP862",
  ["DOSCANADAFR"] = "CP863",
  ["DOSARABIC"] = "CP864",
  ["DOSNORDIC"] = "CP865",
  ["DOSRUSSIAN"] = "CP866",
  ["DOSGREEK2"] = "CP869",
  ["DOSTHAI"] = "CP874",
  ["WINLATIN2"] = "CP1250",
  ["WINLATIN1"] = "CP1252",
  ["WINCYR"] = "CP1251",
  ["WINGREEK"] = "CP1253",
  ["WINTUR"] = "CP1254",
  ["WINHEBREW"] = "CP1255",
  ["WINARABIC"] = "CP1256",
  ["WINBALTIC"] = "CP1257",
  ["WINVIET"] = "CP1258",
  ["KOI8R"] = "KOI8_R",
  ["KOI8U"] = "KOI8_U",
  ["HTMLENT"] = "SGML",
  -- iconv
  ["437"] = "CP437",
  ["850"] = "CP850",
  ["852"] = "CP852",
  ["855"] = "CP855",
  ["857"] = "CP857",
  ["860"] = "CP860",
  ["861"] = "CP861",
  ["862"] = "CP862",
  ["863"] = "CP863",
  ["864"] = "CP864",
  ["865"] = "CP865",
  ["866"] = "CP866",
  ["869"] = "CP869",
  ["874"] = "CP874",
  ["ISO8859_1"] = "8859_1",
  ["ISO8859_2"] = "8859_2",
  ["ISO8859_3"] = "8859_3",
  ["ISO8859_4"] = "8859_4",
  ["ISO8859_5"] = "8859_5",
  ["ISO8859_6"] = "8859_6",
  ["ISO8859_7"] = "8859_7",
  ["ISO8859_8"] = "8859_8",
  ["ISO8859_9"] = "8859_9",
  ["ISO8859_10"] = "8859_10",
  ["ISO8859_11"] = "8859_11",
  ["ISO8859_12"] = "8859_12",
  ["ISO8859_13"] = "8859_13",
  ["ISO8859_14"] = "8859_14",
  ["ISO8859_15"] = "8859_15",
  ["ISO8859_16"] = "8859_16",
  ["ISO_8859_1"] = "8859_1",
  ["ISO_8859_2"] = "8859_2",
  ["ISO_8859_3"] = "8859_3",
  ["ISO_8859_4"] = "8859_4",
  ["ISO_8859_5"] = "8859_5",
  ["ISO_8859_6"] = "8859_6",
  ["ISO_8859_7"] = "8859_7",
  ["ISO_8859_8"] = "8859_8",
  ["ISO_8859_9"] = "8859_9",
  ["ISO_8859_10"] = "8859_10",
  ["ISO_8859_11"] = "8859_11",
  ["ISO_8859_12"] = "8859_12",
  ["ISO_8859_13"] = "8859_13",
  ["ISO_8859_14"] = "8859_14",
  ["ISO_8859_15"] = "8859_15",
  ["ISO_8859_16"] = "8859_16",
  ["LATIN1"] = "8859_1",
  ["LATIN2"] = "8859_2",
  ["LATIN3"] = "8859_3",
  ["LATIN4"] = "8859_4",
  ["LATIN5"] = "8859_5",
  ["LATIN6"] = "8859_6",
  ["LATIN7"] = "8859_7",
  ["LATIN8"] = "8859_8",
  ["LATIN9"] = "8859_9",
  ["LATIN10"] = "8859_10",
  ["L1"] = "8859_1",
  ["L2"] = "8859_2",
  ["L3"] = "8859_3",
  ["L4"] = "8859_4",
  ["L5"] = "8859_5",
  ["L6"] = "8859_6",
  ["L7"] = "8859_7",
  ["L8"] = "8859_8",
  ["L9"] = "8859_9",
  ["L10"] = "8859_10",
  ["WINDOWS_874"] = "CP874",
  ["WINDOWS_1250"] = "CP1250",
  ["WINDOWS_1251"] = "CP1251",
  ["WINDOWS_1252"] = "CP1252",
  ["WINDOWS_1253"] = "CP1253",
  ["WINDOWS_1254"] = "CP1254",
  ["WINDOWS_1255"] = "CP1255",
  ["WINDOWS_1256"] = "CP1256",
  ["WINDOWS_1257"] = "CP1257",
  ["WINDOWS_1258"] = "CP1258",
  -- mime
  ["US_ASCII"] = "ASCII",
}

local function normalize_charset_name(charset)
  local correct_charset = (type(charset) == 'string') and charset:gsub("-", "_"):upper() or charset
  return charset_names[correct_charset] or correct_charset
end

-- emoji code point ranges: Emoji=Yes plus Emoji_Component=Yes
-- source: https://www.unicode.org/Public/17.0.0/ucd/emoji/emoji-data.txt
local emoji_ranges = {
  {0x23,0x23}, {0x2A,0x2A}, {0x30,0x39}, {0xA9,0xA9},
  {0xAE,0xAE}, {0x200D,0x200D}, {0x203C,0x203C}, {0x2049,0x2049},
  {0x20E3,0x20E3}, {0x2122,0x2122}, {0x2139,0x2139}, {0x2194,0x2199},
  {0x21A9,0x21AA}, {0x231A,0x231B}, {0x2328,0x2328}, {0x23CF,0x23CF},
  {0x23E9,0x23F3}, {0x23F8,0x23FA}, {0x24C2,0x24C2}, {0x25AA,0x25AB},
  {0x25B6,0x25B6}, {0x25C0,0x25C0}, {0x25FB,0x25FE}, {0x2600,0x2604},
  {0x260E,0x260E}, {0x2611,0x2611}, {0x2614,0x2615}, {0x2618,0x2618},
  {0x261D,0x261D}, {0x2620,0x2620}, {0x2622,0x2623}, {0x2626,0x2626},
  {0x262A,0x262A}, {0x262E,0x262F}, {0x2638,0x263A}, {0x2640,0x2640},
  {0x2642,0x2642}, {0x2648,0x2653}, {0x265F,0x2660}, {0x2663,0x2663},
  {0x2665,0x2666}, {0x2668,0x2668}, {0x267B,0x267B}, {0x267E,0x267F},
  {0x2692,0x2697}, {0x2699,0x2699}, {0x269B,0x269C}, {0x26A0,0x26A1},
  {0x26A7,0x26A7}, {0x26AA,0x26AB}, {0x26B0,0x26B1}, {0x26BD,0x26BE},
  {0x26C4,0x26C5}, {0x26C8,0x26C8}, {0x26CE,0x26CF}, {0x26D1,0x26D1},
  {0x26D3,0x26D4}, {0x26E9,0x26EA}, {0x26F0,0x26F5}, {0x26F7,0x26FA},
  {0x26FD,0x26FD}, {0x2702,0x2702}, {0x2705,0x2705}, {0x2708,0x270D},
  {0x270F,0x270F}, {0x2712,0x2712}, {0x2714,0x2714}, {0x2716,0x2716},
  {0x271D,0x271D}, {0x2721,0x2721}, {0x2728,0x2728}, {0x2733,0x2734},
  {0x2744,0x2744}, {0x2747,0x2747}, {0x274C,0x274C}, {0x274E,0x274E},
  {0x2753,0x2755}, {0x2757,0x2757}, {0x2763,0x2764}, {0x2795,0x2797},
  {0x27A1,0x27A1}, {0x27B0,0x27B0}, {0x27BF,0x27BF}, {0x2934,0x2935},
  {0x2B05,0x2B07}, {0x2B1B,0x2B1C}, {0x2B50,0x2B50}, {0x2B55,0x2B55},
  {0x3030,0x3030}, {0x303D,0x303D}, {0x3297,0x3297}, {0x3299,0x3299},
  {0xFE0F,0xFE0F}, {0x1F004,0x1F004}, {0x1F0CF,0x1F0CF}, {0x1F170,0x1F171},
  {0x1F17E,0x1F17F}, {0x1F18E,0x1F18E}, {0x1F191,0x1F19A}, {0x1F1E6,0x1F1FF},
  {0x1F201,0x1F202}, {0x1F21A,0x1F21A}, {0x1F22F,0x1F22F}, {0x1F232,0x1F23A},
  {0x1F250,0x1F251}, {0x1F300,0x1F321}, {0x1F324,0x1F393}, {0x1F396,0x1F397},
  {0x1F399,0x1F39B}, {0x1F39E,0x1F3F0}, {0x1F3F3,0x1F3F5}, {0x1F3F7,0x1F4FD},
  {0x1F4FF,0x1F53D}, {0x1F549,0x1F54E}, {0x1F550,0x1F567}, {0x1F56F,0x1F570},
  {0x1F573,0x1F57A}, {0x1F587,0x1F587}, {0x1F58A,0x1F58D}, {0x1F590,0x1F590},
  {0x1F595,0x1F596}, {0x1F5A4,0x1F5A5}, {0x1F5A8,0x1F5A8}, {0x1F5B1,0x1F5B2},
  {0x1F5BC,0x1F5BC}, {0x1F5C2,0x1F5C4}, {0x1F5D1,0x1F5D3}, {0x1F5DC,0x1F5DE},
  {0x1F5E1,0x1F5E1}, {0x1F5E3,0x1F5E3}, {0x1F5E8,0x1F5E8}, {0x1F5EF,0x1F5EF},
  {0x1F5F3,0x1F5F3}, {0x1F5FA,0x1F64F}, {0x1F680,0x1F6C5}, {0x1F6CB,0x1F6D2},
  {0x1F6D5,0x1F6D8}, {0x1F6DC,0x1F6E5}, {0x1F6E9,0x1F6E9}, {0x1F6EB,0x1F6EC},
  {0x1F6F0,0x1F6F0}, {0x1F6F3,0x1F6FC}, {0x1F7E0,0x1F7EB}, {0x1F7F0,0x1F7F0},
  {0x1F90C,0x1F93A}, {0x1F93C,0x1F945}, {0x1F947,0x1F9FF}, {0x1FA70,0x1FA7C},
  {0x1FA80,0x1FA8A}, {0x1FA8E,0x1FAC6}, {0x1FAC8,0x1FAC8}, {0x1FACD,0x1FADC},
  {0x1FADF,0x1FAEA}, {0x1FAEF,0x1FAF8}, {0xE0020,0xE007F},
}

-- lazily built set of emoji code points, for O(1) lookups
local emoji_set = nil

-- check if unicode char ch is emoji
local function is_emoji(ch)
  if type(ch) ~= 'number' then return false end
  local set = emoji_set
  if set == nil then
    set = {}
    for i = 1, #emoji_ranges do
      local range = emoji_ranges[i]
      for codepoint = range[1], range[2] do
        set[codepoint] = true
      end
    end
    emoji_set = set
  end
  return set[ch] == true
end

-- number of bytes used by a native code
local function native_code_length(code)
  local length = 1
  code = floor(code / 256)
  while code > 0 do
    length = length + 1
    code = floor(code / 256)
  end
  return length
end

-- reverse look up key by value from map
-- cached and deterministic on collisions: fewest bytes, then smallest code
local function get_reverse_map(map)
  local reverse = reverse_map_cache[map]
  if reverse then return reverse end
  reverse = {}
  for key, value in pairs(map) do
    if type(value) == 'number' then
      local current = reverse[value]
      if current == nil then
        reverse[value] = key
      else
        local key_length = native_code_length(key)
        local current_length = native_code_length(current)
        if key_length < current_length
          or (key_length == current_length and key < current) then
          reverse[value] = key
        end
      end
    end
  end
  reverse_map_cache[map] = reverse
  return reverse
end

-- set of unicode code points representable by a native-to-unicode map (cached)
local function get_value_set(map)
  local values = value_set_cache[map]
  if values then return values end
  values = {}
  for _, value in pairs(map) do
    if type(value) == 'number' then
      values[value] = true
    elseif type(value) == 'table' then
      for _, codepoint in ipairs(value) do
        if type(codepoint) == 'number' then values[codepoint] = true end
      end
    end
  end
  value_set_cache[map] = values
  return values
end

-- load a native-to-unicode table; nil, "utf8" means UTF-8 itself
local function load_charset_map(charset)
  if type(charset) ~= 'string' then return nil end
  local name = normalize_charset_name(charset)
  if name == 'UTF_8' then return nil, 'utf8' end
  local module_name = name .. '_to_UNICODE'
  local ok, map = pcall(require, module_name)
  if not ok then
    ok, map = pcall(require, 'convert-charsets.' .. module_name)
  end
  if not ok or type(map) ~= 'table' then return nil end
  return map
end

local PARSE_ALL = { all = true }
local PARSE_REJECT = { reject = true }
local parsed_charset_cache = {}
local parsed_charset_cache_size = 0
local PARSED_CHARSET_CACHE_LIMIT = 16

-- parse a charset expression once (cached):
--   { all = true, bare_cjk = ... } when UTF-8 / CJK short-circuits,
--   { reject = true } for unknown charsets or an empty expression,
--   { set = <merged value set> } otherwise
local function get_parsed_charsets(charsets)
  local parsed = parsed_charset_cache[charsets]
  if parsed then return parsed end
  local first, merged
  for name in charsets:gmatch('[^+]+') do
    if normalize_charset_name(name) == 'CJK' then
      parsed = PARSE_ALL
      break
    end
    local map, special = load_charset_map(name)
    if special == 'utf8' then
      parsed = PARSE_ALL
      break
    elseif map == nil then
      parsed = PARSE_REJECT
      break
    end
    local values = get_value_set(map)
    if first == nil then
      first = values
    elseif merged == nil then
      merged = {}
      for codepoint in pairs(first) do merged[codepoint] = true end
      for codepoint in pairs(values) do merged[codepoint] = true end
    else
      for codepoint in pairs(values) do merged[codepoint] = true end
    end
  end
  if parsed == nil then
    if first == nil then
      parsed = PARSE_REJECT
    else
      parsed = { set = merged or first }
    end
  end
  if normalize_charset_name(charsets) == 'CJK' then
    parsed = { all = true, bare_cjk = true }
  end
  if parsed_charset_cache_size >= PARSED_CHARSET_CACHE_LIMIT then
    parsed_charset_cache = {}
    parsed_charset_cache_size = 0
  end
  parsed_charset_cache[charsets] = parsed
  parsed_charset_cache_size = parsed_charset_cache_size + 1
  return parsed
end

-- return true if a charset name can be used by FilterText or the converters
local function is_supported_charset(charset)
  if type(charset) ~= 'string' then return false end
  if normalize_charset_name(charset) == 'CJK' then return true end
  local map, special = load_charset_map(charset)
  return special == 'utf8' or map ~= nil
end

local function native_byte(native_string, index)
  if type(native_string) == 'string' then
    return native_string:byte(index)
  end
  return native_string[index]
end

-- convert string from native string to utf-8 string
-- opts.on_invalid: "replace" (default), "passthrough", or "error"
-- the second return value is false if any input could not be decoded
local function native_string_to_utf8(nstr, charset, opts)
  local on_invalid = opts and opts.on_invalid or 'replace'
  local replacement = opts and opts.replacement or REPLACEMENT_CHAR
  if type(nstr) ~= 'string' and type(nstr) ~= 'table' then return '', false end
  local map, special = load_charset_map(charset)
  if special == 'utf8' then
    if type(nstr) == 'string' then return nstr, true end
    local bytes = {}
    for i = 1, #nstr do bytes[i] = char(nstr[i]) end
    return table_concat(bytes), true
  end
  assert(map, 'unsupported charset: ' .. tostring(charset))
  local result, length, i, ok = {}, #nstr, 1, true
  while i <= length do
    local byte1 = native_byte(nstr, i)
    if byte1 == nil then break end
    local unicode
    -- a two-byte key is always > 0xFF, so it cannot collide with a single-byte key
    if byte1 ~= 0 and i < length then
      local byte2 = native_byte(nstr, i + 1)
      if byte2 ~= nil then
        unicode = map[byte1 * 256 + byte2]
        if unicode ~= nil then i = i + 1 end
      end
    end
    if unicode == nil then
      unicode = map[byte1]
      if unicode == nil and byte1 < 0x80 then
        unicode = byte1
      end
    end
    i = i + 1
    if unicode == nil then
      ok = false
      if on_invalid == 'error' then
        error(string.format('cannot decode byte 0x%02X with charset %s',
          byte1, tostring(charset)), 0)
      elseif on_invalid == 'passthrough' then
        table_insert(result, utf8.char(byte1))
      else
        table_insert(result, replacement)
      end
    elseif type(unicode) == 'table' then
      for _, codepoint in ipairs(unicode) do
        table_insert(result, utf8.char(codepoint))
      end
    else
      table_insert(result, utf8.char(unicode))
    end
  end
  return table_concat(result), ok
end

-- split a native code into its big-endian bytes
local function encode_native_code(code)
  local bytes = {}
  repeat
    table_insert(bytes, 1, char(code % 256))
    code = floor(code / 256)
  until code == 0
  return table_concat(bytes)
end

-- convert string to native string from utf-8 string
-- opts.on_unmappable: "replace" (default), "drop", or "error"
-- the second return value is false if any character could not be encoded
local function native_string_from_utf8(ustr, charset, opts)
  local on_unmappable = opts and opts.on_unmappable or 'replace'
  local replacement = opts and opts.replacement or '?'
  local map, special = load_charset_map(charset)
  if special == 'utf8' then return type(ustr) == 'string' and ustr or '', true end
  assert(map, 'unsupported charset: ' .. tostring(charset))
  local unicode_array = utf8_string_to_unicode_array(ustr)
  if not unicode_array then return '', false end
  local reverse = get_reverse_map(map)
  local result, ok = {}, true
  for i = 1, #unicode_array do
    local codepoint = unicode_array[i]
    local native_code = reverse[codepoint]
    if native_code ~= nil then
      table_insert(result, encode_native_code(native_code))
    else
      ok = false
      if on_unmappable == 'error' then
        error(string.format('cannot encode U+%04X with charset %s',
          codepoint, tostring(charset)), 0)
      elseif on_unmappable ~= 'drop' then
        table_insert(result, replacement)
      end
    end
  end
  return table_concat(result), ok
end

-- scan helpers: run under pcall so invalid utf-8 results in false, not an error
local function scan_valid_utf8(ustring)
  for _ in utf8.codes(ustring) do end
  return true
end

local function scan_charset(ustring, set, is_emoji_enabled)
  for _, cp in utf8.codes(ustring) do
    if not (is_emoji_enabled and is_emoji(cp)) and not set[cp] then
      return false
    end
  end
  return true
end

local function scan_all_emoji(ustring)
  local count = 0
  for _, cp in utf8.codes(ustring) do
    count = count + 1
    if not is_emoji(cp) then return false end
  end
  return count > 0
end

-- FilterText, check if text all in charsets
local function FilterText(text, charsets, is_emoji_enabled)
  if type(text) ~= 'string' then return false end
  if is_emoji_enabled == nil then is_emoji_enabled = false end
  if type(charsets) ~= 'string' or #charsets == 0 then
    return CharsetFilterFilter_FilterText(text)
  end
  local parsed = get_parsed_charsets(charsets)
  -- bare CJK never decodes the text, matching the previous behaviour
  if parsed.bare_cjk then return true end
  if parsed.all then
    return pcall(scan_valid_utf8, text)
  end
  if parsed.reject then
    -- unknown charsets are rejected, except for all-emoji text which
    -- short-circuits before the charset check
    if not is_emoji_enabled then return false end
    local ok, found = pcall(scan_all_emoji, text)
    return ok and found
  end
  local ok, found = pcall(scan_charset, text, parsed.set, is_emoji_enabled)
  return ok and found
end

-------------------------------------------------------------------------------------------
--[[
--  README
--  conv_from_utf is for making native string from utf-8, with charset defined
--  conv_to_utf   is for making utf8 string from native string, with charset defined
--  FilterText    is for checking if text all in charsets defined, '+' to make more than one charset
--  conv_from_utf / conv_to_utf also return a second boolean: false if the
--    conversion was lossy; unknown charsets are rejected
--  charsets supported list in normalize_charset_name function, charset_names, case insensitive
--  GBK alias to CP936, BIG5 alias to CP950, UTF8 alias to UTF_8
--]]
-------------------------------------------------------------------------------------------
return {
  FilterText = FilterText,
  conv_to_utf = native_string_to_utf8,
  conv_from_utf = native_string_from_utf8,
  is_supported_charset = is_supported_charset
}
