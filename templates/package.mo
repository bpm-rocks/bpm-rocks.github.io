{{> partials/head.mo}}
<main id="main" class="wrap package">
<nav class="crumbs" aria-label="Breadcrumb"><ol><li><a href="../">Packages</a></li><li><span aria-current="page">{{PKG_NAME}}</span></li></ol></nav>
<div class="package-head">
<h1>{{PKG_NAME}}</h1>
<p class="badges">{{#PKG_TYPES}}<span class="badge type">{{.}}</span> {{/PKG_TYPES}}<span class="badge">{{PKG_LIC}}</span></p>
</div>
<p class="lead">{{PKG_DESC}}</p>
<div class="package-grid">
<section aria-labelledby="install-h">
<h2 id="install-h">Install</h2>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm install {{PKG_NAME}}</code></pre>
<p>Or list it in your <code>bpm.ini</code> and run <code>bpm install</code>:</p>
<pre class="term"><code>[dependencies]
{{PKG_NAME}}=*</code></pre>
{{#PKG_IS_LIBRARY}}
<h2>Use</h2>
<pre class="term"><code><span class="c">#!/usr/bin/env bash</span>
. bpm
bpm::include {{PKG_NAME}}</code></pre>
{{/PKG_IS_LIBRARY}}
{{#PKG_IS_COMMAND}}
<p>This package installs a command into <code>bpm-modules/.bin/</code>, <code>~/.bpm/.bin/</code>, or <code>/usr/bin/</code> with <code>-g</code>. <code>bpm run</code> scripts have the first two on <code>$PATH</code>.</p>
{{/PKG_IS_COMMAND}}
</section>
<aside class="package-links" aria-labelledby="links-h">
<h2 id="links-h">Links</h2>
<ul>
{{#PKG_README}}
<li><a href="{{PKG_README}}">README and documentation</a></li>
{{/PKG_README}}
{{#PKG_PROJECT}}
<li><a href="{{PKG_PROJECT}}">Project page</a></li>
{{/PKG_PROJECT}}
{{#PKG_DOWNLOAD}}
<li><a href="{{PKG_DOWNLOAD}}">Download archive</a></li>
{{/PKG_DOWNLOAD}}
<li><a href="{{REGISTRY_URL}}/blob/master/packages/{{PKG_NAME}}.ini">Registry entry</a></li>
</ul>
</aside>
</div>
</main>
{{> partials/foot.mo}}
