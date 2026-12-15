# hfget: find a model on Hugging Face and download it.
# Install: save as ~/.config/fish/functions/hfget.fish   Needs: curl, jq

function __hfget_size --description 'Bytes to readable size'
    if test $argv[1] -ge 1073741824
        echo (math -s2 "$argv[1] / 1073741824") GB
    else if test $argv[1] -ge 1048576
        echo (math -s1 "$argv[1] / 1048576") MB
    else
        echo (math "ceil($argv[1] / 1024)") KB
    end
end

function __hfget_bytes --description 'Size of a file, or 0 if missing'
    if test -f "$argv[1]"
        wc -c <"$argv[1]" | string trim
    else
        echo 0
    end
end

function __hfget_error
    set_color red >&2
    echo "Error: $argv" >&2
    set_color normal >&2
end

# The token goes to curl through stdin so it doesn't show up in the process list.
function __hfget_curl --description 'curl TOKEN ARGS...'
    if test -n "$argv[1]"
        printf 'header = "Authorization: Bearer %s"\n' $argv[1] | command curl --config - $argv[2..]
    else
        command curl $argv[2..]
    end
end

# Prints the chosen numbers. Returns 1 if the user quits.
function __hfget_choose --description 'PROMPT MAX [multiple]'
    while true
        read --local --prompt-str "$argv[1] " answer
        or return 1
        set answer (string trim -- "$answer")
        test "$answer" = q; and return 1
        if test "$argv[3]" = multiple -a "$answer" = a
            seq $argv[2]
            return 0
        end
        set -l picks (string match --all --regex '[^,\s]+' -- "$answer")
        set -l ok 1
        test (count $picks) -gt 0; or set ok 0
        test "$argv[3]" != multiple -a (count $picks) -gt 1; and set ok 0
        for pick in $picks
            if not string match --quiet --regex '^\d{1,4}$' -- $pick
                set ok 0
            else if test $pick -lt 1 -o $pick -gt $argv[2]
                set ok 0
            end
        end
        if test $ok = 1
            printf '%s\n' $picks | sort -nu
            return 0
        end
        echo "Please enter a number from 1 to $argv[2]." >&2
    end
end

function __hfget_run
    set -l tmp $argv[1]
    set -e argv[1]
    argparse --name=hfget h/help 'd/dest=' 'i/include=+' f/first a/all 'l/limit=!_validate_int --min 1 --max 100' 'r/revision=' 't/token=' -- $argv
    or return 2

    if set -q _flag_help
        echo 'Usage: hfget [options] SEARCH WORDS | OWNER/MODEL | LINK

  -d, --dest DIR        Folder to save into (default: your Downloads folder)
  -i, --include GLOB    Only download matching files; can be repeated
  -f, --first           Take the most-downloaded match without asking
  -a, --all             Every file, including duplicate formats and GGUF versions
  -l, --limit N         Search results to show (default: 10)
  -r, --revision REV    Branch, tag or commit (default: main)
  -t, --token TOKEN     Access token (default: $HF_TOKEN)

Run the same command again to resume an interrupted download.'
        return 0
    end

    for tool in curl jq
        if not command -q $tool
            __hfget_error "$tool is required. Install it with your package manager."
            return 1
        end
    end

    set -l endpoint https://huggingface.co
    test -n "$HF_ENDPOINT"; and set endpoint (string trim --right --chars=/ -- $HF_ENDPOINT)
    set -l token "$HF_TOKEN"
    set -q _flag_token; and set token $_flag_token
    set -l limit 10
    set -q _flag_limit; and set limit $_flag_limit
    set -l revision main
    set -q _flag_revision; and set revision $_flag_revision

    set -l dest ~/Downloads
    if set -q _flag_dest
        set dest $_flag_dest
    else if command -q xdg-user-dir
        set -l xdg (xdg-user-dir DOWNLOAD)
        test -n "$xdg" -a "$xdg" != "$HOME"; and set dest $xdg
    end

    set -l query (string trim -- "$argv")
    if test -z "$query"
        read --prompt-str 'Model to find (search words, owner/name, or link): ' query
        or return 1
        test -n "$query"; or return 1
    end
    set query (string replace --regex '^https?://(www\.)?(huggingface\.co|hf\.co)/' '' -- $query)

    # An exact ID or link goes straight to that model; anything else is a search.
    set -l get --silent --show-error --location --max-time 60 --write-out '%{http_code}'
    set -l rev (string escape --style=url -- $revision | string replace --all / %2F)
    set -l info $tmp/info.json
    set -l found 0
    set -l exact (string match --regex '^([\w.-]+/[\w.-]+)(?:/(?:tree|blob|resolve)/.*)?/?(?:[?#].*)?$' -- $query)
    if test (count $exact) -ge 2
        set query $exact[2]
        set -l code (__hfget_curl "$token" $get --output $info "$endpoint/api/models/$query/revision/$rev")
        if test "$code" = 200
            set found 1
        else
            echo "Couldn't open '$query' directly; searching instead."
        end
    end

    if test $found = 0
        set -l code (__hfget_curl "$token" $get --output $tmp/search.json --get \
            --data-urlencode "search=$query" --data sort=downloads --data direction=-1 --data limit=$limit \
            "$endpoint/api/models")
        if test "$code" != 200
            __hfget_error "Search failed (HTTP $code)."
            return 1
        end
        set -l ids (jq -r '.[].id' $tmp/search.json)
        if test (count $ids) -eq 0
            __hfget_error "No models found for '$query'. Try fewer or different words."
            return 1
        end
        set -l pick 1
        if not set -q _flag_first; and test (count $ids) -gt 1
            echo
            echo "Most-downloaded matches for '$query':"
            echo
            jq -r 'to_entries[] | "\(.key + 1). \(.value.id)  (\(.value.downloads // 0) downloads) \(.value.pipeline_tag // "")"' $tmp/search.json
            echo
            set pick (__hfget_choose "Which model? (1-"(count $ids)", q to quit)" (count $ids))
            or return 1
        end
        set query $ids[$pick]
        set code (__hfget_curl "$token" $get --output $info "$endpoint/api/models/$query/revision/$rev")
        if test "$code" != 200
            __hfget_error "Couldn't open $query at revision '$revision' (HTTP $code)."
            return 1
        end
    end

    set -l id (jq -r .id $info)
    set -l sha (jq -r .sha $info)
    if not string match --quiet --regex '^[\w.-]+(/[\w.-]+)?$' -- $id; or string match --quiet --regex '(^|/)\.+(/|$)' -- $id
        __hfget_error "Unexpected model ID: $id"
        return 1
    end

    # List the files. Large repositories are split into pages.
    set -l url "$endpoint/api/models/$id/tree/$sha?recursive=true"
    echo -n >$tmp/files.ndjson
    while test -n "$url"
        set -l code (__hfget_curl "$token" $get --output $tmp/page.json --dump-header $tmp/headers $url)
        if test "$code" != 200
            __hfget_error "Couldn't list the files in $id (HTTP $code)."
            return 1
        end
        jq -c '.[] | select(.type == "file") | {path, size, sha: (.lfs.oid // ""),
            group: (.path | sub("-[0-9]{5}-of-[0-9]{5}(?=\\\\.gguf$)"; ""))}' $tmp/page.json >>$tmp/files.ndjson
        or return 1
        set url (string match --regex --groups-only '(?i)^link:.*<([^>]+)>;\s*rel="next"' <$tmp/headers)
        if test -n "$url"; and not string match --quiet -- "$endpoint/*" $url
            __hfget_error 'Unexpected link in the Hugging Face response.'
            return 1
        end
    end

    # Choose which files to download. `keep` holds their paths.
    set -l paths (jq -r .path $tmp/files.ndjson)
    set -l groups (jq -r 'select(.path | endswith(".gguf")) | .group' $tmp/files.ndjson | sort -u)
    set -l keep
    if set -q _flag_include
        for path in $paths
            for pattern in (string split , -- $_flag_include)
                if string match --quiet --ignore-case -- $pattern $path
                    set -a keep $path
                    break
                end
            end
        end
        if test (count $keep) -eq 0
            __hfget_error "No files match $_flag_include. Files in this model include:"
            printf '  %s\n' $paths | head -n 25 >&2
            return 1
        end
    else if set -q _flag_all
        set keep $paths
    else if test (count $groups) -gt 1
        # GGUF repositories hold many versions of the same model; you normally want one.
        echo
        echo 'This model comes in several GGUF versions (smaller = faster, lower quality):'
        echo
        for i in (seq (count $groups))
            set -l size (jq -s --arg g $groups[$i] 'map(select(.group == $g).size) | add' $tmp/files.ndjson)
            printf '%3d. %10s  %s\n' $i (__hfget_size $size) $groups[$i]
        end
        echo
        set -l picks (__hfget_choose 'Which version? (number, several like 1,3, a for all, q to quit)' (count $groups) multiple)
        or return 1
        for pick in $picks
            set -a keep (jq -r --arg g $groups[$pick] 'select(.group == $g) | .path' $tmp/files.ndjson)
        end
    else
        set keep $paths
        # Many repositories store the same weights in several formats. Keep safetensors.
        if string match --quiet --regex '^model[^/]*\.safetensors$' -- $paths
            set -l duplicate '^(?:pytorch_model[^/]*\.bin|tf_model[^/]*\.h5|flax_model[^/]*\.msgpack|rust_model\.ot)$'
            set -l skipped (string match --entire --regex $duplicate -- $paths)
            if test (count $skipped) -gt 0
                echo "Skipping duplicate weight formats (use --all to keep them): $skipped"
                set keep (string match --invert --regex $duplicate -- $paths)
            end
        end
    end
    if test (count $keep) -eq 0
        __hfget_error "$id has no files."
        return 1
    end

    command mkdir -p -- "$dest/$id"
    or return 1
    set -l root (path resolve -- "$dest/$id")

    # Work out what is still needed before starting.
    set -l todo
    set -l needed 0
    set -l total 0
    for path in $keep
        if string match --quiet --regex '(^|/)\.\.?(/|$)|^/' -- $path
            __hfget_error "Unsafe file path in this model: $path"
            return 1
        end
        set -l size (jq -r --arg p $path 'select(.path == $p) | .size' $tmp/files.ndjson)
        set total (math "$total + $size")
        test -f "$root/$path"; and test (__hfget_bytes "$root/$path") = $size; and continue
        set needed (math "$needed + max(0, $size - "(__hfget_bytes "$root/$path.part")")")
        set -a todo $path
    end

    echo
    echo "Model:    $id"
    echo "Files:    "(count $keep)" ("(__hfget_size $total)"), "(math (count $keep) - (count $todo))" already downloaded"
    echo "Saving to $root"
    echo

    set -l free (command df -Pk -- $root | string match --regex --groups-only '\s(\d+)\s+\d+%')[1]
    if test -n "$free"; and test (math "ceil($needed / 1024)") -gt $free
        __hfget_error "Not enough disk space: "(__hfget_size $needed)" needed, "(__hfget_size (math "$free * 1024"))" free. Choose another folder with --dest."
        return 1
    end

    set -l n 0
    for path in $todo
        set n (math $n + 1)
        set -l size (jq -r --arg p $path 'select(.path == $p) | .size' $tmp/files.ndjson)
        set -l want (jq -r --arg p $path 'select(.path == $p) | .sha' $tmp/files.ndjson)
        set -l escaped (jq -rn --arg p $path '$p | split("/") | map(@uri) | join("/")')
        set -l target "$root/$path"
        set -l part "$target.part"
        echo "[$n/"(count $todo)"] $path ("(__hfget_size $size)")"
        command mkdir -p -- (path dirname -- $target)
        or return 1

        set -l failures 0
        while true
            set -l have (__hfget_bytes $part)
            if test $have -gt $size
                command rm -f -- $part
                set have 0
            end
            test $size = 0; and echo -n >$part
            test $have = $size; and break

            set -l code (__hfget_curl "$token" --location --fail --globoff --progress-bar \
                --connect-timeout 30 --speed-limit 1 --speed-time 60 --continue-at - \
                --output $part --write-out '%{http_code}' "$endpoint/$id/resolve/$sha/$escaped")
            switch "$code"
                case 401 403
                    __hfget_error "Access to $id was refused. If it is gated, accept its terms at $endpoint/$id, create a Read token at $endpoint/settings/tokens, then run: set -x HF_TOKEN hf_..."
                    return 1
                case 404
                    __hfget_error "Hugging Face no longer has $path."
                    return 1
            end

            set -l now (__hfget_bytes $part)
            test $now = $size; and break
            test $now -gt $have; and set failures 0 # still making progress
            set failures (math $failures + 1)
            if test $failures -ge 5
                __hfget_error "Download of $path kept failing. Run the same command again to resume."
                return 1
            end
            echo "  Interrupted at "(__hfget_size $now)"; resuming..."
            sleep (math "2 ^ $failures")
        end

        if test -n "$want"
            set -l got
            if command -q sha256sum
                set got (command sha256sum <$part | string sub --length 64)
            else
                set got (command shasum -a 256 <$part | string sub --length 64)
            end
            if test "$got" != "$want"
                command rm -f -- $part
                __hfget_error "$path was corrupted in transit and has been removed. Run the same command again."
                return 1
            end
        end
        command mv -f -- $part $target
        or return 1
    end

    echo
    set_color green
    echo "Done: $root"
    set_color normal
end

function hfget --description 'Find a Hugging Face model and download it'
    set -l tmp (command mktemp -d)
    or return 1
    __hfget_run $tmp $argv
    set -l result $status
    command rm -rf -- $tmp
    return $result
end
