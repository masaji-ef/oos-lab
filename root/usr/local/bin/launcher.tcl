#!/usr/bin/wish
# OOS panel palette. The launcher and controls do not take keyboard focus.
set bg #0a0a0b
set fg #f2f2f2
set bar #151516
set button #1e1e20
set border #343437
set dim #a4a4a6
set yellow #f0e442
set green #2ec4a0
set blue #56b4e9
proc panel {w geometry} {
    if {$w ne "."} {toplevel $w}
    wm overrideredirect $w 1
    wm geometry $w $geometry
    $w configure -bg $::bg
}
panel . 1024x536+0+0
wm title . "OOS Lab"
panel .bar 1024x64+0+536
panel .keys 1024x260+0+276
wm withdraw .keys
set hardware [regexp {event[0-9]+.*slave +keyboard} [exec xinput list]]
set home 1
set typing 0
set shift 0
set ctrl 0
set alt 0
canvas .c -bg $bg -highlightthickness 0
pack .c -fill both -expand 1
proc title {x y text size color {weight normal}} {
    .c create text $x $y -anchor w -text $text -fill $color -font [list "DejaVu Sans" -$size $weight]
}
.c create rectangle 0 0 1024 62 -fill $bar -outline {}
.c create line 0 62 1024 62 -fill $border
.c create line 22 38 32 38 32 21 49 21 49 38 59 38 -fill $yellow -width 3
title 74 31 "OOS" 24 $fg bold
title 142 31 "Lab" 24 $yellow bold
.c create line 211 17 211 45 -fill #424245
title 234 31 "Workspace" 17 $dim
foreach x {737 744} {.c create rectangle $x 24 [expr {$x+3}] 38 -fill #e3b341 -outline {}}
title 761 31 "Acquisition & SCPI paused" 17 #e3b341
title 24 98 "Applications" 23 $fg bold
title 763 98 "Session files are held in RAM" 16 $dim
proc icon {n c color} {
    set p [list $c create line]
    set options [list -width 3 -capstyle round -joinstyle round -fill $color]
    switch $n {
        0 { {*}$p 3 6 16 17 3 28; {*}$p 20 29 36 29 }
        1 { {*}$p 11 7 3 17 11 27; {*}$p 28 7 36 17 28 27; {*}$p 23 3 16 32 }
        2 { {*}$p 3 30 3 5 15 5 20 10 36 10 36 30 3 30; {*}$p 4 15 35 15 }
        3 { {*}$p 2 9 14 9; {*}$p 8 3 8 15; {*}$p 24 9 36 9; {*}$p 4 22 13 31; {*}$p 4 31 13 22
            {*}$p 24 24 36 24; {*}$p 24 30 36 30 }
        4 { {*}$p 3 10 34 10 27 3; {*}$p 34 24 3 24 10 31 }
        5 { {*}$p 2 20 9 20 15 5 22 31 28 15 32 20 38 20 }
    }
    $c itemconfigure all {*}$options
}
proc hideKeys {} {
    set ::typing 0
    foreach var {shift ctrl alt fn} {set ::$var 0}
    mods
    wm withdraw .keys
    .bar.k configure -fg $::fg
    fit
}
proc fit {} {
    if {[catch {exec xdotool getactivewindow} id]} return
    if {[catch {exec xdotool search --onlyvisible --class Alacritty} ids] || $id ni $ids} return
    set height [expr {$::typing ? 276 : 536}]
    catch {exec xdotool windowmove $id 0 0 windowsize $id 1024 $height}
}
proc openApp {name args} {
    set ::home 0
    lower .
    exec alacritty -v --config-file /etc/xdg/lab.toml --title $name -e {*}$args >> /tmp/terminal.log 2>@1 &
    after 400 fit
    after 1000 fit
    if {!$::hardware && $name ni {Files Processes}} {after 350 showKeys}
}
set i 0
foreach {name help color cmd} {
    Terminal   {Interactive shell}    #f0e442 {/bin/sh -i}
    Python     {Python 3 console}     #56b4e9 {python3 -q}
    Files      {Midnight Commander}   #2ec4a0 {mc}
    Calculator {Precision arithmetic} #e08cc0 {bc -l}
    {SCPI TCP} {External instruments} #f09040 {/usr/local/bin/scpi}
    Processes  {CPU and memory}       #a090f0 {top}
} {
    set w .tile$i
    frame $w -bg $::button -highlightbackground $border -highlightthickness 1
    place $w -x [expr {24+330*($i%3)}] -y [expr {132+196*($i/3)}] -width 316 -height 180
    canvas $w.icon -bg $button -highlightthickness 0
    place $w.icon -x 21 -y 20 -width 44 -height 38
    icon $i $w.icon $color
    label $w.title -text $name -fg $fg -bg $button -font {{DejaVu Sans} -23 bold}
    label $w.help -text $help -fg #b6b6bb -bg $button -font {{DejaVu Sans} -16}
    label $w.arrow -text "↗" -fg $dim -bg $button -font {{DejaVu Sans} -23}
    place $w.title -x 19 -y 86
    place $w.help -x 19 -y 127
    place $w.arrow -x 263 -y 16
    foreach part [linsert [winfo children $w] 0 $w] {
        bind $part <ButtonPress-1> [list $w configure -highlightbackground $color]
        bind $part <ButtonRelease-1> [list selectTile $w $name $cmd]
    }
    incr i
}
proc selectTile {w name cmd} {
    $w configure -highlightbackground $::border
    set target [winfo containing [winfo pointerx .] [winfo pointery .]]
    if {$target eq $w || [string match "$w.*" $target]} {openApp $name {*}$cmd}
}
proc btn {w label action x y width height color fg} {
    button $w -text $label -command $action -bg $color -fg $fg -relief flat -bd 0 -highlightthickness 0 \
        -activebackground #414146 -activeforeground $::yellow -font {{DejaVu Sans} -17 bold} -takefocus 0
    place $w -x $x -y $y -width $width -height $height
}
proc home {} {set ::home 1; hideKeys; raise .; raise .bar}
proc nextApp {} {
    set ::home 0
    lower .
    exec xdotool key alt+Tab
    after 200 fit
}
proc keyboard {} {
    if {$::typing} {hideKeys; return}
    if {$::home} {
        if {[catch {exec xdotool getactivewindow}]} {openApp Terminal /bin/sh -i} else {lower .; set ::home 0}
    }
    showKeys
}
proc showKeys {} {
    if {$::home} return
    set ::typing 1
    wm deiconify .keys
    raise .keys
    .bar.k configure -fg $::yellow
    fit
}
proc front {} {
    if {!$::home && [catch {exec xdotool getactivewindow}]} {
        if {[incr ::idle] > 4} {home}
    } else {set ::idle 0}
    if {$::typing} {raise .keys}
    raise .bar
    close [open /tmp/beat w]
    after 300 front
}
source [file join [file dirname [info script]] keyboard.tcl]
btn .bar.apps "Apps" home 6 4 142 56 $button $fg
btn .bar.next "Switch" nextApp 154 4 164 56 $button $fg
btn .bar.k "Keyboard" keyboard 324 4 204 56 $button $fg
btn .bar.close "Close app" {if {!$::home} {exec xdotool key alt+F4}} 534 4 190 56 $button $fg
btn .bar.exit "Return to OOS" {exit} 730 4 288 56 $yellow $bg
set idle 0
front
puts "launcher ready"
close [open /tmp/launcher-ready w]
