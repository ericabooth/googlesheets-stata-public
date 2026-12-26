*! _gs_field v0.1.2  2026-12-27
*! CONTENT() is optional: an empty blob returns an empty value.
*! Extract `key=value' from a content blob returned by googlesheets_runpy.
*! INTERNAL helper.  Used by every googlesheets_* subcommand that needs
*! to pull individual result fields out of the runpy r(content) blob.
*!
*! Usage:
*!   googlesheets_runpy, args(...)
*!   local content `"`r(content)'"'
*!   _gs_field, content(`"`content'"') key("title")
*!   local title `"`r(value)'"'

program define _gs_field, rclass
version 17.0
    * CONTENT is optional: an empty blob is a valid input (the requested key
    * is simply absent) and must return an empty value, not error out.  A
    * required CONTENT() would abort with "option content() required" the
    * moment a caller passed an empty result blob -- see googlesheets_runpy,
    * which now diagnoses that upstream.
    syntax , KEY(string) [ CONTENT(string) ]

    * In Mata, so that a $ or a backtick in a title is not read as a macro.
    mata: st_local("_val", _gs_field_m(st_local("content"), st_local("key")))
    return local value `"`macval(_val)'"'
end

mata:
// The text after the first "=" on the last line that starts with key=.
string scalar _gs_field_m(string scalar content, string scalar key)
{
    real scalar p, i
    string scalar val
    string rowvector lines

    val = ""
    lines = tokens(content, char(10))
    for (i = 1; i <= cols(lines); i++) {
        p = strpos(lines[i], "=")
        if (p > 0) {
            if (substr(lines[i], 1, p - 1) == key) val = substr(lines[i], p + 1, .)
        }
    }
    return(val)
}
end
