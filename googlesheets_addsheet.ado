*! googlesheets_addsheet v0.1.2  2026-12-27
*! Add a new sheet (tab) to a Google Sheet.
*!   googlesheets addsheet, spreadsheet("<id-or-url>") title("New Tab")    ///
*!       [rows(1000) cols(26) index(0) keyfile() tokenfile() verbose]

program define googlesheets_addsheet, rclass
    version 17.0
    syntax , SPReadsheet(string) TITLE(string)              ///
        [ ROWS(integer 0) COLS(integer 0) INDex(integer -1) ///
          KEYfile(string) TOKENfile(string) VERBose ]

    googlesheets_auth, keyfile(`"`keyfile'"') tokenfile(`"`tokenfile'"')
    local client_json `"`r(client_json)'"'
    local token_json  `"`r(token_json)'"'

    _gs_jesc, raw(`"`macval(client_json)'"')
    mata: st_local("cj", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(token_json)'"')
    mata: st_local("tj", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(spreadsheet)'"')
    mata: st_local("ss", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(title)'"')
    mata: st_local("ti", st_global("r(escaped)"))

    tempfile argjson
    tempname h
    quietly file open `h' using `"`argjson'"', write text replace
    file write `h' `"{"' _n
    file write `h' `"  "subcommand":"add_sheet","' _n
    file write `h' `"  "client_json":"`macval(cj)'","' _n
    file write `h' `"  "token_json":"`macval(tj)'","' _n
    file write `h' `"  "spreadsheet":"`macval(ss)'","' _n
    file write `h' `"  "title":"`macval(ti)'""'
    if `rows' > 0  {
        file write `h' `","' _n `"  "rows":`macval(rows)'"'
    }
    if `cols' > 0  {
        file write `h' `","' _n `"  "cols":`macval(cols)'"'
    }
    if `index' >= 0 {
        file write `h' `","' _n `"  "index":`macval(index)'"'
    }
    file write `h' _n `"}"' _n
    file close `h'

    googlesheets_runpy, args(`"`argjson'"') `verbose'
    if "`r(status)'" != "ok" {
        mata: errprintf("%s\n", "googlesheets addsheet: " + st_global("r(error)") + " -- " + st_global("r(message)"))
        exit 198
    }
    mata: st_local("content", st_global("r(content)"))
    _gs_field, content(`"`macval(content)'"') key("title")
    mata: st_local("new_title", st_global("r(value)"))
    _gs_field, content(`"`macval(content)'"') key("sheetId")
    mata: st_local("new_id", st_global("r(value)"))

    display as result _n "[googlesheets addsheet]"
    display as text   `"  added tab:  `macval(new_title)'  (sheetId=`macval(new_id)')"'
    display as text   `"  in:         `macval(spreadsheet)'"'

    return local title    `"`macval(new_title)'"'
    return local sheetId  `"`macval(new_id)'"'
end
