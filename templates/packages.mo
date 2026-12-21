{{> partials/head.mo}}
<main id="main" class="wrap packages">
<h1>Packages</h1>
<p class="lead">{{PACKAGE_COUNT}} packages in the <a href="{{REGISTRY_URL}}">bpm registry</a>. Install any of them with <code>bpm install NAME</code>.</p>
<div class="filter" role="search">
<label for="filter">Filter packages</label>
<input id="filter" type="search" placeholder="string, command, semver..." autocomplete="off" spellcheck="false" aria-describedby="filter-status">
<p id="filter-status" class="filter-status" aria-live="polite"></p>
</div>
<ul class="cards" id="package-list">
{{#PACKAGES}}
<li class="card" data-search="{{('PKG_SEARCH.' .)}}">
<div class="card-head">
<h2><a href="{{.}}/">{{.}}</a></h2>
<span class="version" title="Latest version">{{('PKG_VERSION.' .)}}</span>
</div>
<p class="card-desc">{{('PKG_DESCRIPTION.' .)}}</p>
<p class="card-types">{{('PKG_TYPE_HTML.' .)}}</p>
<p class="card-license"><span class="visually-hidden">License: </span>{{('PKG_LICENSE.' .)}}</p>
<pre class="term small"><code><span class="prompt" aria-hidden="true">$ </span>bpm install {{.}}</code></pre>
<p class="card-links"><a href="{{.}}/">Details<span class="visually-hidden"> for {{.}}</span></a> <a href="{{('PKG_LINK_URL.' .)}}">{{('PKG_LINK_LABEL.' .)}}<span class="visually-hidden"> for {{.}}</span></a></p>
</li>
{{/PACKAGES}}
</ul>
<p class="empty" id="filter-empty" hidden>No packages match. <a href="../docs/#publish">Publish one?</a></p>
<p class="registry-note">Listing built from registry commit <a href="{{REGISTRY_URL}}/commit/{{REGISTRY_COMMIT}}"><code>{{REGISTRY_COMMIT_SHORT}}</code></a> and rebuilt daily.</p>
</main>
<script src="../filter.js"></script>
{{> partials/foot.mo}}
