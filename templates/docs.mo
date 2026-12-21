{{> partials/head.mo}}
<main id="main" class="wrap docs">
<div class="docs-layout">
<nav class="toc" aria-label="On this page">
<p class="toc-title">On this page</p>
<ol>
<li><a href="#install">Install bpm</a></li>
<li><a href="#bpm-install">bpm install</a></li>
<li><a href="#bpm-include">bpm::include</a></li>
<li><a href="#bpm-ini">bpm.ini</a></li>
<li><a href="#bpm-run">bpm run</a></li>
<li><a href="#bpm-bundle">bpm bundle</a></li>
<li><a href="#publish">Publish a package</a></li>
</ol>
</nav>
<article class="prose">
<h1>Getting started</h1>
<p class="lead">Everything here is for bpm {{BPM_VERSION}}. Run <code>bpm help</code> or <code>bpm help bundle</code> for the built-in help.</p>

<section id="install" aria-labelledby="install-h">
<h2 id="install-h">Install bpm</h2>
<p>bpm is a single file that must be on your <code>$PATH</code>. For everyone on the machine:</p>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>curl -fsSLO https://raw.githubusercontent.com/bpm-rocks/bpm/master/bpm
<span class="prompt" aria-hidden="true">$ </span>chmod 755 bpm
<span class="prompt" aria-hidden="true">$ </span>sudo mv bpm /usr/bin/</code></pre>
<p>Just for you, move it to <code>~/bin/</code> instead and add that folder, plus the folder bpm puts programs in, to <code>$PATH</code> in <code>.bashrc</code> or <code>.profile</code>:</p>
<pre class="term"><code>PATH="$HOME/bin:$HOME/.bpm/.bin:$PATH"</code></pre>
<p>To upgrade, install again. <code>bpm version</code> shows the version you have.</p>
</section>

<section id="bpm-install" aria-labelledby="bpm-install-h">
<h2 id="bpm-install-h"><code>bpm install</code></h2>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm install                  <span class="c"># everything listed in bpm.ini</span>
<span class="prompt" aria-hidden="true">$ </span>bpm install string           <span class="c"># one package from the registry</span>
<span class="prompt" aria-hidden="true">$ </span>sudo bpm install -g string   <span class="c"># for the whole system</span></code></pre>
<p>Without a package name, bpm finds the nearest <code>bpm.ini</code> in this folder or a parent and installs its <code>[dependencies]</code> and <code>[devDependencies]</code>.</p>
<p>With a name, the package goes into <code>bpm-modules/</code> next to the nearest <code>bpm.ini</code>, or into <code>~/.bpm/</code> when there is none. <code>-g</code> or <code>--global</code> installs into <code>/usr/lib/bpm/</code>, with programs in <code>/usr/bin/</code>. Dependencies of each package are installed too.</p>
<p>An optional second argument says where to get the package: <code>*</code> (the registry, the default), a local folder, a <code>.tar</code>, <code>.tar.gz</code>, <code>.tar.bz2</code> or <code>.zip</code> archive, or the URL of an archive:</p>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm install string https://github.com/bpm-rocks/string/archive/master.tar.gz</code></pre>
</section>

<section id="bpm-include" aria-labelledby="bpm-include-h">
<h2 id="bpm-include-h"><code>bpm::include</code></h2>
<p>Source <code>bpm</code> to get the loader, then include libraries by name:</p>
<pre class="term"><code><span class="c">#!/usr/bin/env bash</span>
. bpm
bpm::include string</code></pre>
<p>bpm looks in <code>bpm-modules/</code> in the script's folder and every parent, then in <code>~/.bpm/</code>, then in the system folder. A library is only loaded once. <code>bpm::include</code> returns 1 when the library is not found.</p>
</section>

<section id="bpm-ini" aria-labelledby="bpm-ini-h">
<h2 id="bpm-ini-h"><code>bpm.ini</code></h2>
<p>A <code>bpm.ini</code> describes a project or package. Section names and keys ignore case; values do not.</p>
<pre class="term"><code>[package]
name=sample
version=1.0.0
include=libsample
description=A sample package to show how packages work.
license=MIT

[dependencies]
assign=*

[devDependencies]
unittest=*

[install]
sample=sample

[scripts]
test=unittest test/*.test</code></pre>
<dl class="ini-sections">
<dt><code>[package]</code></dt>
<dd>About the package. <code>include</code> is the file, inside the package, that <code>bpm::include</code> loads.</dd>
<dt><code>[dependencies]</code></dt>
<dd>Packages this one needs. The key is the name; the value is where to get it, the same values <code>bpm install</code> takes.</dd>
<dt><code>[devDependencies]</code></dt>
<dd>Only needed to work on this package, such as a test framework. Not installed when another package depends on this one, and never bundled.</dd>
<dt><code>[install]</code></dt>
<dd>Programs to install. The value is a file in the package; bpm writes a wrapper with the same name to <code>bpm-modules/.bin/</code>, <code>~/.bpm/.bin/</code> or <code>/usr/bin/</code>.</dd>
<dt><code>[scripts]</code></dt>
<dd>Commands for <code>bpm run</code>.</dd>
</dl>
<p><a href="https://github.com/bpm-rocks/bpm/blob/master/doc/bpm-ini.md">Full bpm.ini reference</a></p>
</section>

<section id="bpm-run" aria-labelledby="bpm-run-h">
<h2 id="bpm-run-h"><code>bpm run</code></h2>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm run              <span class="c"># list the scripts</span>
<span class="prompt" aria-hidden="true">$ </span>bpm run test --fast  <span class="c"># run "test" with an extra argument</span></code></pre>
<p>Runs a script from <code>[scripts]</code> in the nearest <code>bpm.ini</code>. Names ignore case, extra arguments are added to the end of the command, and it runs in the folder with <code>bpm.ini</code>. <code>bpm-modules/.bin/</code> and <code>~/.bpm/.bin/</code> are added to <code>$PATH</code>, so installed programs just work.</p>
</section>

<section id="bpm-bundle" aria-labelledby="bpm-bundle-h">
<h2 id="bpm-bundle-h"><code>bpm bundle</code></h2>
<p>Makes a copy of your script with its libraries built in, so it runs on machines without bpm:</p>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm bundle -o dist/my-tool bin/my-tool
<span class="prompt" aria-hidden="true">$ </span>bpm bundle --check -o dist/my-tool bin/my-tool  <span class="c"># in CI</span></code></pre>
<p>The libraries are the <code>[dependencies]</code> from the nearest <code>bpm.ini</code> and their dependencies, as installed by <code>bpm install</code>. They replace the script's <code>. bpm</code> line. <code>--update</code> installs the latest versions first; <code>--check</code> writes nothing and exits with 1 when the file from <code>-o</code> is out of date. The same input always gives the same bytes.</p>
</section>

<section id="publish" aria-labelledby="publish-h">
<h2 id="publish-h">Write and publish a package</h2>
<ol class="steps">
<li>Put your library in a public repository with a <code>bpm.ini</code> that has a <code>[package]</code> section (<code>name</code>, <code>version</code>, <code>include</code>, <code>description</code>, <code>license</code>) and any <code>[dependencies]</code>.</li>
<li>Check that it installs from a folder or archive: <code>bpm install NAME ../my-library</code>.</li>
<li>Open a pull request on the <a href="{{REGISTRY_URL}}">registry</a> that adds <code>packages/NAME.ini</code>:</li>
</ol>
<pre class="term"><code><span class="c"># packages/sample.ini</span>
[sample]
type=library
description=A sample package to show how packages work.
license=MIT
projectUrl=https://github.com/you/sample
downloadUrl=https://github.com/you/sample/archive/master.tar.gz</code></pre>
<p>Bash has no namespaces and bpm has no version ranges, so keep libraries backward compatible. If the API must break, publish it under a new name, such as <code>sample2</code>.</p>
</section>
</article>
</div>
</main>
{{> partials/foot.mo}}
