# Send US keysyms to the focused X11 client without focusing this panel.
set fn 0
proc mods {} {
    foreach var {shift ctrl alt fn} {
        .keys.$var configure -fg [expr {[set ::$var] ? $::yellow : $::fg}]
    }
    foreach w [array names ::keyFaces] {
        $w configure -text [lindex $::keyFaces($w) $::shift]
    }
    if {$::fn} {
        for {set i 0} {$i < 12} {incr i} {
            .keys.b0_$i configure -text F[expr {$i+1}]
        }
    }
}
proc sendkey {key} {
    if {$key in {shift ctrl alt fn}} {
        set ::$key [expr {![set ::$key]}]
    } else {
        if {$::fn} {
            set i [lsearch -exact {1 2 3 4 5 6 7 8 9 0 minus equal} $key]
            if {$i >= 0} {set key F[expr {$i+1}]}
            set ::fn 0
        }
        set chain {}
        foreach var {ctrl alt shift} {
            if {[set ::$var]} {lappend chain $var; set ::$var 0}
        }
        lappend chain $key
        catch {exec xdotool key --clearmodifiers [join $chain +]}
    }
    mods
}
set row 0
foreach line {
    {1 2 3 4 5 6 7 8 9 0 - =}
    {q w e r t y u i o p {[} {]}}
    {a s d f g h j k l {;} ' Back}
    {Shift z x c v b n m , . / Enter}
} {
    set col 0
    foreach char $line {
        set code [string map [list - minus = equal {[} bracketleft {]} bracketright {;} semicolon ' apostrophe , comma . period / slash Back BackSpace Enter Return Shift shift] $char]
        set name .keys.b${row}_$col
        if {$char eq "Shift"} {set name .keys.shift}
        btn $name $char [list sendkey $code] [expr {4+85*$col}] [expr {4+51*$row}] 81 47 #272729 $fg
        if {[string length $char] == 1} {
            set upper [string toupper $char]
            if {$row == 0} {set upper [lindex {! @ # $ % ^ & * ( ) _ +} $col]}
            if {$row == 1 && $col >= 10} {set upper [format %c [expr {123+2*($col-10)}]]}
            if {$row == 2 && $col == 9} {set upper :}
            if {$row == 2 && $col == 10} {set upper [format %c 34]}
            if {$row == 3 && $col >= 8} {set upper [lindex {< > ?} [expr {$col-8}]]}
            set keyFaces($name) [list $char $upper]
        }
        incr col
    }
    incr row
}
set x 4
foreach {label key width} {Esc Escape 78 Tab Tab 78 Ctrl ctrl 78 Alt alt 78 Fn fn 70 ` grave 62 \\ backslash 62 Space space 182 ← Left 84 ↑ Up 84 ↓ Down 84 → Right 80} {
    btn .keys.[string tolower $key] $label [list sendkey $key] $x 208 [expr {$width-4}] 47 #343437 $fg
    incr x $width
}
set keyFaces(.keys.grave) [list ` ~]
set keyFaces(.keys.backslash) [list [format %c 92] |]
