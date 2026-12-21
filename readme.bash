# shellcheck shell=bash
# Package READMEs for the bpm website. Sourced by "build".
#
# Each package page shows the README of the package's latest version. The
# README comes from one of two sources:
#
# * The registry entry's readmeUrl, with "{version}" replaced by the version.
#   The Markdown is downloaded from there, from any https host and without
#   credentials, and rendered to HTML by GitHub's Markdown API, which removes
#   unsafe HTML. HTML from other hosts is never put on a page as is.
# * Without readmeUrl, a GitHub archive URL: the GitHub API renders the
#   README of the archive's repository and tag.
#
# Each README is fetched once per version and source and kept in a cache
# folder, which the workflow keeps on the "readme-cache" branch. The cache
# holds GitHub's rendered, sanitized HTML; the links in it are rewritten when
# the pages are built, so changing the rewriting needs no new fetches.
#
# Cache layout, in README_CACHE_DIR:
#
#     readmes/NAME@VERSION.html  One file per package, for its latest
#                                version. The first line is a header with the
#                                source, "readme=README_URL" or
#                                "url=ARCHIVE_URL", and "ok" or "none" (no
#                                README). NAME@.html when the entry has no
#                                [versions]. When the source changes, such as
#                                a new readmeUrl, the README is fetched again.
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
# $1 - Target variable for the kind of source: "readme" (a readmeUrl) or
#      "url" (a GitHub archive).
# $2 - Target variable for the README URL or archive URL.
# $3 - Target variable for the status, "ok" or "none".
# $4 - Cache file.
#
# Returns false when the file is missing or has no valid header.
readmeCacheHeader() {
    local header=""

    [[ -f "$4" ]] || return 1
    IFS= read -r header < "$4" || [[ -n "$header" ]] || return 1
    [[ "$header" =~ ^\<!--\ bpm-readme\ (readme|url)=([^[:space:]]+)\ status=(ok|none)\ --\>$ ]] || return 1
    printf -v "$1" '%s' "${BASH_REMATCH[1]}"
    printf -v "$2" '%s' "${BASH_REMATCH[2]}"
    printf -v "$3" '%s' "${BASH_REMATCH[3]}"
}


# Finds where a package's README comes from: its readmeUrl, for the latest
# version, or else its GitHub archive.
#
# $1 - Target variable for the kind, "readme" or "url".
# $2 - Target variable for the README URL or the archive URL.
# $3 - Package name.
#
# Returns false when the package has neither.
readmeSource() {
    local sourceRef sourceRepo template=${PKG_README_URL[$3]-} version=${PKG_VERSION_RAW[$3]-}

    if [[ -n "$template" ]] && [[ -n "$version" || "$template" != *"{version}"* ]]; then
        printf -v "$1" '%s' readme
        printf -v "$2" '%s' "${template//"{version}"/$version}"
    elif githubArchive sourceRepo sourceRef "${PKG_ARCHIVE[$3]}"; then
        printf -v "$1" '%s' url
        printf -v "$2" '%s' "${PKG_ARCHIVE[$3]}"
    else
        return 1
    fi
}


# Shortens a URL for messages: no user name, password, query or fragment,
# which could hold secrets.
#
# $1 - Target variable.
# $2 - URL.
logUrl() {
    local logUrlValue=${2%%[?#]*}

    if [[ "$logUrlValue" =~ ^([A-Za-z][A-Za-z0-9+.-]*://)[^/@]*@(.*)$ ]]; then
        logUrlValue=${BASH_REMATCH[1]}${BASH_REMATCH[2]}
    fi

    printf -v "$1" '%s' "$logUrlValue"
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


# Downloads a README's Markdown from its readmeUrl and has GitHub's Markdown
# API render it, the same way as a README in a repository. The download
# sends no credentials and follows only https redirects; the token only goes
# to the GitHub API.
#
# $1 - README URL.
# $2 - File for the HTML.
#
# Returns 0 when the HTML was saved, 2 when there is no README, 3 when rate
# limited and 1 on any other error.
readmeMarkdownRequest() {
    local code headers=$2.headers logged markdown=$2.md result=1 type=""

    logUrl logged "$1"
    code=$(curl --silent --location --max-redirs 5 --proto =https --proto-redir =https \
        --max-time 30 --max-filesize "$readmeMaxBytes" \
        --user-agent "bpm-rocks.github.io build" \
        --output "$markdown" --write-out '%{http_code} %{content_type}' \
        --url "$1") || code=000
    [[ "$code" == *" "* ]] && type=${code#* }
    code=${code%% *}

    if [[ "$code" == 404 || "$code" == 410 ]]; then
        result=2
    elif [[ "$code" != 200 ]]; then
        echo "  $logged: HTTP $code" >&2
    elif [[ "$(wc -c < "$markdown")" -gt "$readmeMaxBytes" ]]; then
        echo "  $logged: README is too large" >&2
        result=2
    elif [[ "${type,,}" == text/html* ]]; then
        # Such as a login or error page.
        echo "  $logged: HTML instead of Markdown" >&2
    else
        result=0
    fi

    if [[ "$result" != 0 ]]; then
        rm -f "$markdown"

        return "$result"
    fi

    code=$(curl --silent --show-error --max-time 30 \
        --output "$2" --dump-header "$headers" --write-out '%{http_code}' \
        --data-binary "@$markdown" \
        --config - <<EOF
header = "Authorization: Bearer $GITHUB_TOKEN"
header = "Accept: text/html"
header = "Content-Type: text/plain; charset=utf-8"
header = "X-GitHub-Api-Version: 2022-11-28"
user-agent = "bpm-rocks.github.io build"
url = "$readmeApi/markdown/raw"
EOF
    ) || code=000
    rm -f "$markdown"

    case "$code" in
        200)
            return 0
            ;;

        403 | 429)
            if [[ "$code" == 429 ]] || grep -q -i -E '^(x-ratelimit-remaining: 0|retry-after:)' "$headers"; then
                echo "  $logged: rate limited" >&2

                return 3
            fi
            ;;
    esac

    echo "  $logged: Markdown API HTTP $code" >&2

    return 1
}


# Fetches the READMEs that are not cached yet, up to README_FETCH_LIMIT, and
# removes cache files that are no longer needed. Without GITHUB_TOKEN, or
# with a limit of 0, the cache is only read.
updateReadmeCache() {
    local cached=0 failed=0 fetched=0 file kind limited=false name noSource=0 none=0 now old ref repo requests=0 result since skipped=0 source status tmp url urlKind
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
        if ! readmeSource kind source "$name"; then
            noSource=$((noSource + 1))
            continue
        fi

        readmeCacheFile file "$name"

        if readmeCacheHeader urlKind url status "$file" && [[ "$urlKind" == "$kind" && "$url" == "$source" ]]; then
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

        readmeSource kind source "$name"
        readmeCacheFile file "$name"
        tmp=$file.tmp

        [[ "$requests" -gt 0 ]] && sleep "$readmeDelay"
        requests=$((requests + 1))
        result=0

        if [[ "$kind" == readme ]]; then
            readmeMarkdownRequest "$source" "$tmp" || result=$?
        else
            githubArchive repo ref "$source"
            readmeRequest "$repo" "$ref" "$tmp" || result=$?
        fi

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
                    echo "<!-- bpm-readme $kind=$source status=$status -->"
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
        # Packages that left the registry, or have no README source. A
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

Package READMEs for https://bpm-rocks.github.io/, fetched once per package version and README source, and rendered by GitHub, by the "Site" workflow on the master branch. The workflow replaces the contents of this branch; do not edit it by hand. See readme.bash on master.
EOF
        fi
    else
        echo "  READMEs: not fetching (needs GITHUB_TOKEN and README_FETCH_LIMIT above 0)"
    fi

    echo "  READMEs: $fetched fetched, $none without a README, $cached cached, $skipped skipped, $failed failed, $noSource without readmeUrl or GitHub archive"

    if [[ -n "${GITHUB_STEP_SUMMARY-}" ]]; then
        echo "READMEs: $fetched fetched, $none without a README, $cached cached, $skipped skipped, $failed failed, $noSource without readmeUrl or GitHub archive" >> "$GITHUB_STEP_SUMMARY"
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


# Finds where relative links and images in a README point.
#
# For a README on GitHub, an archive or a raw.githubusercontent.com URL, links
# go to the tagged files on github.com and images to raw.githubusercontent.com,
# as on GitHub. For any other README URL, both resolve against the URL, so
# "docs/a.md" is next to the README and "/a.md" at the top of its host.
#
# Sets these variables, HTML escaped, for readmeLink. Declare them local.
#
#     readmeBlobBase   Prefix of a link to a file.
#     readmeTreeBase   Prefix of a link to a folder.
#     readmeRawBase    Prefix of an image.
#     readmePath       Path of the README after the prefix.
#     readmeDir        Its folder, with a final "/", or "".
#     readmeRepo       "OWNER/REPO" on GitHub, or "".
#     readmeRef        Ref on GitHub, or "".
#
# $1 - "readme" or "url", as in the cache header.
# $2 - README URL or archive URL.
# $3 - README path, for an archive, from GitHub's HTML.
#
# Returns false when the URL can not be used.
readmeLocation() {
    local location=${2%%[?#]*} name='[A-Za-z0-9_.-]+' path ref repo

    if [[ "$1" == url ]]; then
        githubArchive repo ref "$2" || return 1
        path=$3
    elif [[ "$location" =~ ^https://raw\.githubusercontent\.com/($name/$name)/(.+)$ ]]; then
        repo=${BASH_REMATCH[1]}
        path=${BASH_REMATCH[2]}
        path=${path#refs/tags/}
        path=${path#refs/heads/}
        [[ "$path" == */* ]] || return 1
        ref=${path%%/*}
        path=${path#*/}
    elif [[ "$location" =~ ^(https://[^/@]+)/(.*)$ ]]; then
        repo=""
        ref=""
        htmlEscape readmeBlobBase "${BASH_REMATCH[1]}/"
        readmeTreeBase=$readmeBlobBase
        readmeRawBase=$readmeBlobBase
        path=${BASH_REMATCH[2]}
    else
        return 1
    fi

    if [[ -n "$repo" ]]; then
        [[ "$repo" != */.* && "$repo" != .* && -n "$ref" ]] || return 1
        htmlEscape readmeBlobBase "https://github.com/$repo/blob/$ref/"
        htmlEscape readmeTreeBase "https://github.com/$repo/tree/$ref/"
        htmlEscape readmeRawBase "https://raw.githubusercontent.com/$repo/$ref/"
    fi

    htmlEscape readmeRepo "$repo"
    htmlEscape readmeRef "$ref"

    # GitHub's data-path is HTML escaped already.
    if [[ "$1" == url ]]; then
        readmePath=$path
    else
        htmlEscape readmePath "$path"
    fi

    readmeDir=""
    [[ "$readmePath" == */* ]] && readmeDir=${readmePath%/*}/

    return 0
}


# Rewrites one URL from a README. The URL is HTML escaped, as it is in the
# attribute, and so is the result.
#
# Uses the variables of readmeLocation and $readmeBody from renderReadme.
#
# $1 - Target variable.
# $2 - "link" or "image".
# $3 - URL.
readmeLink() {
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
                rewritten="$readmeBlobBase$readmePath$rewritten"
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
                rewritten="$readmeRawBase$repoPath$urlQuery$urlFragment"
            elif [[ -z "$repoPath" || "$repoPath" == */ ]]; then
                rewritten="$readmeTreeBase$repoPath$urlQuery$urlFragment"
            else
                rewritten="$readmeBlobBase$repoPath$urlQuery$urlFragment"
            fi
            ;;
    esac

    printf -v "$1" '%s' "$rewritten"
}


# Turns GitHub's README HTML into HTML for a package page: takes off
# GitHub's wrapper, demotes headings so the page keeps its only <h1>, makes
# relative links and images point next to the README (see readmeLocation)
# and makes "#anchor" links work without GitHub's JavaScript.
#
# $1 - Target variable.
# $2 - HTML from GitHub: the README API's HTML, with a wrapper, for "url",
#      or the Markdown API's HTML for "readme".
# $3 - "readme" or "url", as in the cache header.
# $4 - README URL or archive URL.
#
# Returns false when the HTML is not in the expected form.
renderReadme() {
    local html=$2 match rendered="" rest tag wrapperPath=""
    local readmeBlobBase readmeBody readmeDir readmePath readmeRawBase readmeRef readmeRepo readmeTreeBase
    local wrapperRe='^<div id="readme"[^>]* data-path="([^"]*)"[^>]*>[[:space:]]*<article[^>]*>'
    local copyRe=' data-snippet-clipboard-copy-content="[^"]*"'
    local iconRe='<svg[^>]*octicon-link[^>]*>(<path[^>]*></path>)*</svg>|<span[^>]*octicon-link[^>]*></span>'
    local tagRe='<[A-Za-z][^<>]*[[:space:]](href|src|srcset)="[^<>]*>'

    if [[ "$3" == url ]]; then
        [[ "$html" =~ $wrapperRe ]] || return 1
        wrapperPath=${BASH_REMATCH[1]}
        html=${html#"${BASH_REMATCH[0]}"}
        html=${html%</article>*}
    fi

    readmeLocation "$3" "$4" "$wrapperPath" || return 1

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
# Uses the variables of renderReadme, through readmeLink.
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
                readmeLink url link "$url"
                ;;

            src)
                readmeLink url image "$url"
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

                    readmeLink item image "${item%% *}"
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
    local current file html="" kind name=$1 old oldKind oldStatus oldUrl source staleVersion="" status="" url="" urlKind=""
    local readmeBlobBase readmeDir readmePath readmeRawBase readmeRef readmeRepo readmeTreeBase

    README_HTML=""
    README_NOTE=""
    README_LINK=""
    README_LINK_LABEL=""

    if ! readmeSource kind source "$name"; then
        README_NOTE="The registry entry has no readmeUrl, so the README is not shown here."

        if [[ -n "${PKG_PROJECT_URL[$name]}" ]]; then
            README_LINK=${PKG_PROJECT_URL[$name]}
            README_LINK_LABEL="Project page"
        fi

        return 0
    fi

    readmeCacheFile file "$name"

    if ! readmeCacheHeader urlKind url status "$file" || [[ "$urlKind" != "$kind" || "$url" != "$source" ]]; then
        # Until the README from the current source is fetched, show the one
        # from an older source or version.
        status=""
        current=$file

        for old in "$file" "$readmeCacheDir/readmes/$name@"*.html; do
            if readmeCacheHeader oldKind oldUrl oldStatus "$old" && [[ "$oldStatus" == ok ]]; then
                file=$old
                status=ok
                urlKind=$oldKind
                url=$oldUrl

                if [[ "$old" != "$current" ]]; then
                    staleVersion=${old##*@}
                    staleVersion=${staleVersion%.html}
                fi

                break
            fi
        done
    fi

    # Link to the README of the latest version.
    if readmeLocation "$kind" "$source" "README.md" && [[ -n "$readmeRepo" ]]; then
        if [[ "$kind" == url || "$readmeDir" == "" ]]; then
            README_LINK="https://github.com/$readmeRepo/tree/$readmeRef#readme"
        else
            README_LINK=$readmeBlobBase$readmePath
        fi

        README_LINK_LABEL="README on GitHub"
    elif [[ "$kind" == readme ]]; then
        htmlEscape README_LINK "$source"
        README_LINK_LABEL="README source"
    fi

    case "$status" in
        ok)
            html=$(tail -n +2 "$file")

            if ! renderReadme README_HTML "$html" "$urlKind" "$url"; then
                README_HTML=""
                README_NOTE="The README could not be shown here."
            elif [[ -n "$staleVersion" ]]; then
                htmlEscape README_NOTE "This is the README of version $staleVersion. The README of the latest version is not available yet."
            fi
            ;;

        none)
            README_NOTE="This version has no README."
            README_LINK=""
            README_LINK_LABEL=""

            if [[ -n "$readmeRepo" ]]; then
                README_LINK="https://github.com/$readmeRepo"
                README_LINK_LABEL="Repository"
            elif [[ -n "${PKG_PROJECT_URL[$name]}" ]]; then
                README_LINK=${PKG_PROJECT_URL[$name]}
                README_LINK_LABEL="Project page"
            fi
            ;;

        *)
            README_NOTE="README not available yet."
            ;;
    esac
}
