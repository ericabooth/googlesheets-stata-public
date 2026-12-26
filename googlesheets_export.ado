*! googlesheets_export v0.1.7  2026-12-27
*! The column types go to the helper with the data, so a string variable stays
*! text in the Sheet ("00123" keeps its leading zeros).
*! Export the current Stata dataset to a Google Sheet range.
*! Modelled on `export excel using ...'.
*!
*!   googlesheets export using "<id-or-url>" , sheet("Tab name") [range("A1")] ///
*!       [replace] [append] [firstrow(variables)] [keyfile() tokenfile() verbose]
*!
*! Options:
*!   sheet(name)            sheet (tab) to write to
*!   range(A1)              top-left cell (default: A1).  With append, a cell in the
*!                          table that gets the new rows.
*!   replace                overwrite (default behaviour); kept for symmetry
*!                          with `export excel'
*!   append                 append rows to the end of the existing data
*!   firstrow(variables)    write the variable names as the first row
*!
*! The tab named in sheet() must already exist.  Create it first with
*! `googlesheets addsheet, ...' if needed.

program define googlesheets_export
    version 17.0
    syntax using/, SHeet(string) [ RANGE(string) REPLACE APPEND  ///
        FIRSTrow(string) KEYfile(string) TOKENfile(string) VERBose ]

    if "`firstrow'" != "" & "`firstrow'" != "variables" {
        display as error "firstrow() accepts only variables (write var names as row 1)"
        exit 198
    }
    if "`range'" == "" local range "A1"

    googlesheets_auth, keyfile(`"`keyfile'"') tokenfile(`"`tokenfile'"')
    local client_json `"`r(client_json)'"'
    local token_json  `"`r(token_json)'"'

    * Dump current data to a temp TSV.  The helper will read it.
    tempfile datain
    * With verbose the TSV stays, so the printed command can be run again.
    if "`verbose'" != "" {
        local k 1
        capture confirm new file `"`datain'_`k'.tsv"'
        while _rc == 602 {
            local ++k
            capture confirm new file `"`datain'_`k'.tsv"'
        }
        local datain `"`datain'_`k'.tsv"'
    }
    * export delimited writes a float with 8 digits, and some floats need 9.
    * A double copy gives the helper every digit.
    quietly ds, has(type float)
    local _fl "`r(varlist)'"
    if "`_fl'" != "" {
        preserve
        quietly recast double `_fl'
    }
    quietly export delimited using `"`datain'"', delimiter(tab) quote ///
        `=cond("`firstrow'" != "", "", "novarnames")' replace
    if "`_fl'" != "" restore

    * One letter per variable, in dataset order: s = string, f = float,
    * l = numeric with value labels (L if float), n = any other numeric.  The helper converts only the numeric
    * columns to numbers.  The file has a float with all the digits of its
    * binary value (3.58 is written 3.579999923706055), so the helper writes an f
    * value as the shortest decimal that gives back the same float (3.58).
    local ctypes ""
    foreach v of varlist _all {
        local _t : type `v'
        if substr("`_t'", 1, 3) == "str"  local ctypes "`ctypes's"
        else if "`: value label `v''" != "" local ctypes = "`ctypes'" + cond("`_t'" == "float", "L", "l")
        else if "`_t'" == "float"         local ctypes "`ctypes'f"
        else                              local ctypes "`ctypes'n"
    }
    local hdr = cond("`firstrow'" != "", "true", "false")

    _gs_jesc, raw(`"`macval(client_json)'"')
    mata: st_local("cj", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(token_json)'"')
    mata: st_local("tj", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(using)'"')
    mata: st_local("ss", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(sheet)'"')
    mata: st_local("sh", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(range)'"')
    mata: st_local("rg", st_global("r(escaped)"))
    _gs_jesc, raw(`"`macval(datain)'"')
    mata: st_local("di", st_global("r(escaped)"))

    local sub = cond("`append'" != "", "append_range", "write_range")

    tempfile argjson
    tempname h
    quietly file open `h' using `"`argjson'"', write text replace
    file write `h' `"{"' _n
    file write `h' `"  "subcommand":"`macval(sub)'","' _n
    file write `h' `"  "client_json":"`macval(cj)'","' _n
    file write `h' `"  "token_json":"`macval(tj)'","' _n
    file write `h' `"  "spreadsheet":"`macval(ss)'","' _n
    file write `h' `"  "sheet":"`macval(sh)'","' _n
    file write `h' `"  "range":"`macval(rg)'","' _n
    file write `h' `"  "col_types":"`macval(ctypes)'","' _n
    file write `h' `"  "header_row":`macval(hdr)',"' _n
    file write `h' `"  "data_in_path":"`macval(di)'""' _n
    file write `h' `"}"' _n
    file close `h'

    googlesheets_runpy, args(`"`argjson'"') `verbose'
    if "`r(status)'" != "ok" {
        mata: errprintf("%s\n", "googlesheets export: " + st_global("r(error)") + " -- " + st_global("r(message)"))
        exit 198
    }
    mata: st_local("content", st_global("r(content)"))
    _gs_field, content(`"`macval(content)'"') key("updatedRange")
    mata: st_local("updated", st_global("r(value)"))
    _gs_field, content(`"`macval(content)'"') key("updatedCells")
    mata: st_local("cells", st_global("r(value)"))

    display as result _n "[googlesheets export]"
    display as text   `"  spreadsheet: `macval(using)'"'
    display as text   `"  sheet:       `macval(sheet)'"'
    display as text   "  mode:        `=cond("`append'" != "", "append", "replace")'"
    display as text   `"  updated:     `macval(updated)'   (`macval(cells)' cells)"'
end
