*! googlesheets v0.1.11  2026-12-27
* Versions
*   0.1.11 2026-12-27  export writes every digit of a float; import keeps text of
*                      16 or more digits as text when a number would not hold
*                      every digit; the sign-in stops when tokenfile() names a
*                      file that is not a token file
*   0.1.10 2026-12-27  export of one variable clears the cell of a missing value;
*                      spreadsheet and tab names may contain $ and a backtick;
*                      PLUS may start with ~
*   0.1.9  2026-12-27  import reads decimals in double precision and keeps blank
*                      rows; export writes value labels as text; format changes
*                      only the attributes named; since() takes a header such as 2024
*   0.1.8  2026-12-25  export, append reports the number of cells written; with
*                      verbose, the printed helper command can be run again;
*                      addchart prints a note when names() is given
*   0.1.7  2026-11-09  tab names, ranges, and text may contain apostrophes; export
*                      sends floats at float precision; put value() accepts 5.
*                      and +5
*   0.1.6  2026-11-09  import needs clear when data are in memory; multi-account
*                      addresses; export keeps string variables as text; put
*                      writes a missing value as a blank cell; addchart checks
*                      type(); a service-account key signs in with no browser
*! Stata wrapper for the Google Sheets API.
*!
*! Read, write, and structurally edit Google Sheets from Stata, the way
*! `import excel' / `export excel' / `putexcel' work but against a Sheet
*! identified by URL or spreadsheet ID.  Placement of values
*! and matrices, on-demand cell formatting, sheet (tab) management, and
*! filtered reads of Google Forms response sheets.
*!
*! Subcommand interface:
*!     googlesheets import      using "<id-or-url>" [, ...]
*!     googlesheets export      using "<id-or-url>" [, ...]
*!     googlesheets put         using "<id-or-url>" , cell() ...
*!     googlesheets list                            , spreadsheet()
*!     googlesheets ping                            , spreadsheet()
*!     googlesheets create                          , title() [sheettitle()]
*!     googlesheets addsheet                        , spreadsheet() title()
*!     googlesheets deletesheet                     , spreadsheet() title()
*!     googlesheets renamesheet                     , spreadsheet() ...
*!     googlesheets format      using "<id-or-url>" , sheet() range() ...
*!     googlesheets addchart    using "<id-or-url>" , sheet() type() ...
*!
*! Setup: see `help googlesheets##setup'.
*!
*! Authorship: Eric Booth, Texas 2036.  MIT-licensed.

program define googlesheets
    version 17.0
    * Subcommand may be followed immediately by a comma (no space) when
    * the user types e.g. `googlesheets ping, spreadsheet(...)'.  Use
    * parse(", ") so gettoken peels just the keyword and leaves the
    * leading comma on `0' for the subcommand handler's syntax line.
    gettoken sub 0 : 0, parse(", ")
    if "`sub'" == "" {
        display as error "googlesheets: missing subcommand"
        display as error "  Valid: create | import | export | put | format | addchart | list | ping | addsheet"
        display as error "         | deletesheet | renamesheet"
        display as error "  See {bf:help googlesheets}."
        exit 198
    }
    local sub = lower(strtrim("`sub'"))
    local _valid "create import export put list ping addsheet deletesheet renamesheet format addchart help"
    if !`:list sub in _valid' {
        display as error "googlesheets: unknown subcommand '`sub''"
        display as error "  Valid: `_valid'"
        exit 198
    }
    if "`sub'" == "help" {
        help googlesheets
        exit 0
    }
    * macval(): $ and ` in user text reach the subcommand unexpanded.
    googlesheets_`sub' `macval(0)'
end
