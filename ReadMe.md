filter string by charsets with pure lua, with converter-charsets tables, add one GB2312 table

license with GPL v2

4 functions return

```lua
--[[
--  README
--  FilterText(text, charsets, is_emoji_enabled) -> boolean
--    is for checking if text all in charsets defined, '+' to make a per-character union
--  conv_from_utf(ustr, charset[, opts]) -> native_string, ok
--    is for making native string from utf-8
--  conv_to_utf(nstr, charset[, opts]) -> utf8_string, ok
--    is for making utf8 string from native string; nstr may be a string or a byte array
--  is_supported_charset(charset) -> boolean
--    is for checking whether a charset name can be used by the functions above
--
--  charsets supported list in normalize_charset_name function, charset_names, case insensitive
--  GBK alias to CP936, BIG5 alias to CP950, UTF8 alias to UTF_8
--
--  opts for conv_from_utf:
--    on_unmappable = "replace" (default, use "?") | "drop" | "error"
--    replacement   = string used when on_unmappable == "replace"
--  opts for conv_to_utf:
--    on_invalid = "replace" (default, use U+FFFD) | "passthrough" (raw byte) | "error"
--    replacement = string used when on_invalid == "replace"
--
--  the second return value `ok` is false when the conversion was lossy.
--  unknown charset names are rejected (fail-closed) instead of allowing the text.
--]]

return {
  FilterText = FilterText,
  conv_to_utf = native_string_to_utf8,
  conv_from_utf = native_string_from_utf8,
  is_supported_charset = is_supported_charset
}
```

to use it, you need to add the script_path to package.path, like it in test.lua

```lua
package.path = package.path .. ';script_path/?.lua'
local charcode = require('charcode')
local FilterText = charcode.FilterText
local conv_to_utf = charcode.conv_to_utf
local conv_from_utf = charcode.conv_from_utf
local is_supported_charset = charcode.is_supported_charset

local native, ok = conv_from_utf('中国', 'gbk')
if not ok then
  -- some characters could not be encoded
end
```

to make dist, just run in linux ` make clean && make test `
`make check-data` validates the packaged mapping tables offline

`overrides/` contains corrected mapping tables that override the ones copied from
`lua/convert-charsets`; they are always copied into `dist/charcode-lua`

to use with rime, 
- run `make clean && make test`
- copy `dist/charcode-lua` to `path_to_rime_user_dir/lua`
- patch lines in `charcode_lua_schema_patch.txt` to your schema custom file
- deploy your schema, and have fun
