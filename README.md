bpm-rocks.github.io
===================

The website for [bpm, the Bash Package Manager](https://github.com/bpm-rocks/bpm), served by GitHub Pages at <https://bpm-rocks.github.io/>.

The site is built with Bash. [`build`](build) reads the [package registry](https://github.com/bpm-rocks/registry) with the bpm [`ini`](https://github.com/bpm-rocks/ini) library and fills in [Mustache](https://mustache.github.io/) templates with [`mo`](https://github.com/tests-always-included/mo). Both come from `bpm install`. No Node, Python or Ruby.


Building
--------

You need Bash 4 or newer, git and [bpm](https://github.com/bpm-rocks/bpm) on your `$PATH`.

    bpm install       # installs ini and mo into bpm-modules/
    bpm run build     # writes the site to _site/
    bpm run check     # checks every internal link in _site/

`./build OUTPUT_DIR` writes somewhere else. Set `REGISTRY_DIR` to a checkout of the registry to build without cloning it.

To preview, serve `_site/` with any static file server, then open it in a browser.

| Path | What it is |
|------|------------|
| `templates/*.mo` | One template per page type. `templates/partials/` has the header, footer and logo. |
| `static/` | CSS, the filter script and the favicon, copied as is. |
| `build` | Reads the registry and renders the templates. |
| `check-links` | Fails when a link inside the site points nowhere. |


Deploying
---------

[`.github/workflows/site.yml`](.github/workflows/site.yml) builds and checks every pull request. On pushes to `master`, once a day and when run by hand, it also deploys to GitHub Pages, so the package list follows the registry.


License
-------

MIT. See [LICENSE](LICENSE).
