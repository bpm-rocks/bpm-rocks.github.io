{{> partials/head.mo}}
<main id="main">
<section class="hero">
<div class="wrap hero-inner">
<div class="hero-text">
<p class="eyebrow"><span class="prompt" aria-hidden="true">#!</span>/usr/bin/env bash, with packages</p>
<h1>The Bash Package Manager</h1>
<p class="lead">bpm installs Bash libraries and programs, then loads them into your scripts with one line. It is a single Bash script, and so is this website's build.</p>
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
<p class="note">No root? Move it to <code>~/bin/</code> instead. <a href="docs/#install">More install options</a></p>
</div>
</div>
</section>

<section class="wrap features" aria-labelledby="features-title">
<h2 id="features-title" class="visually-hidden">Features</h2>
<ul class="feature-grid">
<li class="feature">
<h3><span class="glyph" aria-hidden="true">#!</span> Just Bash</h3>
<p>bpm is one Bash script. Packages come from the registry, a folder, an archive or a URL.</p>
</li>
<li class="feature">
<h3><span class="glyph" aria-hidden="true">./</span> Per project or global</h3>
<p>Packages go into <code>bpm-modules/</code> next to your <code>bpm.ini</code>, into <code>~/.bpm/</code>, or system-wide with <code>-g</code>.</p>
</li>
<li class="feature">
<h3><span class="glyph" aria-hidden="true">. </span> One-line loading</h3>
<p><code>bpm::include NAME</code> finds the library from your script's folder upward. No paths to manage.</p>
</li>
<li class="feature">
<h3><span class="glyph" aria-hidden="true">&gt;&gt;</span> Bundle and ship</h3>
<p><code>bpm bundle</code> builds the libraries into a copy of your script that runs without bpm.</p>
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
string=*</code></pre>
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
