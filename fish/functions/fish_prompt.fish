set -g __fish_git_prompt_color_branch magenta

function fish_prompt
    set -l last_status $status
    # "$(…)" so an empty fish_git_prompt (outside a repo) doesn't blank the line
    echo "$(set_color blue)$(prompt_pwd)$(set_color normal)$(fish_git_prompt)"
    test $last_status -eq 0; and set_color green; or set_color red
    echo -n '❯ '
    set_color normal
end
