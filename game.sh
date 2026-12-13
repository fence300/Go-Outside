#!/bin/bash

dialog_base() {
    dialog \
    --colors \
    --backtitle "Go Outside v0.0.1" \
    "$@" 2>&1 >/dev/tty
}

dialog_wrapper() { DIALOGRC=game-rc  dialog_base "$@" ;}
dialog_error()   { DIALOGRC=error-rc dialog_base "$@" ;}

# error verbosity depends on difficulty level
error_message() {
    if [[ "$difficulty" == "easy" ]]; then 
        dialog_error --title "$1" --infobox "$2" 0 0
    elif [[ "$difficulty" == "medium" ]]; then 
        dialog_error --title "$1" --infobox "$3" 0 0
    elif [[ "$difficulty" == "hard" ]]; then
        dialog_error --title "$1" --infobox "$4" 0 0
    fi
}

main_menu() {
    local text
    text+="Difficulty: $difficulty\n"
    # put settings here 
    text+="\nWhat would you like to do?"
    local -a options=(
        difficulty off 
        customize off 
        settings off 
        play on
    )
    dialog_wrapper \
        --no-items \
        --title "Main Menu" \
        --cancel-label "Quit" \
        --radiolist "$text" 0 0 0 "${options[@]}"
}

run() {
    while choice=$(main_menu); do
        case "$choice" in 
            (difficulty) difficulty_menu ;;
            (customize) customize_menu ;;
            (settings) settings_menu ;;
            (play)
                if check_settings; then 
                    if $guy_has_hat; then
                        bash end-credits.sh \
                            --guy-color "$guy_color_red;$guy_color_grn;$guy_color_blu" \
                            --guy-symbol "$guy_symbol" \
                            --guy-hat "$guy_hat" \
                            --guy-hat-color "$guy_hat_color_red;$guy_hat_color_grn;$guy_hat_color_blu"
                    else
                        bash end-credits.sh \
                            --guy-symbol "$guy_symbol" \
                            --guy-color "$guy_color_red;$guy_color_grn;$guy_color_blu"
                    fi
                fi
            ;;
        esac
    done 

    echo -ne "\e[$(tput lines);1H\e[0m"
}

difficulty="easy"
difficulty_menu() {
    local text="Changing the difficulty will reset your settings\n\n"
    text+="Would you like to continue?"
    if ! dialog_wrapper --title "Difficulty" --yesno "$text" 0 0 ; then
        return
    fi
    
    text="Select your difficulty level"
    local -a options=()
    local each
    for each in easy medium hard; do
        if [[ "$difficulty" == "$each" ]]; then
            options+=("$each" on)
        else 
            options+=("$each" off)
        fi
    done 
    if new_difficulty=$( 
        dialog_wrapper \
            --title "Difficulty" \
            --no-items \
            --cancel-label "Back" \
            --radiolist "$text" 0 0 0 ${options[@]}
    ); then
        if [[ "$new_difficulty" ]]; then
            difficulty="$new_difficulty"
            randomize_settings
            your_settings="$initial_settings"
        fi
    fi 
}

guy_symbol="0"
guy_color_red="255"
guy_color_grn="0"
guy_color_blu="255"
guy_has_hat=false
guy_hat="_"
guy_hat_color_red="255"
guy_hat_color_grn="0"
guy_hat_color_blu="0"
customize_menu() {
    local text choice
    local -a options
    while
        options=(
            symbol on
            red off
            green off
            blue off
        )
        text="Symbol:  $guy_symbol\n"
        text+="Red:   $( printf '%3d' "$guy_color_red")\n"
        text+="Green: $( printf '%3d' "$guy_color_grn")\n"
        text+="Blue:  $( printf '%3d' "$guy_color_blu")\n"
        if $guy_has_hat; then
            text+="\n"
            text+="Hat:     $guy_hat\n"
            text+="Red:   $(printf '%3d' "$guy_hat_color_red")\n"
            text+="Green: $(printf '%3d' "$guy_hat_color_grn")\n"
            text+="Blue:  $(printf '%3d' "$guy_hat_color_blu")\n"
            options+=(
                hat_symbol off
                hat_red off
                hat_green off
                hat_blue off
                remove_hat off
            )
        else
            options+=( add_hat off)
        fi
        options+=(preview off)

        text+="\nWhat would you like to change?"

        choice=$(
            dialog_wrapper \
                --title "Character Customizer" \
                --no-items \
                --cancel-label "Back" \
                --radiolist "$text" 0 0 0 "${options[@]}"
        )
    do
        case "$choice" in
            (symbol) customize_symbol guy_symbol "Customize Character"  ;;
            (red) customize_color guy_color_red "Character Red" ;;
            (green) customize_color guy_color_grn "Character Green" ;;
            (blue) customize_color guy_color_blu "Character Blue" ;;
            (hat_symbol) customize_symbol guy_hat "Customize Hat" ;;
            (hat_red) customize_color guy_hat_color_red "Hat Red" ;;
            (hat_green) customize_color guy_hat_color_grn "Hat Green" ;;
            (hat_blue) customize_color guy_hat_color_blu "Hat Blue" ;;
            (add_hat) guy_has_hat=true ;;
            (remove_hat) guy_has_hat=false ;;
            (preview) 
                local blank_line=""
                for (( i=0; i < $(tput cols); i++ )); do blank_line+=" "; done
                local blank_screen=""
                for (( i=0; i < $(tput lines); i++ )); do blank_screen+="\n$blank_line"; done
                blank_screen=${blank_screen:2}
                echo -ne "\e[1;1\e[48;2;0;0;0m$blank_screen"
                echo -ne "\e[$(( $(tput lines) / 2 ));$(( $(tput cols) / 2 ))H"
                echo -ne "\e[38;2;${guy_color_red};${guy_color_grn};${guy_color_blu}m"
                echo -ne "$guy_symbol"
                if $guy_has_hat; then
                    echo -ne "\e[$(( ($(tput lines) / 2) - 1 ));$(( $(tput cols) / 2 ))H"
                    echo -ne "\e[38;2;${guy_hat_color_red};${guy_hat_color_grn};${guy_hat_color_blu}m"
                    echo -ne "$guy_hat"
                fi
                echo -ne "\e[$(tput lines);1H\e[0mPress enter to continue"
                read
            ;;
        esac
    done 
}

customize_color() {
    local -n name_ref_var="$1"
    name_ref_var=$(
        dialog_wrapper \
        --title "$2" \
        --no-cancel \
        --rangebox "use up and down (inverted?) arrows to adjust value" \
        0 0 0 255 "$name_ref_var"
    )
}

customize_symbol() {
    local -n name_ref_var="$1"
    name_ref_var=$(
        dialog_wrapper \
        --title "$2" \
        --max-input 1 \
        --no-cancel \
        --inputbox "enter one symbol:" 0 0 "$name_ref_var"
    )
}

placeholder() { echo "Placeholder for $choice"; read; }

# to do - add more settings
initial_settings='{"prot": 0, "conectoin": { "length":0, "security":0}}'
your_settings="$initial_settings"

correct_settings='{}'
randomize_settings() {
    randomize_prot
    randomize_conectoin
}
randomize_prot() {
    local prot=$(( (RANDOM % 10) + 1))
    correct_settings=$(echo "$correct_settings" | jq --arg p $prot '.|= {prot:$p}')
}
randomize_conectoin() {
    local min_l=$((RANDOM % 16))
    local max_l=$((min_l + (RANDOM % 8) + 8 ))
    local min_s=$((RANDOM % 4 + 1))

    local con=$(
        echo '{}' | jq -c \
            --arg min_l "$min_l" \
            --arg max_l "$max_l" \
            --arg s "$min_s" \
            '.|={"length":{"min":$min_l,"max":$max_l},"security":$s}'
    )
    correct_settings=$(echo "$correct_settings" | jq --argjson c "$con" '.|={"conectoin":$c}')
}
randomize_settings

check_settings() {
    check_prot || return 1
    check_conectoin || return 1 

    # to do - add checks for more settings 
    return 0
}

check_prot() {
    local your_prot=$(echo "$your_settings" | jq -r '.prot')
    local correct_prot=$(echo "$correct_settings" | jq -r '.prot')

    if (( your_prot == correct_prot )); then
        return 0
    elif (( your_prot < correct_prot )); then
        md5sum_error=$(echo "Prot Value too low" | md5sum | awk '{print $1}')
        error_message "Prot Setting" "Prot Value too low" "\Z1Prot\Z0" "$md5sum_error"
    elif (( your_prot > correct_prot )); then
        md5sum_error=$(echo "Prot Value too high" | md5sum | awk '{print $1}')
        error_message "Prot Setting" "Prot Value too high" "\Z4Prot\Z0" "$md5sum_error"
    fi 
    read
    return 1
}

check_conectoin() {
    local your_con_len=$( echo "$your_settings" | jq -r '.conectoin.length')
    local your_con_sec=$( echo "$your_settings" | jq -r '.conectoin.security')
    local min_l=$(echo "$correct_settings" | jq -r '.conectoin.length.min')
    local max_l=$(echo "$correct_settings" | jq -r '.conectoin.length.max')
    local min_s=$(echo "$correct_settings" | jq -r '.conectoin.security')

    if (( your_con_len < min_l )); then
        error_message "Conectoin Length" "too small!" "\Z1Conectoin\Z0" "conectoin"
        read 
        return 1
    elif (( your_con_len > max_l )); then
        error_message "Conectoin Length" "too big!" "\Z4Conectoin\Z0" "conectoin"
        read
        return 1
    elif (( your_con_sec < min_s )); then
        # con is not secure enough
        error_message "Conectoin Security" "conectoin is insecure" "\Z3Conectoin\Z0" "conectoin"
        read
        return 1 
    fi 

    return 0
}

settings_menu() {
    local text prot choice
    local -a options=(prot on conectoin off)
    while 
        text="Select a setting to change:\n"
        prot=$(echo $your_settings | jq -r '.prot')
        text+="Prot: $prot"
        choice=$(
            dialog_wrapper \
                --title "Settings" \
                --no-items \
                --cancel-label "Back" \
                --radiolist "$text" 0 0 0 "${options[@]}"
        )
    do
        case "$choice" in
            (prot)
                if new_prot=$(
                    dialog_wrapper \
                        --title "Prot" \
                        --no-cancel \
                        --rangebox "use arrow keys (inverted?)" 0 0 0 10 "$prot"
                ); 
                then
                    your_settings=$(echo "$your_settings" | jq --arg p "$new_prot" '. |= {prot:$p}' )
                fi
            ;;
            (conectoin) conectoin_settings_menu ;;
        esac
    done
}

conectoin_settings_menu() {
    local choice
    local text
    local -a options=(
        compliment on 
        stretch off 
        squish off 
    )
    while 
        text="Length: $( echo "$your_settings" | jq -r '.conectoin.length')\n"
        text+="Security: $(echo "$your_settings" | jq -r '.conectoin.security')\n"
        text+="\nwhat would you like to do to the conectoin?"

        choice=$(
            dialog_wrapper \
                --title "Conectoin" \
                --no-items \
                --cancel-label "Back" \
                --radiolist "$text"  0 0 0 "${options[@]}" 
        )
    do
        case "$choice" in
            (compliment)
                dialog_wrapper --title "Conectoin" --inputbox "compliment:" 0 0 >/dev/null 
                your_settings=$(echo "$your_settings" | jq -r '.conectoin.security |= . + 1')
            ;;
            (stretch) 
                your_settings=$(echo "$your_settings" | jq -r '.conectoin.length |= . + 1')
            ;;
            (squish)
                your_settings=$(echo "$your_settings" | jq -r '.conectoin.length |= . - 1')
            ;;
        esac
    done 
}

run