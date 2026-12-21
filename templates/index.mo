{{> partials/head.mo}}
<main id="main">
<section class="hero">
<div class="wrap hero-inner">
<div class="hero-text">
<p class="eyebrow"><span class="prompt" aria-hidden="true">#!</span>/usr/bin/env bash, with packages</p>
<h1>The Bash Package Manager</h1>
<p class="lead">bpm installs Bash libraries and programs, loads them into your scripts with one line, and bundles them into single files that run anywhere. It is a single Bash script, and so is this website's build.</p>
<p class="actions">
<a class="button primary" href="docs/">Get started</a>
<a class="button" href="packages/">Browse {{PACKAGE_COUNT}} packages</a>
</p>
</div>
<div class="hero-code">
<p class="code-label" id="install-label">Install for everyone</p>
<pre class="term" aria-labelledby="install-label"><code><span class="prompt" aria-hidden="true">$ </span>curl -fsSLO https://raw.githubusercontent.com/bpm-rocks/bpm/master/bpm
<span class="prompt" aria-hidden="true">$ </span>chmod 755 bpm
<span class="prompt" aria-hidden="true">$ </span>sudo mv bpm /usr/bin/</code></pre>
<p class="note">bpm {{BPM_VERSION}}. No root? Move it to <code>~/bin/</code> instead. <a href="docs/#install">More install options</a></p>
</div>
</div>
</section>

<section class="wrap features" aria-labelledby="features-title">
<h2 id="features-title" class="visually-hidden">Features</h2>
<ul class="feature-grid">
<li class="feature">
<h3><span class="glyph" aria-hidden="true">^3</span> Version ranges</h3>
<p>Ask for <code>string=^3.0.0</code> in <code>bpm.ini</code> and get the highest 3.x from the registry, npm style.</p>
</li>
<li class="feature">
<h3><span class="glyph" aria-hidden="true">. </span> One-line loading</h3>
<p><code>bpm::include NAME</code> finds the library from your script's folder upward and loads its dependencies first.</p>
</li>
<li class="feature">
<h3><span class="glyph" aria-hidden="true">&gt;&gt;</span> Self-contained bundles</h3>
<p><code>bpm bundle</code> builds the libraries, and your own, into one file that runs without bpm. <code>--check</code> keeps it current in CI.</p>
</li>
<li class="feature">
<h3><span class="glyph" aria-hidden="true">#!</span> Pure Bash libraries</h3>
<p>bpm is one Bash 3.2+ script. Libraries only define functions, so they load cleanly and bundle safely.</p>
</li>
</ul>
</section>

<section class="wrap example" aria-labelledby="example-title">
<h2 id="example-title">A tiny example</h2>
<div class="example-grid">
<div class="example-step">
<p class="step"><span class="step-num">1</span> List what you need in <code>bpm.ini</code></p>
<pre class="term"><code><span class="c"># bpm.ini</span>
[dependencies]
string=^3.0.0</code></pre>
</div>
<div class="example-step">
<p class="step"><span class="step-num">2</span> Install it</p>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm install
Installing string
Installing assign
Installing is</code></pre>
</div>
<div class="example-step">
<p class="step"><span class="step-num">3</span> Load it in your script</p>
<pre class="term"><code><span class="c">#!/usr/bin/env bash</span>
. bpm
bpm::include string

string::trim name "   world   "
echo "Hello, $name!"</code></pre>
</div>
</div>
<p class="more"><a href="packages/">See every package in the registry &rarr;</a></p>
</section>
</main>
{{> partials/foot.mo}}
