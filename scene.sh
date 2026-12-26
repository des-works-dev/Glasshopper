# How the install looks in Terminal; build.sh reads this file. In the middle of an empty screen the name, a bar, and the step below it; at the end the bar draws together and becomes the keys ⌘ and Tab.
# In a small window, a pipe, or with NO_COLOR it is one plain line a step.
# The bar is made of the ground colour of whole lines only: block signs leave hair lines in Terminal.
fancy=0 wide=60 full=0 now=0 closed=0 job=
if [[ -t 1 && -z $NO_COLOR && $TERM == *256color* && ${(L)${LC_ALL:-${LC_CTYPE:-$LANG}}} == *utf-8* ]] && zmodload zsh/datetime zsh/mathfunc 2>/dev/null; then
  H=$(tput lines) W=$(tput cols); (( W >= 64 && H >= 16 )) && fancy=1; fi
[[ -t 1 && -z $NO_COLOR ]] && { G=$'\e[38;5;113m' D=$'\e[38;5;245m' B=$'\e[1m' N=$'\e[0m'; } || G= D= B= N=

row() { printf '\e[%d;1H' $(( top + $1 )); }
mid() { printf '\e[%d;1H\e[2K\e[%dG%s' $(( top + $1 )) $(( (middle - $#2) / 2 + 1 )) $3$N; }     # LINE, the text without colours, the text
mix() { local -F t=$1; (( t < 0 )) && t=0; (( t > 1 )) && t=1; R=$(( int($2 + ($5 - $2) * t) )); V=$(( int($3 + ($6 - $3) * t) )); L=$(( int($4 + ($7 - $4) * t) )); }
place() { local s=Glasshopper i out= big=0; H=$(tput lines) W=$(tput cols) middle=$W
  [[ $TERM_PROGRAM == Apple_Terminal ]] && big=1 middle=$(( 2 * (2 * ((W / 2 - 11) / 2) + 11) ))   # it knows lines of double height; big letters stand on every second cell, all the rest follows them
  left=$(( (middle - wide) / 2 )) top=$(( (H - 10 - big) / 2 )); (( top < 1 )) && top=1; (( left < 0 )) && left=0
  for (( i = 1; i <= $#s; i++ )); do mix $(( (i - 1) / 10.0 )) 70 188 96 206 240 92; out+=$'\e[38;2;'"$R;$V;${L}m$s[i]"; done
  if (( big )); then for i in 3 4; do printf '\e[%d;1H\e#%d\e[%dG%s' $(( top + i - 3 )) $i $(( (W / 2 - 11) / 2 + 1 )) $B$out$N; done; top=$(( top + 1 )); else mid 0 $s $B$out; fi
  mid 1 "The ⌘ Tab your Mac deserves" "${D}The ⌘ Tab your Mac deserves"; said=; }
# bar X WIDTH FULL LIGHT: the colours of one line of it; paint N puts them on the last N of the three lines it has
clear1() { cell=(); for (( i = 1; i <= wide; i++ )); do cell[i]=' '; done; }
bar() { local x=$1 w=$2 c; local -F a d
  for (( c = x; c < x + w; c++ )); do d=$(( (c - $4) / 7.0 )); a=$(( exp(-d * d) ))
    if (( c - 0.5 <= $3 )); then mix $(( (c - 1) / (wide - 1.0) )) 24 136 84 184 238 72; d=$(( ($3 - c) / 5.0 )); a=$(( 0.55 * a + 0.35 * exp(-d * d) )); mix $a $R $V $L 226 255 138
    else mix $(( 0.3 * a )) 57 62 78 150 170 150; fi
    cell[c]=$'\e[48;2;'"$R;$V;${L}m "; done; cell[x+w-1]+=$N; }
paint() { local r out=$'\e[?2026h'; for (( r = 6 - $1; r <= 5; r++ )); do out+=$'\e['"$(( top + r ));$(( left + 1 ))H${(j::)cell}$N"; done; print -rn -- $out$'\e[?2026l'; }
frame() { local -F t=$(( (EPOCHREALTIME - began) / 2.2 )); (( turned )) && { turned=0; printf '\e[2J'; place; }
  clear1; bar 1 $wide $(( full * wide )) $(( (t - floor(t)) * (wide + 32) - 16 )); paint 2; }

scene_open() { setopt localoptions noerrexit; typeset -gF full=0 began; typeset -g turned=0
  if (( ! fancy )); then print "\n  $G${B}Glasshopper$N  ${D}The ⌘Tab your Mac deserves$N\n"; return 0; fi
  began=$EPOCHREALTIME; printf '\e[?25l'; repeat $H print; place; trap 'turned=1' WINCH; return 0; }          # what was on the screen moves up, nothing is erased
scene_leave() { if (( fancy && ! closed )); then closed=1; row ${1:-9}; printf '\e[J\e[?25h'; fi; return 0; }  # the cursor comes back, below the scene
trap 'scene_leave' EXIT; trap '[[ -n $job ]] && kill $job 2>/dev/null; scene_leave; exit 130' INT TERM

# step NAME COMMAND...: what the command says goes to the log and is shown only if it fails
step() { setopt localoptions noerrexit; local say=$1 ok=0 sec; local -F from=$full goal s t; shift; now=$(( now + 1 )); goal=$(( now < $#goals ? goals[now] : 1 ))
  [[ -t 1 ]] && (( ! fancy )) && printf '  … %s\r' $say
  "$@" >$log 2>&1 & job=$!
  if (( fancy )); then s=$EPOCHREALTIME
    while kill -0 $job 2>/dev/null; do t=$(( EPOCHREALTIME - s ))
      full=$(( from + (goal - from) * (1 - exp(-t / (now == 1 ? 24 : 1.5))) ))                        # nobody knows how much is left: the bar runs slower and slower
      sec="$(( int(t) ))s"; [[ $say$sec != $said ]] && { mid 7 "$say  ${(l:3:)sec}" "$say  $D$sec"; said=$say$sec; }
      frame; sleep 0.04; done; fi
  wait $job || ok=$?; job=
  if (( ok )); then
    if (( fancy )); then mid 7 "✕ $say" "${B}✕ $say"; scene_leave; else print "  ✕ $say\n"; fi
    cat $log; print "\n  It did not work. Is this macOS 26 with Apple's tools for it? If yes, please open an issue with the text above:\n  https://github.com/des-works-dev/Glasshopper/issues\n"; exit 1; fi
  if (( fancy )); then from=$full; for i in {1..9}; do full=$(( from + (goal - from) * (1 - (1 - i / 9.0) ** 3) )); frame; sleep 0.03; done; else print "  $G✓$N $say"; fi; return 0; }

# key X WIDTH NAME T RED GREEN BLUE: its outline, bright at T 0, in its own colour at T 1
key() { local line=${(l:$2-2::─:):-} gap=${(l:$2-2:):-} x=$(( left + $1 )); mix $4 226 255 138 $5 $6 $7; local c=$'\e[38;2;'"$R;$V;${L}m"
  printf '\e[%d;%dH%s' $(( top + 3 )) $x "$c╭$line╮" $(( top + 4 )) $x "$c│$gap│" $(( top + 5 )) $x "$c╰$line╯$N" $(( top + 4 )) $(( x + ($2 - $#3) / 2 )) "$B$3$N"; }

# scene_ready: only built; scene_keys: installed, the bar becomes the keys
scene_ready() { setopt localoptions noerrexit; if (( fancy )); then mid 7 "Ready: $1" "${G}Ready:$N $1"; scene_leave; else print "\n  ${B}Ready:$N $1\n"; fi; return 0; }
scene_keys() { setopt localoptions noerrexit; local f c a z; local -F e
  if (( ! fancy )); then print "\n  ${B}Done.$N Glasshopper is open. Allow ${B}Accessibility$N and ${B}Screen Recording$N,\n  click Restart, then hold $G⌘ Tab$N.\n"; return 0; fi
  mid 7 "" ""; for f in {0..22}; do clear1; bar 1 $wide 99 $(( f * 3.6 - 10 )); paint 2; sleep 0.02; done
  for f in {1..18}; do e=$(( f / 18.0 )); e=$(( e * e * (3 - 2 * e) )); a=$(( int(rint(1 + 23 * e)) )) z=$(( int(rint(wide - 23 * e)) ))
    clear1; bar $a $(( z - a + 1 )) 99 -30; paint 2; sleep 0.02; done
  clear1; paint 2                                                                                      # the keys: outlines as high as the bar was
  for c in 0 0.2 0.4 0.6 0.8 1; do printf '\e[?2026h'; key 24 5 ⌘ $c 84 180 92; key 29 9 Tab $c 150 214 88; printf '\e[?2026l'; sleep 0.04; done
  mid 7 "Allow Accessibility and Screen Recording," "${D}Allow$N Accessibility ${D}and$N Screen Recording${D},"
  mid 8 "click Restart, then hold these two." "${D}click$N Restart${D}, then hold these two."; scene_leave 10; }
