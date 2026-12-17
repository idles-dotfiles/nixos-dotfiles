function blackbg --description 'Run a command with the terminal background set to black, then restore it'
    if test (count $argv) -eq 0
        echo "usage: blackbg <command>   e.g. blackbg btop  or  blackbg 'htop -d 5'" >&2
        return 1
    end

    printf '\e]11;#000000\a'
    eval $argv
    set -l st $status
    printf '\e]111\a'
    return $st
end
