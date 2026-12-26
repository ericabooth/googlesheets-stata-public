*! googlesheets_create v0.1.3  2026-12-27
*! Create a brand-new Google Sheet (spreadsheet) in the user's Drive and
*! return its id and URL, so a script can build a report from scratch.
*!   googlesheets create, title("My report") [sheettitle("Data")            ///
*!       keyfile() tokenfile() verbose]
*!
*! Returns:
*!   r(id)          the new spreadsheet id
*!   r(url)         the new spreadsheet URL (open it in a browser)
*!   r(spreadsheet) the URL as well (drop-in for later spreadsheet()/using)
*!   r(title)       the spreadsheet title

program define googlesheets_create, rclass
    version 17.0
    syntax , TITLE(string) [ SHEETtitle(string)                 ///
        KEYfile(string) TOKENfile(string) VERBose ]

    googlesheets_auth, keyfile(`"`keyfile'"') tokenfile(`"`tokenfile'"')
    local client_json `"`r(client_json)'"'
    local token_json  `"`r(token_json)'"'

    _gs_jesc, raw(`"`macval(client_json)'"')
    mata: st_local("cj", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(token_json)'"')
    mata: st_local("tj", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(title)'"')
    mata: st_local("ti", st_global("r(escaped)"))

    tempfile argjson
    tempname h
    quietly file open `h' using `"`argjson'"', write text replace
    file write `h' `"{"' _n
    file write `h' `"  "subcommand":"create_spreadsheet","' _n
    file write `h' `"  "client_json":"`macval(cj)'","' _n
    file write `h' `"  "token_json":"`macval(tj)'","' _n
    file write `h' `"  "title":"`macval(ti)'""'
    if `"`macval(sheettitle)'"' != "" {
        _gs_jesc, raw(`"`macval(sheettitle)'"')
        mata: st_local("_rx", st_global("r(escaped)"))
        file write `h' `","' _n `"  "sheet_title":"`macval(_rx)'""'
    }
    file write `h' _n `"}"' _n
    file close `h'

    googlesheets_runpy, args(`"`argjson'"') `verbose'
    if "`r(status)'" != "ok" {
        mata: errprintf("%s\n", "googlesheets create: " + st_global("r(error)") + " -- " + st_global("r(message)"))
        exit 198
    }
    mata: st_local("content", st_global("r(content)"))
    _gs_field, content(`"`macval(content)'"') key("spreadsheetId")
    mata: st_local("new_id", st_global("r(value)"))
    _gs_field, content(`"`macval(content)'"') key("spreadsheetUrl")
    mata: st_local("new_url", st_global("r(value)"))
    _gs_field, content(`"`macval(content)'"') key("title")
    mata: st_local("new_title", st_global("r(value)"))

    display as result _n "[googlesheets create]"
    display as text   `"  created:  `macval(new_title)'"'
    display as text   `"  id:       `macval(new_id)'"'
    display as text   `"  url:      {browse "`new_url'":`new_url'}"'

    return local id          `"`new_id'"'
    return local url         `"`new_url'"'
    return local spreadsheet `"`new_url'"'
    return local title       `"`macval(new_title)'"'
end
