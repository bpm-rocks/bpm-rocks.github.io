{{> partials/head.mo}}
<main id="main" class="wrap package">
<nav class="crumbs" aria-label="Breadcrumb"><ol><li><a href="../">Packages</a></li><li><span aria-current="page">{{PKG_NAME}}</span></li></ol></nav>
<div class="package-head">
<h1>{{PKG_NAME}}</h1>
<p class="badges">{{#PKG_VER}}<span class="badge">{{PKG_VER}}</span> {{/PKG_VER}}{{#PKG_TYPES}}<span class="badge type type-{{.}}">{{.}}</span> {{/PKG_TYPES}}</p>
</div>
<p class="lead">{{PKG_DESC}}</p>
{{#PKG_SEE}}
<p class="see-also"><span class="see-also-label">See also:</span> {{{PKG_SEE}}}</p>
{{/PKG_SEE}}
<div class="package-grid">
<section aria-labelledby="install-h">
<h2 id="install-h">Install</h2>
<pre class="term"><code><span class="prompt" aria-hidden="true">$ </span>bpm install {{PKG_NAME}}</code></pre>
<p>Or list it in your <code>bpm.ini</code> and run <code>bpm install</code>:</p>
<pre class="term"><code>[dependencies]
{{PKG_NAME}}={{PKG_RANGE}}</code></pre>
{{#PKG_IS_LIBRARY}}
<h2>Use</h2>
<pre class="term"><code><span class="c">#!/usr/bin/env bash</span>
. bpm
bpm::include {{PKG_NAME}}</code></pre>
{{/PKG_IS_LIBRARY}}
{{#PKG_IS_COMMAND}}
<h2>Command</h2>
<p>This package installs a command into <code>bpm-modules/.bin/</code>, <code>~/.bpm/.bin/</code>, or <code>/usr/bin/</code> with <code>-g</code>. <code>bpm run</code> scripts have the first two on <code>$PATH</code>; add <code>~/.bpm/.bin</code> to yours to run user installs.</p>
{{/PKG_IS_COMMAND}}
</section>
<aside class="package-links" aria-labelledby="about-h">
<h2 id="about-h">About</h2>
<dl class="package-facts">
{{#PKG_VER}}
<dt>Latest version</dt>
<dd><code>{{PKG_VER}}</code></dd>
{{/PKG_VER}}
<dt>License</dt>
<dd>{{PKG_LIC}}</dd>
</dl>
<h2 id="links-h">Links</h2>
<ul>
{{#PKG_README}}
<li><a href="{{PKG_README}}">README and documentation</a></li>
{{/PKG_README}}
{{#PKG_PROJECT}}
<li><a href="{{PKG_PROJECT}}">Project page</a></li>
{{/PKG_PROJECT}}
{{#PKG_DOWNLOAD}}
<li><a href="{{PKG_DOWNLOAD}}">Download {{#PKG_VER}}{{PKG_VER}} {{/PKG_VER}}archive</a></li>
{{/PKG_DOWNLOAD}}
<li><a href="{{REGISTRY_URL}}/blob/master/packages/{{PKG_NAME}}.ini">Registry entry</a></li>
</ul>
</aside>
</div>
<section class="readme" aria-labelledby="readme-h">
<div class="readme-head">
<h2 id="readme-h">README</h2>
{{#README_LINK}}
<a href="{{README_LINK}}">{{README_LINK_LABEL}}</a>
{{/README_LINK}}
</div>
{{#README_NOTE}}
<p class="readme-note">{{README_NOTE}}</p>
{{/README_NOTE}}
{{#README_HTML}}
<div class="readme-body">
{{{README_HTML}}}
</div>
{{/README_HTML}}
</section>
</main>
{{> partials/foot.mo}}
