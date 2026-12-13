#!/bin/bash

# default settings
guy_color="255;0;255"
guy_symbol="0"
guy_has_hat=false
guy_hat="_"
guy_hat_color="255;0;0"

black_rgb="0;0;0"
default_rgb="60;255;60"
debugging_mode=false

while (( $# )); do
    case "$1" in
        (--guy-color) guy_color="$2"; shift 2 ;;
        (--guy-symbol)
            if grep -qE '\S' <<< "$2"; then
                guy_symbol="$2"
                shift 2
            fi
        ;;
        (--guy-hat) 
            if grep -qE '\S' <<< "$2"; then
                guy_hat="$2"
                guy_has_hat=true
                shift 2
            fi 
        ;;
        (--guy-hat-color) guy_hat_color="$2"; guy_has_hat=true; shift 2 ;;
        (--debug) debugging_mode=true ; shift ;;
        (*) shift ;;
    esac
done 



set_screen_size() {
    screen_width=$(tput cols)
    screen_height=$(tput lines)
    screen_x_middle=$(( screen_width / 2))
    screen_y_middle=$(( screen_height / 2))
}
set_screen_size

create_blank() {
    blank_line=""
    for (( i=0; i<screen_width; i++ )); do
        blank_line+=" "
    done
    blank_screen=""
    for (( i=0; i<screen_height; i++ )); do
        blank_screen+="\n$blank_line"
    done
    blank_screen=${blank_screen:2}
}
create_blank

go_to() { echo -ne "\e[${1};${2}H";}
set_color() { echo -ne "\e[38;2;${1};1m";}
set_bg_color() { echo -ne "\e[48;2;${1}m";}
fill_screen() {
    go_to 1 1
    set_bg_color ${1}
    echo -ne "$blank_screen"
}
fill_screen "$black_rgb"

set_color "255;0;255"
set_bg_color "0;255;0"
go_to "$((screen_y_middle - 1))" "$((screen_x_middle - 5))"
echo -ne "Go Outside"
set_color "0;255;0"
set_bg_color "$black_rgb"
go_to "$screen_y_middle" "$((screen_x_middle - 5))"
echo -ne "Loading..."
go_to 1 1 

# init the map arrays from files
declare -a map_symbols map_colors map_bg_colors map_barriers
load_array() { local -n array="$1"; local file="$2"; local line; while read -r line; do array+=("$line"); done < "$file";}
load_array map_symbols map_data/map_symbols.txt
load_array map_colors map_data/map_colors.txt
load_array map_bg_colors map_data/map_bg_colors.txt
load_array map_barriers map_data/map_barriers.txt
map_width=${#map_symbols[0]}
map_height=${#map_symbols[@]}
map_offset_x=$(( (screen_width - map_width) / 2 + 1))
map_offset_y=$(( (screen_height - map_height) / 2 + 1))

declare -A map_triggers=()
while IFS=@ read coords message; do
    map_triggers["$coords"]="$message"
done < map_data/map_triggers.txt

screen_has_changed() {
    local current_screen_width=$(tput cols)
    (( current_screen_width == screen_width )) || return 0
    local current_screen_height=$(tput lines)
    (( current_screen_height == screen_height )) || return 0
    return 1
}


ensure_dimensions() {
    local -a errors
    if screen_has_changed; then    

        while 
            set_screen_size
            create_blank
            map_offset_x=$(( (screen_width - map_width) / 2 + 1))
            map_offset_y=$(( (screen_height - map_height) / 2 + 1))
            errors=()
            if (( screen_width < map_width )); then
                errors+=("Screen too narrow for map")
            fi 
            if (( screen_height < map_height + 5 )); then
                errors+=("Screen too short for map")
            fi
            (( ${#errors[@]} ))
        do
            errors+=("Please resize the screen")
            errors+=("and press enter to continue")
            fill_screen "0;0;0"
            set_color "255;0;0"
            local y_offset=$(( screen_y_middle - (${#errors[@]} / 2)))
            for (( i=0; i<${#errors[@]}; i++ )); do
                local x_offset=$(( screen_x_middle - (${#errors[$i]} / 2 )))
                go_to $((y_offset + i)) $x_offset
                echo -ne "${errors[$i]}"
            done 
            read
        done 

        fill_screen "$default_rgb"
        draw_map
        draw_guy
        draw_interface
    fi 
}

# helper functions to read the arrays
access_array() { local -n array="$1"; echo "${array["$2"]:$3:1}";}
get_symbol_at() { 
    local symbol=$(access_array map_symbols "$1" "$2");
    [[ "$symbol" == '\' ]] && symbol='\\'
    echo "$symbol"
}
get_color_at() { access_array map_colors "$1" "$2";}
get_bg_color_at() { access_array map_bg_colors "$1" "$2";}
get_barrier_at() { access_array map_barriers "$1" "$2";}

convert_color() {
    local letter="$1"
    case "$letter" in
        (R) echo "255;0;0" ;;
        (r) echo "128;0;0" ;;
        (G) echo "0;255;0" ;;
        (g) echo "0;128;0" ;;
        (B) echo "0;0;255" ;;
        (b) echo "0;0;128" ;;
        (Y) echo "255;255;0" ;;
        (y) echo "128;128;0" ;;
        (W) echo "255;255;255" ;;
        (O) echo "111;78;55" ;;
    esac 
}

map_lines=()
load_map() {
    local y x map_line symbol color bg_color
    for ((y=0; y<map_height; y++)); do
        map_line=""
        for (( x=0; x<map_width; x++)); do
            color=$(convert_color $(get_color_at "$y" "$x"))
            bg_color=$(convert_color $(get_bg_color_at "$y" "$x"))
            symbol=$(get_symbol_at "$y" "$x")
            map_line+="\e[48;2;${bg_color}m\e[38;2;${color}m$symbol"
        done
        map_lines+=("$map_line")
    done
}
load_map 

draw_map() {
    for (( y=0; y<map_height;y++ )); do
        go_to $(( map_offset_y + y )) $map_offset_x
        echo -ne "${map_lines[$y]}"
    done
}
fill_screen "$default_rgb"
draw_map

guy_y=10
guy_x=14
draw_guy() {
    # go to position
    go_to "$(( map_offset_y + guy_y))" "$((map_offset_x + guy_x))"

    # set the background color from the map
    bg_color=$(convert_color $(get_bg_color_at "$guy_y" "$guy_x"))
    set_bg_color "$bg_color"

    # set the color of the guy
    set_color "$guy_color"


    # draw the guy
    echo -n "$guy_symbol"


    if $guy_has_hat; then
        # go to position of hat
        go_to "$(( map_offset_y + guy_y - 1))" "$((map_offset_x + guy_x))"

        # set the background color from the map one cell above the guy
        bg_color=$(convert_color $(get_bg_color_at "$((guy_y - 1))" "$guy_x"))
        set_bg_color "$bg_color"

        # set the color of the hat
        set_color "$guy_hat_color"


        # draw the guy
        echo -n "$guy_hat"
    fi

}

erase_guy() {
    # set the background color from the map
    bg_color=$(convert_color $(get_bg_color_at "$guy_y" "$guy_x"))
    set_bg_color "$bg_color"

    # set the color of the symbol
    color=$(convert_color $(get_color_at "$guy_y" "$guy_x"))
    set_color "$color"

    # go to position
    go_to "$(( map_offset_y + guy_y))" "$((map_offset_x + guy_x))"

    # draw the symbol
    symbol=$(get_symbol_at "$guy_y" "$guy_x")
    echo -n "$symbol"

    if $guy_has_hat; then
        # go to position
        go_to "$(( map_offset_y + guy_y -1 ))" "$((map_offset_x + guy_x))"

        # set the background color from the map
        bg_color=$(convert_color $(get_bg_color_at "$((guy_y - 1))" "$guy_x"))
        set_bg_color "$bg_color"

        # set the color of the symbol
        color=$(convert_color $(get_color_at "$((guy_y - 1))" "$guy_x"))
        set_color "$color"

        # draw the symbol
        symbol=$(get_symbol_at "$((guy_y - 1))" "$guy_x")
        echo -n "$symbol"
    fi
}

guy_can_go_to() {
    local y="$1"
    local x="$2"
    local barrier=$(get_barrier_at "$y" "$x" )
    if [[ "$barrier" == "b" ]]; then
        return 1
    else
        return 0
    fi
}

move_guy() {
    local y="$1"
    local x="$2"
    if guy_can_go_to "$y" "$x"; then
        erase_guy
        guy_y="$y"
        guy_x="$x"
        draw_guy
    fi
}
move_guy_up() { move_guy "$((guy_y - 1))" "$guy_x";}
move_guy_down() { move_guy "$(( guy_y + 1))" "$guy_x";}
move_guy_left() { move_guy "$guy_y" "$(( guy_x - 1))";}
move_guy_right() { move_guy "$guy_y" "$((guy_x + 1))";}

compose_map_width_line() {
    local text="$1"
    local i 
    local left_padding=$(( (map_width - ${#text}) / 2 ))
    local right_padding=$(( map_width - ${#text} - left_padding ))

    for (( i=0; i<left_padding; i++)); do
        text=" $text"
    done

    for (( i=0; i<right_padding; i++)); do
        text="$text "
    done
    echo "$text"
}

check_triggers() {
    local text i 
    local -a lines=()
    local counter=0

    blank_map_width_line=$(compose_map_width_line "")
    set_bg_color "$default_rgb"
    
    for i in {0..2}; do
        go_to $((map_offset_y + map_height + i )) $map_offset_x
        echo -n "$blank_map_width_line"
    done 
    if [[ "${map_triggers["$guy_y:$guy_x"]}" ]]; then
        text="${map_triggers["$guy_y:$guy_x"]}"
        for (( i=0; i<${#text}; i++ )); do
            if [[ "${text:$i:1}" == "|" ]]; then    
                counter=$(( counter + 1 ))
            else
                lines[$counter]+="${text:$i:1}"
            fi
        done

        # now we have an array of lines to be drawn just below the map
        for (( i=0; i<${#lines[@]}; i++ )); do
            text=$(compose_map_width_line "${lines[$i]}")
            go_to $((map_offset_y + map_height + i )) $map_offset_x
            set_bg_color "$black_rgb"
            set_color "255;255;255"
            echo -n "$text"
        done 
    fi 
}



draw_guy


draw_interface() {
    set_bg_color "$black_rgb"
    set_color "255;255;255"
    go_to $((map_offset_y - 2 )) $map_offset_x
    echo -n "$(compose_map_width_line "AWSD to Move")"
    go_to $((map_offset_y - 1 )) $map_offset_x
    echo -n "$(compose_map_width_line "Q to Quit")"
}
draw_interface

# force the ensure_dimensions check
screen_width=0
screen_height=0
while
    ensure_dimensions
    check_triggers

    go_to 1 1
    set_bg_color "$default_rgb"
    set_color "$default_rgb"
    PS1= read -r -n1 input
do
    
    echo -ne "\e[1;1H    \e[1;1H"

    case "${input,,}" in
        (a) move_guy_left ;;
        (w) move_guy_up ;;
        (s) move_guy_down ;;
        (d) move_guy_right ;;
        (q) break ;;
        (e) 
            if $debugging_mode; then
                set_bg_color "$black_rgb"
                set_color "255;0;0"
                echo -ne "\e[1;${screen_x_middle}HY: $guy_y"
                echo -ne "\e[2;${screen_x_middle}HX: $guy_x"
            fi
        ;;
    esac
done 


go_to 1 1
echo -ne "\e[0m"