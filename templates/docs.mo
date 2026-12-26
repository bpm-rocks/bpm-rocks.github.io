{{> partials/head.mo}}
<main id="main" class="wrap docs">
<div class="docs-layout">
<nav class="toc" aria-label="On this page">
<p class="toc-title">On this page</p>
<ol>
<li><a href="#install">Install bpm</a></li>
<li><a href="#bpm-install">bpm install</a></li>
<li><a href="#ranges">Version ranges</a></li>
<li><a href="#bpm-ini">bpm.ini</a></li>
<li><a href="#bpm-include">bpm::include</a></li>
<li><a href="#library">Write a library</a></li>
<li><a href="#program">Write a program</a></li>
<li><a href="#bpm-run">bpm run</a></li>
<li><a href="#bpm-bundle">bpm bundle</a></li>
<li><a href="#publish">Publish a package</a></li>
<li><a href="#upgrading">Upgrading from 1.x</a></li>
</ol>
</nav>
<article class="prose">
<h1>Getting started</h1>
<p class="lead">Everything here is for bpm {{BPM_VERSION}}. Run <code>bpm help</code> or <code>bpm help bundle</code> for the built-in help, and see the <a href="https://github.com/bpm-rocks/bpm#readme">bpm README</a> for every detail.</p>

<section id="install" aria-labelledby="install-h">
<h2 id="install-h">Install bpm</h2>
<p>bpm is a single Bash file (Bash 3.2 or newer) that must be on your <code>$PATH</code>. It needs <code>curl</code> or <code>wget</code> and <code>tar</code> to download packages. For everyone on the machine:</p>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>curl -fsSLO https://raw.githubusercontent.com/bpm-rocks/bpm/master/bpm
<span class="prompt" aria-hidden="true">$ </span>chmod 755 bpm
<span class="prompt" aria-hidden="true">$ </span>sudo mv bpm /usr/bin/</code></pre>
<p>Just for you, move it to <code>~/bin/</code> instead. Programs from packages you install go to <code>~/.bpm/.bin/</code>, so add both folders to <code>$PATH</code> in <code>.bashrc</code> or <code>.profile</code>:</p>
<pre class="term"><code>PATH="$HOME/bin:$HOME/.bpm/.bin:$PATH"</code></pre>
<p>To upgrade, install again. To pin a release, use its tag instead of <code>master</code>, such as <code>.../bpm/{{BPM_VERSION}}/bpm</code>. <code>bpm version</code> shows the version you have.</p>
</section>

<section id="bpm-install" aria-labelledby="bpm-install-h">
<h2 id="bpm-install-h"><code>bpm install</code></h2>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm install                  <span class="c"># everything listed in bpm.ini</span>
<span class="prompt" aria-hidden="true">$ </span>bpm install string           <span class="c"># the latest string from the registry</span>
<span class="prompt" aria-hidden="true">$ </span>bpm install string ^2.0.0    <span class="c"># the highest 2.x</span>
<span class="prompt" aria-hidden="true">$ </span>sudo bpm install -g string   <span class="c"># for the whole system</span></code></pre>
<p>Without a package name, bpm finds the nearest <code>bpm.ini</code> in this folder or a parent and installs its <code>[dependencies]</code> and <code>[devDependencies]</code> into <code>bpm-modules/</code> next to it. With a name, the package goes there too, or into <code>~/.bpm/</code> when there is no <code>bpm.ini</code>. <code>-g</code> installs into <code>/usr/lib/bpm/</code>, with programs in <code>/usr/bin/</code>. Each package's own dependencies are installed too.</p>
<p>The second argument, like a value in <code>[dependencies]</code>, says which version or where to get it:</p>
<div class="table-wrap">
<table>
<thead><tr><th scope="col">Value</th><th scope="col">Means</th></tr></thead>
<tbody>
<tr><td><code>*</code> (default), <code>^2.0.0</code>, ...</td><td>A <a href="#ranges">version range</a>, from the <a href="{{REGISTRY_URL}}">registry</a></td></tr>
<tr><td><code>./lib</code>, <code>/opt/lib</code></td><td>A local folder</td></tr>
<tr><td><code>./lib.tar.gz</code>, <code>lib.zip</code></td><td>A local <code>.tar</code>, <code>.tar.gz</code>, <code>.tar.bz2</code> or <code>.zip</code> archive</td></tr>
<tr><td><code>https://...</code></td><td>The URL of an archive</td></tr>
</tbody>
</table>
</div>
<p>An installed package is not replaced. If it is outside the requested range, bpm warns; delete its folder and install again to change it.</p>
</section>

<section id="ranges" aria-labelledby="ranges-h">
<h2 id="ranges-h">Version ranges</h2>
<p>Ranges work like npm's. bpm installs the highest version in the range from the package's <code>[versions]</code> in the registry.</p>
<div class="table-wrap">
<table>
<thead><tr><th scope="col">Range</th><th scope="col">Means</th></tr></thead>
<tbody>
<tr><td><code>*</code></td><td>Any version</td></tr>
<tr><td><code>^2.1.0</code></td><td><code>&gt;=2.1.0 &lt;3.0.0</code></td></tr>
<tr><td><code>~2.1.0</code></td><td><code>&gt;=2.1.0 &lt;2.2.0</code></td></tr>
<tr><td><code>2.x</code>, <code>2</code></td><td><code>&gt;=2.0.0 &lt;3.0.0</code></td></tr>
<tr><td><code>&gt;=1.2 &lt;2</code></td><td>Both must match</td></tr>
<tr><td><code>1.2.3 - 2.3.4</code></td><td><code>&gt;=1.2.3 &lt;=2.3.4</code>, both ends included</td></tr>
<tr><td><code>^1.0.0 || ^2.0.0</code></td><td>Either</td></tr>
<tr><td><code>1.2.3</code></td><td>Exactly 1.2.3</td></tr>
</tbody>
</table>
</div>
<p>Prereleases such as <code>2.0.0-rc.1</code> only match ranges that name a prerelease of the same version. A value is a range when it has no <code>/</code> and does not start with <code>.</code>; write <code>./1.0</code> for a folder named <code>1.0</code>. The <a href="https://github.com/bpm-rocks/semver#readme">semver library</a> has all of the rules.</p>
</section>

<section id="bpm-ini" aria-labelledby="bpm-ini-h">
<h2 id="bpm-ini-h"><code>bpm.ini</code></h2>
<p>A <code>bpm.ini</code> describes a project or package. Section names and keys ignore case; values do not.</p>
<pre class="term"><code>[package]
name=sample
version=2.0.0
include=libsample
description=A sample library.
license=MIT
bpm=&gt;=2.0.0 &lt;3.0.0

[dependencies]
assign=^2.0.0

[devDependencies]
unittest=*

[install]
sample=bin/sample

[scripts]
test=unittest test/*.test</code></pre>
<dl class="ini-sections">
<dt><code>[package]</code></dt>
<dd>About the package. <code>include</code> is the file that <code>bpm::include</code> loads. <code>bpm</code> is the range of bpm versions it works with (optional); bpm refuses to install a package whose range does not include it.</dd>
<dt><code>[dependencies]</code></dt>
<dd>Packages needed at run time, as <code>NAME=RANGE</code> or a folder, archive or URL. <code>bpm::include</code> loads them first and <code>bpm bundle</code> builds them in.</dd>
<dt><code>[devDependencies]</code></dt>
<dd>Only needed to work on this package, such as a test framework. Not installed for packages that depend on this one, and never bundled.</dd>
<dt><code>[install]</code></dt>
<dd>Programs, as <code>NAME=FILE</code>. bpm writes a wrapper named after <code>NAME</code>, which runs <code>FILE</code>, to <code>bpm-modules/.bin/</code>, <code>~/.bpm/.bin/</code> or <code>/usr/bin/</code>.</dd>
<dt><code>[scripts]</code></dt>
<dd>Commands for <code>bpm run</code>.</dd>
</dl>
<p><a href="https://github.com/bpm-rocks/bpm/blob/master/doc/bpm-ini.md">Full bpm.ini reference</a></p>
</section>

<section id="bpm-include" aria-labelledby="bpm-include-h">
<h2 id="bpm-include-h"><code>bpm::include</code></h2>
<p>Source <code>bpm</code> to get the loader, then include libraries by name:</p>
<pre class="term"><code><span class="c">#!/usr/bin/env bash</span>
. bpm
bpm::include string</code></pre>
<p><code>. bpm</code> defines <code>bpm::include</code> and nothing else. <code>bpm::include string</code> reads the <code>[dependencies]</code> in string's <code>bpm.ini</code> and loads them first, then string's <code>include</code> file. Each library is loaded once.</p>
<p>bpm looks in <code>bpm-modules/</code> in the script's folder and every parent, then in <code>~/.bpm/</code>, then in <code>/usr/lib/bpm/</code>. <code>bpm::include</code> returns 1 when the library is not found.</p>
</section>

<section id="library" aria-labelledby="library-h">
<h2 id="library-h">Write a library</h2>
<p>Libraries define, executables run. A library file only defines things: it does not source <code>bpm</code> or include other libraries, because <code>bpm::include</code> loads the dependencies from its <code>bpm.ini</code> before it. At the top level, outside functions, a library may only have:</p>
<ul>
<li>comments and blank lines;</li>
<li>function definitions;</li>
<li>variable assignments, such as <code>NAME=value</code>, <code>NAME+=value</code> and <code>NAME=(...)</code>;</li>
<li><code>export</code> and <code>shopt</code>, such as <code>shopt -s extglob</code>;</li>
<li><code>if</code> and <code>case</code> blocks of the above, for example to pick a faster function on newer Bash.</li>
</ul>
<p>Anything else, such as commands, loops, <code>set</code>, <code>trap</code>, <code>source</code>, <code>declare</code>, <code>local</code> and <code>readonly</code>, makes <code>bpm bundle</code> refuse the library. A library is sourced inside a function, so <code>declare</code> would make its variables local.</p>
<pre class="term"><code><span class="c"># libsample</span>
sample::hello() {
    local name
    string::trim name "$1"
    echo "Hello, $name!"
}</code></pre>
</section>

<section id="program" aria-labelledby="program-h">
<h2 id="program-h">Write a program</h2>
<p>A program is a separate file, listed in <code>[install]</code>. It loads bpm and its libraries and does the work. When a file should do nothing when sourced, such as in tests, check with <a href="../packages/sourced/"><code>sourced</code></a>:</p>
<pre class="term"><code><span class="c">#!/usr/bin/env bash</span>
. bpm
bpm::include sourced
bpm::include string

main() {
    string::toUpper result "${1-hello}"
    echo "$result"
}

sourced::isSourced || main "$@"</code></pre>
</section>

<section id="bpm-run" aria-labelledby="bpm-run-h">
<h2 id="bpm-run-h"><code>bpm run</code></h2>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm run              <span class="c"># list the scripts</span>
<span class="prompt" aria-hidden="true">$ </span>bpm run test --fast  <span class="c"># run "test" with an extra argument</span></code></pre>
<p>Runs a script from <code>[scripts]</code> in the nearest <code>bpm.ini</code>, in the folder that has it. Extra arguments are added to the end of the command. <code>bpm-modules/.bin/</code> and <code>~/.bpm/.bin/</code> are added to <code>$PATH</code>, so installed programs just work.</p>
</section>

<section id="bpm-bundle" aria-labelledby="bpm-bundle-h">
<h2 id="bpm-bundle-h"><code>bpm bundle</code></h2>
<p>Writes a copy of your program with its libraries built in, as one self-contained file that runs without bpm:</p>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>mkdir -p dist
<span class="prompt" aria-hidden="true">$ </span>bpm bundle -o dist/my-tool bin/my-tool
<span class="prompt" aria-hidden="true">$ </span>bpm bundle --check -o dist/my-tool bin/my-tool  <span class="c"># in CI</span></code></pre>
<p>The libraries are the <code>[dependencies]</code> of the nearest <code>bpm.ini</code> and theirs, as installed in <code>bpm-modules/</code>, each once and after the libraries it needs. A header lists each one with its version, source URL and SHA-256. <code>. bpm</code> lines are removed, and a line that is only <code>bpm::include NAME</code> is where that library goes. The same input always gives the same bytes.</p>
<ul>
<li><code>--check</code> writes nothing and fails when the <code>-o</code> file is out of date. Commit the bundle and run this in CI.</li>
<li><code>--update</code> installs the latest version in range of each dependency first.</li>
<li>The output folder must exist.</li>
</ul>
<p><strong>Your own library.</strong> When the project's <code>bpm.ini</code> has <code>name</code> and <code>include</code> in <code>[package]</code>, a line <code>bpm::include NAME</code> in the program bundles the project's own library file, after its dependencies:</p>
<pre class="term"><code><span class="c"># bpm.ini</span>
[package]
name=my-lib
include=libmy-lib

[install]
my-tool=dist/my-tool

<span class="c"># bin/my-tool has the line "bpm::include my-lib"</span>
<span class="prompt" aria-hidden="true">$ </span>bpm bundle -o dist/my-tool bin/my-tool</code></pre>
<p>Since bpm 2.1.1 the same <code>bpm::include my-lib</code> line also finds the project's own library when <code>bin/my-tool</code> is run directly from the project, after <code>bpm install</code>, not only in the bundle. <a href="https://github.com/bpm-rocks/bpm#bpm-bundle---update---check--o-file-script">More about bpm bundle</a></p>
</section>

<section id="publish" aria-labelledby="publish-h">
<h2 id="publish-h">Publish a package</h2>
<ol class="steps">
<li>Put the package in a public repository with a <code>bpm.ini</code>, and tag each release with its version, such as <code>2.0.0</code>.</li>
<li>Check that it installs: <code>bpm install NAME ../my-library</code>.</li>
<li>Open a pull request on the <a href="{{REGISTRY_URL}}">registry</a> that adds <code>packages/NAME.ini</code>, or a line to its <code>[versions]</code> for a new release:</li>
</ol>
<pre class="term"><code><span class="c"># packages/sample.ini</span>
[sample]
type=library
description=A sample library.
license=MIT
projectUrl=https://github.com/you/sample
readmeUrl=https://raw.githubusercontent.com/you/sample/{version}/README.md

[versions]
1.0.0=https://github.com/you/sample/archive/refs/tags/1.0.0.tar.gz
1.1.0=https://github.com/you/sample/archive/refs/tags/1.1.0.tar.gz
2.0.0=https://github.com/you/sample/archive/refs/tags/2.0.0.tar.gz</code></pre>
<p><code>type</code> is <code>library</code>, <code>command</code> or <code>library,command</code>. <code>[versions]</code> lists every release in ascending order; bpm picks from it. Leave out <code>downloadUrl</code>: it is optional, and bpm only installs it for a package with no <code>[versions]</code>. <code>readmeUrl</code> is the Markdown source of the README shown on the package's page here, on any https host; <code>{version}</code> stands for the version. See the <a href="{{REGISTRY_URL}}#readme">registry README</a> for the checks a pull request must pass.</p>
<p><strong>Projects without <code>bpm.ini</code>.</strong> To add a project whose archive has no <code>bpm.ini</code>, put what bpm needs in the registry file: <code>include=FILE</code> in <code>[sample]</code> for a library, and an <code>[install]</code> section with <code>NAME=FILE</code> for programs. bpm 2.4.0 and newer read them; older versions only install the files. A <code>bpm.ini</code> in the archive always wins.</p>
</section>

<section id="upgrading" aria-labelledby="upgrading-h">
<h2 id="upgrading-h">Upgrading from bpm 1.x</h2>
<p>Libraries made for 1.x keep working with bpm 2. To update one:</p>
<ul>
<li>Remove <code>. bpm</code> and <code>bpm::include</code> lines from library files, and list those libraries in <code>[dependencies]</code> instead.</li>
<li>Move commands out of library files into programs in <code>[install]</code>, and bundle programs that need libraries.</li>
<li>Replace <code>bpm::isSourced</code>, which was removed, with <code>sourced::isSourced</code> and add <code>sourced</code> to <code>[dependencies]</code>.</li>
<li>Use ranges such as <code>assign=^2.0.0</code> in <code>[dependencies]</code>, and optionally add <code>bpm=&gt;=2.0.0 &lt;3.0.0</code> to <code>[package]</code>.</li>
<li>Publish the result as a new major version, and add it to the package's <code>[versions]</code> in the registry.</li>
</ul>
<p>The bpm-rocks libraries did this in their 2.0.0 releases. <a href="https://github.com/bpm-rocks/bpm#upgrading-from-1x">Upgrading from 1.x in the README</a></p>
</section>
</article>
</div>
</main>
{{> partials/foot.mo}}
