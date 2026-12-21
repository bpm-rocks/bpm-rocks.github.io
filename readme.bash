# shellcheck shell=bash
# Package READMEs for the bpm website. Sourced by "build".
#
# Each package page shows the README of the package's latest version. The
# README is fetched from the GitHub API once per version and kept in a cache
# folder, which the workflow keeps on the "readme-cache" branch. The cache
# holds GitHub's rendered, sanitized HTML; the links in it are rewritten when
# the pages are built, so changing the rewriting needs no new fetches.
#
# Cache layout, in README_CACHE_DIR:
#
#     readmes/NAME@VERSION.html  One file per package, for its latest
#                                version. The first line is a header with the
#                                archive URL and "ok" or "none" (no README).
#                                NAME@.html when the entry has no [versions].
#     pending.tsv                Packages still waiting for their README, with
#                                the time they were first seen waiting, so the
#                                ones that waited longest are fetched first.
#
# Environment:
#
#     GITHUB_TOKEN               Token for the GitHub API. Without it nothing
#                                is fetched and the cache is only read.
#     README_CACHE_DIR           Cache folder. Defaults to readme-cache/.
#     README_FETCH_LIMIT         Most READMEs to request per build. Default
#                                200. 0 only reads the cache.
#     README_FETCH_DELAY         Seconds to wait between requests. Default 1.

# shellcheck disable=SC2034

readmeCacheDir=${README_CACHE_DIR:-$siteDir/readme-cache}
readmeLimit=${README_FETCH_LIMIT:-200}
readmeDelay=${README_FETCH_DELAY:-1}
readmeApi=${GITHUB_API_URL:-https://api.github.com}

# READMEs larger than this are treated as missing.
readmeMaxBytes=1000000

[[ "$readmeLimit" =~ ^[0-9]+$ ]] || readmeLimit=200
[[ "$readmeDelay" =~ ^[0-9]+(\.[0-9]+)?$ ]] || readmeDelay=1


# Finds the GitHub repository and git ref of an archive URL. Handles
# https://github.com/O/R/archive/[refs/tags/|refs/heads/]REF.tar.gz (or .zip),
# https://codeload.github.com/O/R/tar.gz/[refs/tags/]REF (or zip) and
# https://api.github.com/repos/O/R/tarball/REF (or zipball).
#
# $1 - Target variable for "OWNER/REPO".
# $2 - Target variable for the ref.
# $3 - Archive URL.
#
# Returns false when the URL is not a GitHub archive.
githubArchive() {
    local archiveName='[A-Za-z0-9_.-]+' archiveRef archiveRepo archiveUrl=$3

    if [[ "$archiveUrl" =~ ^https://github\.com/($archiveName/$archiveName)/archive/(.+)\.(tar\.gz|tgz|zip)$ ]]; then
        archiveRepo=${BASH_REMATCH[1]}
        archiveRef=${BASH_REMATCH[2]}
    elif [[ "$archiveUrl" =~ ^https://codeload\.github\.com/($archiveName/$archiveName)/(tar\.gz|zip|legacy\.tar\.gz|legacy\.zip)/(.+)$ ]]; then
        archiveRepo=${BASH_REMATCH[1]}
        archiveRef=${BASH_REMATCH[3]}
    elif [[ "$archiveUrl" =~ ^https://api\.github\.com/repos/($archiveName/$archiveName)/(tarball|zipball)/(.+)$ ]]; then
        archiveRepo=${BASH_REMATCH[1]}
        archiveRef=${BASH_REMATCH[3]}
    else
        return 1
    fi

    archiveRef=${archiveRef#refs/tags/}
    archiveRef=${archiveRef#refs/heads/}

    if [[ -z "$archiveRef" || "$archiveRef" == *[?#]* || "$archiveRepo" == */.* || "$archiveRepo" == .* ]]; then
        return 1
    fi

    printf -v "$1" '%s' "$archiveRepo"
    printf -v "$2" '%s' "$archiveRef"
}


# Percent-encodes text for a URL query string. Keeps "/".
#
# $1 - Target variable.
# $2 - Text.
urlEncode() {
    local LC_ALL=C c encoded="" i text=$2

    for ((i = 0; i < ${#text}; i++)); do
        c=${text:i:1}

        case "$c" in
            [A-Za-z0-9._~/-])
                encoded+=$c
                ;;

            *)
                printf -v c '%%%02X' "'$c"
                encoded+=$c
                ;;
        esac
    done

    printf -v "$1" '%s' "$encoded"
}


# The cache file for a package's current version.
#
# $1 - Target variable.
# $2 - Package name.
readmeCacheFile() {
    printf -v "$1" '%s' "$readmeCacheDir/readmes/$2@${PKG_VERSION_RAW[$2]}.html"
}


# Reads the header of a cache file.
#
# $1 - Target variable for the archive URL.
# $2 - Target variable for the status, "ok" or "none".
# $3 - Cache file.
#
# Returns false when the file is missing or has no valid header.
readmeCacheHeader() {
    local header=""

    [[ -f "$3" ]] || return 1
    IFS= read -r header < "$3" || [[ -n "$header" ]] || return 1
    [[ "$header" =~ ^\<!--\ bpm-readme\ url=([^[:space:]]+)\ status=(ok|none)\ --\>$ ]] || return 1
    printf -v "$1" '%s' "${BASH_REMATCH[1]}"
    printf -v "$2" '%s' "${BASH_REMATCH[2]}"
}


# Asks GitHub for a README, rendered to HTML.
#
# $1 - "OWNER/REPO".
# $2 - Ref.
# $3 - File for the HTML.
#
# Returns 0 when the HTML was saved, 2 when there is no README (or no such
# ref), 3 when rate limited and 1 on any other error.
readmeRequest() {
    local code encodedRef headers=$3.headers

    urlEncode encodedRef "$2"
    code=$(curl --silent --show-error --location --max-time 30 \
        --output "$3" --dump-header "$headers" --write-out '%{http_code}' \
        --config - <<EOF
header = "Authorization: Bearer $GITHUB_TOKEN"
header = "Accept: application/vnd.github.html+json"
header = "X-GitHub-Api-Version: 2022-11-28"
user-agent = "bpm-rocks.github.io build"
url = "$readmeApi/repos/$1/readme?ref=$encodedRef"
EOF
    ) || code=000

    case "$code" in
        200)
            if [[ "$(wc -c < "$3")" -gt "$readmeMaxBytes" ]]; then
                echo "  $1@$2: README is too large" >&2

                return 2
            fi

            if ! grep -q -m 1 '^<div id="readme"[^>]* data-path="[^"]*"' "$3"; then
                echo "  $1@$2: unexpected response" >&2

                return 1
            fi

            return 0
            ;;

        404)
            return 2
            ;;

        403 | 429)
            if [[ "$code" == 429 ]] || grep -q -i -E '^(x-ratelimit-remaining: 0|retry-after:)' "$headers"; then
                echo "  $1@$2: rate limited" >&2

                return 3
            fi
            ;;
    esac

    echo "  $1@$2: HTTP $code" >&2

    return 1
}


# Fetches the READMEs that are not cached yet, up to README_FETCH_LIMIT, and
# removes cache files that are no longer needed. Without GITHUB_TOKEN, or
# with a limit of 0, the cache is only read.
updateReadmeCache() {
    local cached=0 failed=0 fetched=0 file limited=false name none=0 notGithub=0 now old ref repo requests=0 result since skipped=0 status tmp url
    local -a queue=()
    local -A keep=() pending=()

    now=$(date +%s)

    if [[ -z "${GITHUB_TOKEN-}" || "$readmeLimit" == 0 ]]; then
        readmeFetching=false
    else
        readmeFetching=true
        mkdir -p "$readmeCacheDir/readmes"
    fi

    if [[ -f "$readmeCacheDir/pending.tsv" ]]; then
        while IFS=$'\t' read -r since name; do
            if [[ "$since" =~ ^[0-9]+$ && -n "$name" ]]; then
                pending[$name]=$since
            fi
        done < "$readmeCacheDir/pending.tsv"
    fi

    for name in "${PACKAGES[@]}"; do
        if ! githubArchive repo ref "${PKG_ARCHIVE[$name]}"; then
            notGithub=$((notGithub + 1))
            continue
        fi

        readmeCacheFile file "$name"

        if readmeCacheHeader url status "$file" && [[ "$url" == "${PKG_ARCHIVE[$name]}" ]]; then
            cached=$((cached + 1))
            keep[$name]=1
            continue
        fi

        queue+=("${pending[$name]:-$now}"$'\t'"$name")
    done

    if [[ "${#queue[@]}" -gt 0 ]]; then
        mapfile -t queue < <(printf '%s\n' "${queue[@]}" | sort -t $'\t' -k 1,1n -k 2,2)
    fi

    pending=()

    for since in "${queue[@]}"; do
        name=${since#*$'\t'}
        since=${since%%$'\t'*}
        pending[$name]=$since

        if ! $readmeFetching || $limited || [[ "$requests" -ge "$readmeLimit" ]]; then
            skipped=$((skipped + 1))
            continue
        fi

        githubArchive repo ref "${PKG_ARCHIVE[$name]}"
        readmeCacheFile file "$name"
        tmp=$file.tmp

        [[ "$requests" -gt 0 ]] && sleep "$readmeDelay"
        requests=$((requests + 1))
        result=0
        readmeRequest "$repo" "$ref" "$tmp" || result=$?

        case "$result" in
            0 | 2)
                if [[ "$result" == 0 ]]; then
                    status=ok
                    fetched=$((fetched + 1))
                else
                    status=none
                    none=$((none + 1))
                fi

                {
                    echo "<!-- bpm-readme url=${PKG_ARCHIVE[$name]} status=$status -->"
                    [[ "$status" == ok ]] && cat "$tmp"
                } > "$file.new"
                mv "$file.new" "$file"
                unset 'pending[$name]'
                keep[$name]=1

                # The README for an older version is no longer needed.
                for old in "$readmeCacheDir/readmes/$name@"*.html; do
                    [[ "$old" == "$file" ]] || rm -f "$old"
                done
                ;;

            3)
                failed=$((failed + 1))
                limited=true
                ;;

            *)
                failed=$((failed + 1))
                ;;
        esac

        rm -f "$tmp" "$tmp.headers"
    done

    if $readmeFetching; then
        # Packages that left the registry, or are no longer on GitHub. A
        # package that is still waiting keeps its older README until the
        # new one is fetched.
        for file in "$readmeCacheDir/readmes/"*.html; do
            name=${file##*/}
            name=${name%@*}
            [[ -n "${keep[$name]-}" || -n "${pending[$name]-}" ]] || rm -f "$file"
        done

        for name in "${!pending[@]}"; do
            printf '%s\t%s\n' "${pending[$name]}" "$name"
        done | sort -t $'\t' -k 1,1n -k 2,2 > "$readmeCacheDir/pending.tsv"

        if [[ ! -f "$readmeCacheDir/README.md" ]]; then
            cat > "$readmeCacheDir/README.md" <<'EOF'
README cache
============

Package READMEs for https://bpm-rocks.github.io/, fetched from GitHub once per package version by the "Site" workflow on the master branch. The workflow replaces the contents of this branch; do not edit it by hand. See readme.bash on master.
EOF
        fi
    else
        echo "  READMEs: not fetching (needs GITHUB_TOKEN and README_FETCH_LIMIT above 0)"
    fi

    echo "  READMEs: $fetched fetched, $none without a README, $cached cached, $skipped skipped, $failed failed, $notGithub not on GitHub"

    if [[ -n "${GITHUB_STEP_SUMMARY-}" ]]; then
        echo "READMEs: $fetched fetched, $none without a README, $cached cached, $skipped skipped, $failed failed, $notGithub not on GitHub" >> "$GITHUB_STEP_SUMMARY"
    fi
}


# Resolves "." and ".." in a path inside a repository.
#
# $1 - Target variable.
# $2 - Path without a leading "/".
normalizeRepoPath() {
    local part
    local -a parts=() result=()

    IFS=/ read -r -a parts <<< "$2"

    for part in "${parts[@]}"; do
        case "$part" in
            "" | .)
                ;;

            ..)
                [[ "${#result[@]}" -gt 0 ]] && unset 'result[${#result[@]}-1]'
                ;;

            *)
                result+=("$part")
                ;;
        esac
    done

    local IFS=/
    printf -v "$1" '%s' "${result[*]}"

    # Keep the trailing slash of a folder.
    if [[ "$2" == */ && "${#result[@]}" -gt 0 ]]; then
        printf -v "$1" '%s/' "${result[*]}"
    fi
}


# Rewrites one URL from a README. The URL is HTML escaped, as it is in the
# attribute, and so is the result.
#
# Uses $readmeRepo, $readmeRef, $readmeDir, $readmePath and $readmeBody
# from renderReadme.
#
# $1 - Target variable.
# $2 - "link" or "image".
# $3 - URL.
readmeUrl() {
    local urlFragment="" repoPath urlQuery="" rewritten=$3

    case "$rewritten" in
        "")
            ;;

        "#"*)
            urlFragment=${rewritten#\#}

            # GitHub prefixes ids with "user-content-" and finds the target
            # with JavaScript. Point at the prefixed id instead.
            if [[ "$readmeBody" == *" id=\"user-content-$urlFragment\""* ]]; then
                rewritten="#user-content-$urlFragment"
            elif [[ "$readmeBody" == *" id=\"user-content-${urlFragment,,}\""* ]]; then
                rewritten="#user-content-${urlFragment,,}"
            elif [[ "$readmeBody" != *" id=\"$urlFragment\""* ]]; then
                rewritten="https://github.com/$readmeRepo/blob/$readmeRef/$readmePath$rewritten"
            fi
            ;;

        http://* | https://* | mailto:*)
            ;;

        *)
            if [[ "$rewritten" == //* || "$rewritten" =~ ^[A-Za-z][A-Za-z0-9+.-]*: ]]; then
                # Other schemes. GitHub removes the unsafe ones already.
                rewritten="#"
                printf -v "$1" '%s' "$rewritten"

                return 0
            fi

            if [[ "$rewritten" == *"#"* ]]; then
                urlFragment=#${rewritten#*#}
                rewritten=${rewritten%%#*}
            fi

            if [[ "$rewritten" == *"?"* ]]; then
                urlQuery=?${rewritten#*\?}
                rewritten=${rewritten%%\?*}
            fi

            if [[ "$rewritten" == /* ]]; then
                repoPath=${rewritten#/}
            else
                repoPath=$readmeDir$rewritten
            fi

            normalizeRepoPath repoPath "$repoPath"

            if [[ "$2" == image ]]; then
                rewritten="https://raw.githubusercontent.com/$readmeRepo/$readmeRef/$repoPath$urlQuery$urlFragment"
            elif [[ -z "$repoPath" || "$repoPath" == */ ]]; then
                rewritten="https://github.com/$readmeRepo/tree/$readmeRef/$repoPath$urlQuery$urlFragment"
            else
                rewritten="https://github.com/$readmeRepo/blob/$readmeRef/$repoPath$urlQuery$urlFragment"
            fi
            ;;
    esac

    printf -v "$1" '%s' "$rewritten"
}


# Turns GitHub's README HTML into HTML for a package page: takes off
# GitHub's wrapper, demotes headings so the page keeps its only <h1>, makes
# relative links and images point at the tagged files on GitHub, makes
# "#anchor" links work without GitHub's JavaScript and puts each table in a
# box that scrolls sideways.
#
# $1 - Target variable.
# $2 - HTML from the GitHub API.
# $3 - "OWNER/REPO".
# $4 - Ref.
#
# Returns false when the HTML is not in the expected form.
renderReadme() {
    local html=$2 match rendered="" rest tag
    local readmeBody readmeDir readmePath readmeRef readmeRepo
    local wrapperRe='^<div id="readme"[^>]* data-path="([^"]*)"[^>]*>[[:space:]]*<article[^>]*>'
    local copyRe=' data-snippet-clipboard-copy-content="[^"]*"'
    local iconRe='<svg[^>]*octicon-link[^>]*>(<path[^>]*></path>)*</svg>'
    local tagRe='<[A-Za-z][^<>]*[[:space:]](href|src|srcset)="[^<>]*>'

    [[ "$html" =~ $wrapperRe ]] || return 1
    readmePath=${BASH_REMATCH[1]}
    html=${html#"${BASH_REMATCH[0]}"}
    html=${html%</article>*}
    readmeDir=""
    [[ "$readmePath" == */* ]] && readmeDir=${readmePath%/*}/
    htmlEscape readmeRepo "$3"
    htmlEscape readmeRef "$4"

    # Copies of each code block, for a copy button that needs JavaScript.
    while [[ "$html" =~ $copyRe ]]; do
        html=${html/"${BASH_REMATCH[0]}"/}
    done

    # Link icons. The CSS shows a "#" instead.
    while [[ "$html" =~ $iconRe ]]; do
        html=${html/"${BASH_REMATCH[0]}"/}
    done

    # <a name="..."> anchors are only found by GitHub's JavaScript.
    html=${html//' name="user-content-'/' id="user-content-'}

    # One level down: the README's <h1> becomes an <h2>.
    html=${html//'<h5'/'<h6'}
    html=${html//'</h5>'/'</h6>'}
    html=${html//'<h4'/'<h5'}
    html=${html//'</h4>'/'</h5>'}
    html=${html//'<h3'/'<h4'}
    html=${html//'</h3>'/'</h4>'}
    html=${html//'<h2'/'<h3'}
    html=${html//'</h2>'/'</h3>'}
    html=${html//'<h1'/'<h2'}
    html=${html//'</h1>'/'</h2>'}

    # Wide tables scroll sideways in their own box, which can be focused so
    # it also scrolls with the keyboard. Text that looks like a tag is
    # escaped by GitHub, so these only match real tags.
    html=${html//'<table>'/'<div class="table-scroll" tabindex="0" role="region" aria-label="Table, scrolls sideways"><table>'}
    html=${html//'<table '/'<div class="table-scroll" tabindex="0" role="region" aria-label="Table, scrolls sideways"><table '}
    html=${html//'</table>'/'</table></div>'}

    readmeBody=$html
    rest=$html

    # Only tags are changed. Text, such as HTML in a code block, is kept.
    while [[ "$rest" =~ $tagRe ]]; do
        match=${BASH_REMATCH[0]}
        html=${rest#*"$match"}
        rendered+=${rest:0:${#rest}-${#html}-${#match}}
        rest=$html
        readmeTag tag "$match"
        rendered+=$tag
    done

    printf -v "$1" '%s' "$rendered$rest"
}


# Rewrites the URLs in the href, src and srcset attributes of one tag.
#
# Uses the variables of renderReadme, through readmeUrl.
#
# $1 - Target variable.
# $2 - Tag.
readmeTag() {
    local attr attrRe='([[:space:]](href|src|srcset)=")([^"]*)"' item items kind lead match newItems out="" rest=$2 tail url

    while [[ "$rest" =~ $attrRe ]]; do
        match=${BASH_REMATCH[0]}
        lead=${BASH_REMATCH[1]}
        attr=${BASH_REMATCH[2]}
        url=${BASH_REMATCH[3]}
        tail=${rest#*"$match"}
        out+=${rest:0:${#rest}-${#tail}-${#match}}
        rest=$tail

        case "$attr" in
            href)
                readmeUrl url link "$url"
                ;;

            src)
                readmeUrl url image "$url"
                ;;

            srcset)
                # "URL 2x, URL 3x"
                IFS=, read -r -a items <<< "$url"
                newItems=""

                for item in "${items[@]}"; do
                    item=${item#"${item%%[![:space:]]*}"}
                    kind=""

                    if [[ "$item" == *" "* ]]; then
                        kind=" ${item#* }"
                    fi

                    readmeUrl item image "${item%% *}"
                    newItems+="${newItems:+, }$item$kind"
                done

                url=$newItems
                ;;
        esac

        out+="$lead$url\""
    done

    printf -v "$1" '%s' "$out$rest"
}


# Sets the README variables for one package page.
#
# $1 - Package name.
setReadmeVariables() {
    local file html="" name=$1 old oldStatus ref repo staleVersion="" status url

    README_HTML=""
    README_NOTE=""
    README_LINK=""
    README_LINK_LABEL=""

    if ! githubArchive repo ref "${PKG_ARCHIVE[$name]}"; then
        README_NOTE="This package is not on GitHub, so its README is not shown here."

        if [[ -n "${PKG_PROJECT_URL[$name]}" ]]; then
            README_LINK=${PKG_PROJECT_URL[$name]}
            README_LINK_LABEL="Project page"
        fi

        return 0
    fi

    readmeCacheFile file "$name"

    if ! readmeCacheHeader url status "$file" || [[ "$url" != "${PKG_ARCHIVE[$name]}" ]]; then
        # Show the README of an older version until the new one is fetched.
        status=""

        for old in "$readmeCacheDir/readmes/$name@"*.html; do
            [[ "$old" != "$file" ]] || continue

            if readmeCacheHeader url oldStatus "$old" && [[ "$oldStatus" == ok ]] && githubArchive repo ref "$url"; then
                file=$old
                status=ok
                staleVersion=${old##*@}
                staleVersion=${staleVersion%.html}
                break
            fi
        done
    fi

    htmlEscape README_LINK "https://github.com/$repo/tree/$ref#readme"
    README_LINK_LABEL="README on GitHub"

    case "$status" in
        ok)
            html=$(tail -n +2 "$file")

            if ! renderReadme README_HTML "$html" "$repo" "$ref"; then
                README_HTML=""
                README_NOTE="The README could not be shown here."
            elif [[ -n "$staleVersion" ]]; then
                htmlEscape README_NOTE "This is the README of version $staleVersion. The README of the latest version is not available yet."
            fi
            ;;

        none)
            README_NOTE="This version has no README."
            README_LINK="https://github.com/$repo"
            README_LINK_LABEL="Repository"
            htmlEscape README_LINK "$README_LINK"
            ;;

        *)
            README_NOTE="README not available yet."
            ;;
    esac
}
