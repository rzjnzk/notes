#!/bin/sh
#
# NAME
#     render-md.sh - POSIX Markdown stripping, table alignment, and highlighting
#
# SYNOPSIS
#     \. "/path/to/scripts/utils/render-md.sh"
#
# DESCRIPTION
#     Strips authorship blocks, HTML comments, and optional single-note titles;
#     renders GitHub Flavored Markdown tables aligned for stdout without
#     modifying source files, using a zero-subprocess fast path for tables that
#     are already column-aligned; renders terminal Markdown styling matching
#     the repository's heading colour hierarchy using `tput`; and progressively
#     delegates fenced code blocks to installed syntax highlighters when
#     available.
#
# OPTIONS
#     None. Source this file after `scripts/utils/term.sh`.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `sed`.
#     - `scripts/utils/term.sh`.
#     - Optional syntax highlighters (`bat`, `batcat`, `pygmentize`,
#       `highlight`, or `chroma`) for fenced code blocks.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Uses ASCII unit separator (`\037`) as the `sed` delimiter so `tput`
#     escape sequences containing `/` or `&` never corrupt substitutions.

# BEGIN Syntax highlighter discovery and installation helpers.

# Print the first available syntax highlighter command name, or empty string.
_lib_md__detect_highlighter()
(
    for \
        _tool in bat batcat pygmentize highlight chroma
    do
        if
            command -v "${_tool}" > /dev/null 2>&1
        then
            printf "%s\n" "${_tool}"

            exit 0
        fi
    done

    exit 0
)

# Print a sorted unique list of code-fence languages used under a `src` dir.
_lib_md__collect_repo_langs()
(
    _src_dir="${1}"

    if
        ! test -d "${_src_dir}"
    then
        exit 0
    fi

    find "${_src_dir}" -type f -name "*.md" \
    | while
        IFS="" read -r _md_file
    do
        sed -n "s/^[ ]*\`\`\`[ ]*\([A-Za-z0-9_+-][A-Za-z0-9_+-]*\).*/\1/p" -- "${_md_file}"
    done \
    | sort -u
)

# Highlight a code file with the detected highlighter, or print dimmed fallback.
_lib_md__highlight_code_file()
(
    _code_file="${1}"
    _lang="${2}"
    _highlighter="${3}"
    _style_mode="${4}"

    if
        test "${_style_mode}" = "full" \
        && test "${_lib_term__is_use_color}" = "true" \
        && test -n "${_highlighter}" \
        && test -n "${_lang}"
    then
        if
            test "${_highlighter}" = "bat" \
            || test "${_highlighter}" = "batcat"
        then
            if
                "${_highlighter}" --style=plain --color=always --paging=never --language="${_lang}" -- "${_code_file}" 2> /dev/null
            then
                exit 0
            fi
        elif
            test "${_highlighter}" = "pygmentize"
        then
            if
                pygmentize -l "${_lang}" -f terminal256 -- "${_code_file}" 2> /dev/null
            then
                exit 0
            fi
        elif
            test "${_highlighter}" = "highlight"
        then
            if
                highlight -O xterm256 -S "${_lang}" -- "${_code_file}" 2> /dev/null
            then
                exit 0
            fi
        elif
            test "${_highlighter}" = "chroma"
        then
            if
                chroma --lexer="${_lang}" --formatter=terminal256 -- "${_code_file}" 2> /dev/null
            then
                exit 0
            fi
        fi
    fi

    # Built-in fallback when no external highlighter succeeds or mode is plain.
    while
        IFS="" read -r _code_line \
        || test -n "${_code_line}"
    do
        if
            test "${_style_mode}" = "full" \
            && test -n "${_lib_term__code_block}"
        then
            printf "%s%s%s\n" "${_lib_term__code_block}" "    ${_code_line}" "${_t_reset}"
        else
            printf "%s\n" "    ${_code_line}"
        fi
    done \
    < "${_code_file}"
)

# Interactively explain optional syntax-highlighting benefits and offer install.
_lib_md__offer_highlighter_install()
{
    _lib_md__src_dir="${1}"
    _lib_md__found="$(_lib_md__detect_highlighter)"

    if
        test -n "${_lib_md__found}"
    then
        printf "%s\n" "${_t_f_green}Highlighter detected:${_t_reset} \`${_lib_md__found}\` will highlight fenced code blocks."

        return 0
    fi

    _lib_md__langs=""

    for \
        _lib_md__lang_item in $(_lib_md__collect_repo_langs "${_lib_md__src_dir}")
    do
        if
            test -z "${_lib_md__langs}"
        then
            _lib_md__langs="${_lib_md__lang_item}"
        else
            _lib_md__langs="${_lib_md__langs}, ${_lib_md__lang_item}"
        fi
    done

    if
        test -z "${_lib_md__langs}"
    then
        _lib_md__langs="sh, js, sql"
    fi

    printf "%s\n" \
        "" \
        "${_t_bold}Optional dependency: code-block syntax highlighting${_t_reset}" \
        "Without an external highlighter, the reader works out of the box with:" \
        "${_indent}- heading hierarchy colours, bold, inline code, links, and aligned tables;" \
        "${_indent}- dimmed monochrome formatting for fenced code blocks." \
        "Installing \`bat\` adds syntax highlighting for fenced code blocks used in \`src/\` (${_lib_md__langs})."

    _lib_md__install_cmd=""

    if
        command -v apt-get > /dev/null 2>&1
    then
        _lib_md__install_cmd="sudo apt-get update && sudo apt-get install -y bat"
    elif
        command -v dnf > /dev/null 2>&1
    then
        _lib_md__install_cmd="sudo dnf install -y bat"
    elif
        command -v pacman > /dev/null 2>&1
    then
        _lib_md__install_cmd="sudo pacman -S --noconfirm bat"
    elif
        command -v apk > /dev/null 2>&1
    then
        _lib_md__install_cmd="sudo apk add bat"
    elif
        command -v zypper > /dev/null 2>&1
    then
        _lib_md__install_cmd="sudo zypper install -y bat"
    elif
        command -v brew > /dev/null 2>&1
    then
        _lib_md__install_cmd="brew install bat"
    fi

    if
        test -z "${_lib_md__install_cmd}"
    then
        _lib_term__print_hint "No supported package manager was detected. Install \`bat\`, \`pygmentize\`, \`highlight\`, or \`chroma\` manually if you want code-block syntax highlighting."

        return 0
    fi

    if
        ! test -t 0
    then
        _lib_term__print_hint "Run \`${_lib_md__install_cmd}\` to enable fenced code-block syntax highlighting."

        return 0
    fi

    printf "%s" "Install \`bat\` now with \`${_lib_md__install_cmd}\`? [y/N]: "
    IFS="" read -r _lib_md__ans || _lib_md__ans=""

    if
        test "${_lib_md__ans}" = "y" \
        || test "${_lib_md__ans}" = "Y" \
        || test "${_lib_md__ans}" = "yes" \
        || test "${_lib_md__ans}" = "YES"
    then
        if
            sh -c "${_lib_md__install_cmd}"
        then
            printf "%s\n" "${_t_f_green}Installed:${_t_reset} Code-block syntax highlighting is now enabled."
        else
            _lib_term__print_warn "Installation failed. Continuing with built-in Markdown highlighting."
        fi
    else
        printf "%s\n" "Skipped. Continuing with built-in Markdown highlighting."
    fi
}

# END Syntax highlighter discovery and installation helpers.

# BEGIN Metadata stripping and preprocessing.

# Strip authorship blocks, HTML comments, and optional top H1 title into stdout.
_lib_md__preprocess()
(
    _src_file="${1}"
    _is_keep_authorship="${2:-false}"
    _is_keep_comments="${3:-false}"
    _is_strip_title="${4:-false}"

    _is_in_fence="false"
    _is_in_authorship="false"
    _is_in_comment="false"
    _is_title_handled="false"
    _is_emitted_body="false"

    while
        IFS="" read -r _line \
        || test -n "${_line}"
    do
        _trimmed="$(printf "%s" "${_line}" | sed "s/^[ ]*//; s/[ ]*$//")"

        # Track fenced code blocks so comments or headings inside code stay intact.
        if
            test "${_trimmed#\`\`\`}" != "${_trimmed}" \
            || test "${_trimmed#\~\~\~}" != "${_trimmed}"
        then
            if
                test "${_is_in_fence}" = "true"
            then
                _is_in_fence="false"
            else
                _is_in_fence="true"
            fi

            _is_emitted_body="true"
            _is_title_handled="true"
            printf "%s\n" "${_line}"

            continue
        fi

        if
            test "${_is_in_fence}" = "true"
        then
            printf "%s\n" "${_line}"

            continue
        fi

        # Handle authorship block delimiters.
        if
            test "${_trimmed}" = "<!-- BEGIN authorship -->"
        then
            _is_in_authorship="true"

            if
                test "${_is_keep_authorship}" = "true" \
                && test "${_is_keep_comments}" = "true"
            then
                _is_emitted_body="true"
                printf "%s\n" "${_line}"
            fi

            continue
        fi

        if
            test "${_trimmed}" = "<!-- END authorship -->"
        then
            _is_in_authorship="false"

            if
                test "${_is_keep_authorship}" = "true" \
                && test "${_is_keep_comments}" = "true"
            then
                printf "%s\n" "${_line}"
            fi

            continue
        fi

        if
            test "${_is_in_authorship}" = "true" \
            && test "${_is_keep_authorship}" != "true"
        then
            continue
        fi

        # Handle HTML comments outside code fences when comments are stripped.
        if
            test "${_is_keep_comments}" != "true"
        then
            if
                test "${_is_in_comment}" = "true"
            then
                if
                    test "${_line#*-->}" != "${_line}"
                then
                    _is_in_comment="false"
                fi

                continue
            fi

            if
                test "${_trimmed#<!--}" != "${_trimmed}"
            then
                if
                    test "${_trimmed#*-->}" = "${_trimmed}"
                then
                    _is_in_comment="true"
                fi

                continue
            fi
        fi

        # Skip leading blank lines before visible body content starts.
        if
            test "${_is_emitted_body}" = "false" \
            && test -z "${_trimmed}"
        then
            continue
        fi

        # Strip the leading H1 heading when printing a single note by default.
        if
            test "${_is_title_handled}" = "false" \
            && test "${_is_strip_title}" = "true" \
            && test "${_line#\# }" != "${_line}"
        then
            _is_title_handled="true"

            continue
        fi

        _is_title_handled="true"
        _is_emitted_body="true"
        printf "%s\n" "${_line}"
    done \
    < "${_src_file}"
)

# END Metadata stripping and preprocessing.

# BEGIN Table alignment helpers.

# Check whether a line looks like a Markdown pipe-table separator row.
_lib_md__is_table_sep()
(
    _trimmed="$(printf "%s" "${1}" | sed "s/^[ ]*//; s/[ ]*$//; s/^|//; s/|$//")"

    if
        test -z "${_trimmed}"
    then
        exit 1
    fi

    _cleaned="$(printf "%s" "${_trimmed}" | sed "s/[:| -]//g")"

    if
        test -n "${_cleaned}"
    then
        exit 1
    fi

    if
        test "${_trimmed#*-}" = "${_trimmed}"
    then
        exit 1
    fi

    exit 0
)

# Render an aligned pipe table stored in a buffer file to stdout without
# modifying the source file on disk.
_lib_md__print_aligned_table()
(
    _tbl_file="${1}"
    _style_mode="${2}"
    _row_count="0"
    _is_valid_tbl="false"
    _is_prealigned="true"
    _ref_sig=""

    # Verify the second row is a separator row and test whether every row
    # already aligns its pipe delimiters at identical column offsets.
    while
        IFS="" read -r _rline \
        || test -n "${_rline}"
    do
        _row_count="$((_row_count + 1))"

        if
            test "${_row_count}" -eq 2
        then
            if
                _lib_md__is_table_sep "${_rline}"
            then
                _is_valid_tbl="true"
            else
                break
            fi
        fi

        if
            test "${_is_prealigned}" = "true"
        then
            _pipe_sig=""
            _scan="${_rline}"

            while
                test "${_scan#*|}" != "${_scan}"
            do
                _seg="${_scan%%|*}"
                _pipe_sig="${_pipe_sig}:${#_seg}"
                _scan="${_scan#*|}"
            done

            if
                test -z "${_ref_sig}"
            then
                _ref_sig="${_pipe_sig}"
            elif
                test "${_pipe_sig}" != "${_ref_sig}"
            then
                _is_prealigned="false"
            fi
        fi
    done \
    < "${_tbl_file}"

    if
        test "${_is_valid_tbl}" != "true"
    then
        while
            IFS="" read -r _rline \
            || test -n "${_rline}"
        do
            _lib_md__format_inline "${_rline}" "${_style_mode}"
        done \
        < "${_tbl_file}"

        exit 0
    fi

    # Fast path: stream already-aligned tables without recomputing column widths.
    if
        test "${_is_prealigned}" = "true" \
        && test "${_ref_sig#*:*:}" != "${_ref_sig}"
    then
        _ridx="0"

        while
            IFS="" read -r _rline \
            || test -n "${_rline}"
        do
            _ridx="$((_ridx + 1))"

            if
                test "${_ridx}" -eq 1 \
                && test "${_style_mode}" = "full" \
                && test -n "${_t_bold}"
            then
                printf "%s%s%s\n" "${_t_bold}" "${_rline}" "${_t_reset}"
            elif
                test "${_ridx}" -eq 2 \
                && test "${_style_mode}" = "full" \
                && test -n "${_t_dim}"
            then
                printf "%s%s%s\n" "${_t_dim}" "${_rline}" "${_t_reset}"
            else
                printf "%s\n" "${_rline}"
            fi
        done \
        < "${_tbl_file}"

        exit 0
    fi

    # Compute column widths across all rows except the separator row.
    _max_cols="0"
    _ridx="0"

    while
        IFS="" read -r _rline \
        || test -n "${_rline}"
    do
        _ridx="$((_ridx + 1))"

        if
            test "${_ridx}" -eq 2
        then
            continue
        fi

        _body="$(printf "%s" "${_rline}" | sed "s/^[ ]*|[ ]*//; s/[ ]*|[ ]*$//")"
        _col="0"
        _rem="${_body}"

        while
            :
        do
            _col="$((_col + 1))"

            if
                test "${_rem#*|}" != "${_rem}"
            then
                _cell="${_rem%%|*}"
                _rem="${_rem#*|}"
                _has_more="true"
            else
                _cell="${_rem}"
                _rem=""
                _has_more="false"
            fi

            _cell="$(printf "%s" "${_cell}" | sed "s/^[ ]*//; s/[ ]*$//")"
            _len="${#_cell}"

            _cur_w="0"
            eval "_cur_w=\"\${_col_w_${_col}:-0}\""

            if
                test "${_len}" -gt "${_cur_w}"
            then
                eval "_col_w_${_col}=\"${_len}\""
            fi

            if
                test "${_col}" -gt "${_max_cols}"
            then
                _max_cols="${_col}"
            fi

            if
                test "${_has_more}" = "false"
            then
                break
            fi
        done
    done \
    < "${_tbl_file}"

    # Ensure every column has a minimum width of 3 characters.
    _c="1"

    while
        test "${_c}" -le "${_max_cols}"
    do
        _cur_w="3"
        eval "_cur_w=\"\${_col_w_${_c}:-3}\""

        if
            test "${_cur_w}" -lt 3
        then
            eval "_col_w_${_c}=\"3\""
        fi

        _c="$((_c + 1))"
    done

    # Print each row padded to column widths.
    _ridx="0"

    while
        IFS="" read -r _rline \
        || test -n "${_rline}"
    do
        _ridx="$((_ridx + 1))"

        if
            test "${_ridx}" -eq 2
        then
            _out="|"
            _c="1"

            while
                test "${_c}" -le "${_max_cols}"
            do
                _w="3"
                eval "_w=\"\${_col_w_${_c}}\""
                _dashes=""
                _d="0"

                while
                    test "${_d}" -lt "${_w}"
                do
                    _dashes="${_dashes}-"
                    _d="$((_d + 1))"
                done

                _out="${_out} ${_dashes} |"
                _c="$((_c + 1))"
            done

            if
                test "${_style_mode}" = "full" \
                && test -n "${_t_dim}"
            then
                printf "%s%s%s\n" "${_t_dim}" "${_out}" "${_t_reset}"
            else
                printf "%s\n" "${_out}"
            fi

            continue
        fi

        _body="$(printf "%s" "${_rline}" | sed "s/^[ ]*|[ ]*//; s/[ ]*|[ ]*$//")"
        _rem="${_body}"
        _c="1"
        _out="|"

        while
            test "${_c}" -le "${_max_cols}"
        do
            if
                test "${_rem#*|}" != "${_rem}"
            then
                _cell="${_rem%%|*}"
                _rem="${_rem#*|}"
            else
                _cell="${_rem}"
                _rem=""
            fi

            _cell="$(printf "%s" "${_cell}" | sed "s/^[ ]*//; s/[ ]*$//")"
            eval "_w=\"\${_col_w_${_c}}\""
            _pad_len="$((_w - ${#_cell}))"
            _pad=""

            while
                test "${_pad_len}" -gt 0
            do
                _pad="${_pad} "
                _pad_len="$((_pad_len - 1))"
            done

            if
                test "${_ridx}" -eq 1 \
                && test "${_style_mode}" = "full" \
                && test -n "${_t_bold}"
            then
                _out="${_out} ${_t_bold}${_cell}${_t_reset}${_pad} |"
            else
                _out="${_out} ${_cell}${_pad} |"
            fi

            _c="$((_c + 1))"
        done

        printf "%s\n" "${_out}"
    done \
    < "${_tbl_file}"
)

# END Table alignment helpers.

# BEGIN Inline and document rendering.

# Escape `&` and `\` in `tput` sequences before embedding them in `sed` RHS.
_lib_md__sed_escape_rhs()
(
    printf "%s" "${1}" | sed "s/\\\\/\\\\\\\\/g; s/&/\\\\&/g"
)

# Style inline bold, code spans, and Markdown links for one prose line.
_lib_md__format_inline()
(
    _line="${1}"
    _style_mode="${2}"

    if
        test "${_style_mode}" != "full" \
        || test "${_lib_term__is_use_color}" != "true"
    then
        printf "%s\n" "${_line}"

        exit 0
    fi

    _sep="$(printf "\037")"
    _c_code="$(_lib_md__sed_escape_rhs "${_lib_term__code_inline}")"
    _c_bold="$(_lib_md__sed_escape_rhs "${_t_bold}")"
    _c_link="$(_lib_md__sed_escape_rhs "${_lib_term__link}")"
    _c_dim="$(_lib_md__sed_escape_rhs "${_t_dim}")"
    _c_rst="$(_lib_md__sed_escape_rhs "${_t_reset}")"

    printf "%s\n" "${_line}" \
    | sed \
        "
            s${_sep}\`\([^\`][^\`]*\)\`${_sep}${_c_code}\`\1\`${_c_rst}${_sep}g;
            s${_sep}\*\*\([^*][^*]*\)\*\*${_sep}${_c_bold}\1${_c_rst}${_sep}g;
            s${_sep}\[\([^\]][^\]*\)\](\([^)][^)]*\))${_sep}${_c_link}\1${_c_rst} ${_c_dim}(\2)${_c_rst}${_sep}g;
        "
)

# Render one Markdown note file to stdout with styling, tables, and code blocks.
_lib_md__render_file()
(
    _src_file="${1}"
    _tmpdir="${2}"
    _is_keep_authorship="${3:-false}"
    _is_keep_comments="${4:-false}"
    _is_strip_title="${5:-false}"
    _style_mode="${6:-full}"
    _highlighter="${7:-}"

    _pre_file="${_tmpdir}/pre.md"
    _code_file="${_tmpdir}/code.tmp"
    _tbl_file="${_tmpdir}/table.tmp"

    _lib_md__preprocess "${_src_file}" "${_is_keep_authorship}" "${_is_keep_comments}" "${_is_strip_title}" > "${_pre_file}"

    _is_in_fence="false"
    _fence_lang=""
    _is_in_table="false"
    : > "${_tbl_file}"

    while
        IFS="" read -r _line \
        || test -n "${_line}"
    do
        _trimmed="$(printf "%s" "${_line}" | sed "s/^[ ]*//; s/[ ]*$//")"

        # Handle fenced code blocks.
        if
            test "${_trimmed#\`\`\`}" != "${_trimmed}"
        then
            if
                test "${_is_in_table}" = "true"
            then
                _lib_md__print_aligned_table "${_tbl_file}" "${_style_mode}"
                : > "${_tbl_file}"
                _is_in_table="false"
            fi

            if
                test "${_is_in_fence}" = "false"
            then
                _is_in_fence="true"
                _fence_lang="$(printf "%s" "${_trimmed#\`\`\`}" | sed "s/^[ ]*//; s/[ ].*$//")"
                : > "${_code_file}"

                if
                    test "${_style_mode}" = "full" \
                    && test -n "${_t_dim}"
                then
                    if
                        test -n "${_fence_lang}"
                    then
                        printf "%s%s%s\n" "${_t_dim}" "─── ${_fence_lang} ───" "${_t_reset}"
                    else
                        printf "%s%s%s\n" "${_t_dim}" "──────────" "${_t_reset}"
                    fi
                fi
            else
                _is_in_fence="false"
                _lib_md__highlight_code_file "${_code_file}" "${_fence_lang}" "${_highlighter}" "${_style_mode}"

                if
                    test "${_style_mode}" = "full" \
                    && test -n "${_t_dim}"
                then
                    printf "%s%s%s\n" "${_t_dim}" "──────────" "${_t_reset}"
                fi

                _fence_lang=""
            fi

            continue
        fi

        if
            test "${_is_in_fence}" = "true"
        then
            printf "%s\n" "${_line}" >> "${_code_file}"

            continue
        fi

        # Buffer potential pipe-table rows.
        if
            test "${_trimmed#|}" != "${_trimmed}" \
            && test "${_trimmed%|}" != "${_trimmed}"
        then
            _is_in_table="true"
            printf "%s\n" "${_line}" >> "${_tbl_file}"

            continue
        fi

        if
            test "${_is_in_table}" = "true"
        then
            _lib_md__print_aligned_table "${_tbl_file}" "${_style_mode}"
            : > "${_tbl_file}"
            _is_in_table="false"
        fi

        # Render headings with the exact H1-H6 hierarchy colours.
        if
            test "${_line#\# }" != "${_line}"
        then
            if
                test "${_style_mode}" != "plain" \
                && test -n "${_lib_term__h1}"
            then
                printf "%s %s %s\n" "${_lib_term__h1}" "${_line}" "${_t_reset}"
            else
                printf "%s\n" "${_line}"
            fi

            continue
        elif
            test "${_line#\#\# }" != "${_line}"
        then
            if
                test "${_style_mode}" != "plain" \
                && test -n "${_lib_term__h2}"
            then
                printf "%s %s %s\n" "${_lib_term__h2}" "${_line}" "${_t_reset}"
            else
                printf "%s\n" "${_line}"
            fi

            continue
        elif
            test "${_line#\#\#\# }" != "${_line}"
        then
            if
                test "${_style_mode}" != "plain" \
                && test -n "${_lib_term__h3}"
            then
                printf "%s %s %s\n" "${_lib_term__h3}" "${_line}" "${_t_reset}"
            else
                printf "%s\n" "${_line}"
            fi

            continue
        elif
            test "${_line#\#\#\#\# }" != "${_line}"
        then
            if
                test "${_style_mode}" != "plain" \
                && test -n "${_lib_term__h4}"
            then
                printf "%s%s%s\n" "${_lib_term__h4}" "${_line}" "${_t_reset}"
            else
                printf "%s\n" "${_line}"
            fi

            continue
        elif
            test "${_line#\#\#\#\#\# }" != "${_line}"
        then
            if
                test "${_style_mode}" != "plain" \
                && test -n "${_lib_term__h5}"
            then
                printf "%s%s%s\n" "${_lib_term__h5}" "${_line}" "${_t_reset}"
            else
                printf "%s\n" "${_line}"
            fi

            continue
        elif
            test "${_line#\#\#\#\#\#\# }" != "${_line}"
        then
            if
                test "${_style_mode}" != "plain" \
                && test -n "${_lib_term__h6}"
            then
                printf "%s%s%s\n" "${_lib_term__h6}" "${_line}" "${_t_reset}"
            else
                printf "%s\n" "${_line}"
            fi

            continue
        fi

        # Style blockquotes and horizontal rules in full mode.
        if
            test "${_style_mode}" = "full" \
            && test "${_line#>}" != "${_line}" \
            && test -n "${_lib_term__quote}"
        then
            printf "%s%s%s\n" "${_lib_term__quote}" "${_line}" "${_t_reset}"

            continue
        fi

        if
            test "${_style_mode}" = "full" \
            && test "${_trimmed}" = "---" \
            && test -n "${_t_dim}"
        then
            printf "%s%s%s\n" "${_t_dim}" "────────────────────────────────────────" "${_t_reset}"

            continue
        fi

        _lib_md__format_inline "${_line}" "${_style_mode}"
    done \
    < "${_pre_file}"

    if
        test "${_is_in_table}" = "true"
    then
        _lib_md__print_aligned_table "${_tbl_file}" "${_style_mode}"
    fi

    if
        test "${_is_in_fence}" = "true"
    then
        _lib_md__highlight_code_file "${_code_file}" "${_fence_lang}" "${_highlighter}" "${_style_mode}"
    fi
)

# END Inline and document rendering.
