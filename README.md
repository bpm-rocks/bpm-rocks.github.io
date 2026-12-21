bpm-rocks.github.io
===================

The website for [bpm, the Bash Package Manager](https://github.com/bpm-rocks/bpm), served by GitHub Pages at <https://bpm-rocks.github.io/>.

The site is built with Bash. [`build`](build) reads the [package registry](https://github.com/bpm-rocks/registry) with the bpm [`ini`](https://github.com/bpm-rocks/ini) library, finds each package's latest version with [`semver`](https://github.com/bpm-rocks/semver) and fills in [Mustache](https://mustache.github.io/) templates with [`mo`](https://github.com/tests-always-included/mo). All three come from `bpm install` and are loaded with `bpm::include`. No Node, Python or Ruby.


Building
--------

You need Bash 4 or newer, git and [bpm](https://github.com/bpm-rocks/bpm) 2.1 or newer on your `$PATH`.

    bpm install       # installs ini, mo and semver into bpm-modules/
    bpm run build     # writes the site to _site/
    bpm run check     # checks every internal link in _site/

If `bpm-modules/` was made by bpm 1.x, delete it first: an installed package is not replaced, even when it is outside the range in `bpm.ini`. `./build OUTPUT_DIR` writes somewhere else. Set `REGISTRY_DIR` to a checkout of the registry to build without cloning it.

To preview, serve `_site/` with any static file server, then open it in a browser.

| Path | What it is |
|------|------------|
| `templates/*.mo` | One template per page type. `templates/partials/` has the header, footer and logo. |
| `static/` | CSS, the filter script and the favicon, copied as is. |
| `build` | Reads the registry and renders the templates. |
| `check-links` | Fails when a link inside the site points nowhere. |
| `readme.bash` | Fetches, renders, caches and rewrites the package READMEs. Sourced by `build`. |


Package READMEs
---------------

Each package page shows the README of the package's latest version. The registry entry's `readmeUrl` says where its Markdown is, with `{version}` for the version, on GitHub or any other https host. `build` downloads it, without credentials, and renders it with GitHub's [Markdown API](https://docs.github.com/en/rest/markdown), which removes unsafe HTML; HTML from other hosts is never put on a page as is. Relative links and images point next to the README: for `raw.githubusercontent.com`, at the tagged files on GitHub, as before. An entry without `readmeUrl` falls back to GitHub's README API for a GitHub archive URL, and shows no README for other hosts.

Each README is fetched once per version and `readmeUrl`, and the HTML is kept in `readme-cache/`, which the workflow stores on the [`readme-cache`](https://github.com/bpm-rocks/bpm-rocks.github.io/tree/readme-cache) branch: one file per package, replaced when a new version comes out or `readmeUrl` changes. A build fetches at most `README_FETCH_LIMIT` (200) missing READMEs, the ones that waited longest first; the other pages keep showing the README they had, or say it is not available yet, and later builds fill them in. A failed request is retried by the next build and never fails this one.

Fetching needs `GITHUB_TOKEN`. Without it a build only reads the cache, so a local build works offline. To see READMEs locally, get the cache first:

    git clone --depth 1 --branch readme-cache https://github.com/bpm-rocks/bpm-rocks.github.io readme-cache


Deploying
---------

[`.github/workflows/site.yml`](.github/workflows/site.yml) builds and checks every pull request with the latest bpm from master. On pushes to `master`, once a day and when run by hand, it also deploys to GitHub Pages, so the package list follows the registry.


License
-------

MIT. See [LICENSE](LICENSE).
